import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/task.dart';
import '../models/verdict.dart';
/// Callback for real-time log entries during API flow.
typedef LogCallback = void Function(String message, LogLevel level);

enum LogLevel { info, toolCall, result, error }

class ClaudeService {
  static const _anthropicEndpoint = 'https://api.anthropic.com/v1/messages';
  static const _model = 'claude-sonnet-4-5-20250514';
  static const _maxTokens = 4096;
  static const _apiVersion = '2023-06-01';
  static const _maxTurns = 6;

  static const _systemPrompt = '''
You are a hygiene inspection AI for Woloo WHMS.
You will receive TWO images:
  - Image 1: The supervisor's reference "clean standard" photo
  - Image 2: The janitor's completion photo

Your job:
1. Call get_location_standards to fetch the cleaning checklist for this location
2. Compare Image 2 against Image 1 visually
3. Call log_compliance_record with your verdict
4. Return a JSON object with this exact structure:
{
  "verdict": "passed" or "needs_review" or "failed",
  "confidence": number between 0 and 1,
  "matchScore": number between 0 and 1,
  "observations": ["what looks good"],
  "discrepancies": ["specific differences from reference"],
  "standardsApplied": ["standards used"],
  "recommendation": "short recommendation string",
  "complianceLogId": "from log_compliance_record result"
}''';

  static const _tools = [
    {
      'name': 'get_location_standards',
      'description':
          'Fetch the hygiene standards and checklist for a specific location',
      'input_schema': {
        'type': 'object',
        'properties': {
          'location_id': {
            'type': 'string',
            'description': 'Location identifier',
          },
          'task_type': {
            'type': 'string',
            'description': 'Type of task e.g. cleaning',
          },
        },
        'required': ['location_id', 'task_type'],
      },
    },
    {
      'name': 'log_compliance_record',
      'description':
          'Log the AI verification result as a compliance record in the audit trail',
      'input_schema': {
        'type': 'object',
        'properties': {
          'task_id': {'type': 'string'},
          'janitor_id': {'type': 'string'},
          'verdict': {
            'type': 'string',
            'enum': ['passed', 'needs_review', 'failed'],
          },
          'confidence': {'type': 'number'},
          'match_score': {'type': 'number'},
          'discrepancies': {
            'type': 'array',
            'items': {'type': 'string'},
          },
        },
        'required': [
          'task_id',
          'janitor_id',
          'verdict',
          'confidence',
          'match_score',
          'discrepancies',
        ],
      },
    },
  ];

  /// Verify a task completion by comparing reference and completion photos
  /// using Claude's vision + tool calling.
  ///
  /// Returns a [Verdict] on success.
  /// Throws on network/API/parse errors.
  static Future<Verdict> verifyCompletion({
    required Task task,
    required String completionPhotoBase64,
    required String completionMimeType,
    required String apiKey,
    String? refPhotoBase64,
    String? refMimeType,
    LogCallback? onLog,
  }) async {
    void log(String msg, [LogLevel level = LogLevel.info]) {
      onLog?.call(msg, level);
    }

    // Build initial user message with images + context
    final userContent = <Map<String, dynamic>>[];

    // Image 1: reference photo
    if (refPhotoBase64 != null) {
      userContent.add({
        'type': 'image',
        'source': {
          'type': 'base64',
          'media_type': refMimeType ?? 'image/jpeg',
          'data': refPhotoBase64,
        },
      });
    }

    // Image 2: completion photo
    userContent.add({
      'type': 'image',
      'source': {
        'type': 'base64',
        'media_type': completionMimeType,
        'data': completionPhotoBase64,
      },
    });

    // Context text
    userContent.add({
      'type': 'text',
      'text':
          'Task: ${task.title}\nLocation: ${task.location}\nType: ${task.type.name}\nTask ID: ${task.id}\nJanitor ID: ${task.janitorId}\n\nPlease compare the reference photo (Image 1) with the completion photo (Image 2) and verify the cleaning quality.',
    });

    // Conversation messages (multi-turn)
    final messages = <Map<String, dynamic>>[
      {'role': 'user', 'content': userContent},
    ];

    log('Sending images to Claude API...');

    // Multi-turn loop
    for (int turn = 0; turn < _maxTurns; turn++) {
      final response = await _sendRequest(apiKey, messages);

      final stopReason = response['stop_reason'] as String?;
      final content = response['content'] as List<dynamic>;

      // Add assistant response to messages
      messages.add({
        'role': 'assistant',
        'content': content,
      });

      if (stopReason == 'end_turn') {
        // Extract text from content blocks
        final textBlock = content.firstWhere(
          (c) => c['type'] == 'text',
          orElse: () => null,
        );
        if (textBlock == null) {
          throw Exception('No text in final response');
        }

        final text = textBlock['text'] as String;
        log('Verdict received', LogLevel.result);
        return _parseVerdict(text);
      }

      if (stopReason == 'tool_use') {
        // Process all tool calls in this response
        final toolResults = <Map<String, dynamic>>[];

        for (final block in content) {
          if (block['type'] != 'tool_use') continue;

          final toolName = block['name'] as String;
          final toolId = block['id'] as String;
          final input = block['input'] as Map<String, dynamic>;

          log('Tool call: $toolName(${jsonEncode(input)})', LogLevel.toolCall);

          final result = _handleToolCall(toolName, input, task);
          log('Tool result: ${jsonEncode(result)}', LogLevel.result);

          toolResults.add({
            'type': 'tool_result',
            'tool_use_id': toolId,
            'content': jsonEncode(result),
          });
        }

        // Add tool results as user message
        messages.add({
          'role': 'user',
          'content': toolResults,
        });

        continue;
      }

      // Unknown stop reason
      throw Exception('Unexpected stop_reason: $stopReason');
    }

    throw Exception('Max conversation turns ($_maxTurns) exceeded');
  }

  static Future<Map<String, dynamic>> _sendRequest(
    String apiKey,
    List<Map<String, dynamic>> messages,
  ) async {
    final body = jsonEncode({
      'model': _model,
      'max_tokens': _maxTokens,
      'system': _systemPrompt,
      'tools': _tools,
      'messages': messages,
    });

    final response = await http.post(
      Uri.parse(_anthropicEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': apiKey,
        'anthropic-version': _apiVersion,
      },
      body: body,
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      final msg = error['error']?['message'] ?? response.body;
      throw Exception('Claude API error (${response.statusCode}): $msg');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// Handle tool calls locally with mock data (tools are simulated on-device).
  static Map<String, dynamic> _handleToolCall(
    String toolName,
    Map<String, dynamic> input,
    Task task,
  ) {
    switch (toolName) {
      case 'get_location_standards':
        return {
          'standards': [
            'Floor must be visibly clean and dry',
            'No debris or waste visible',
            'Mirrors and fixtures streak-free',
            'Dispensers filled and functional',
          ],
          'checklistItems': [
            'Sweep and mop floor',
            'Wipe mirrors and surfaces',
            'Refill soap and sanitizer',
            'Empty waste bins',
            'Check for odour',
          ],
          'lastInspectedAt': DateTime.now()
              .subtract(const Duration(days: 1))
              .toIso8601String(),
        };

      case 'log_compliance_record':
        // Generate a compliance log ID
        final ts = DateTime.now().millisecondsSinceEpoch;
        final complianceId = 'CLG-${ts.toRadixString(36).toUpperCase().substring(0, 6)}';
        return {
          'complianceLogId': complianceId,
          'loggedAt': DateTime.now().toIso8601String(),
        };

      default:
        return {'error': 'Unknown tool: $toolName'};
    }
  }

  /// Parse the JSON verdict from Claude's text response.
  /// Handles markdown code fences if present.
  static Verdict _parseVerdict(String text) {
    // Strip markdown fences
    var cleaned = text.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned.replaceFirst(RegExp(r'^```\w*\n?'), '');
      cleaned = cleaned.replaceFirst(RegExp(r'\n?```$'), '');
      cleaned = cleaned.trim();
    }

    // Find JSON object boundaries
    final start = cleaned.indexOf('{');
    final end = cleaned.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) {
      throw Exception('No JSON object found in response');
    }
    cleaned = cleaned.substring(start, end + 1);

    final map = jsonDecode(cleaned) as Map<String, dynamic>;

    // Map verdict string to enum
    final verdictStr = map['verdict'] as String;
    final verdictResult = switch (verdictStr) {
      'passed' => VerdictResult.passed,
      'needs_review' => VerdictResult.needsReview,
      _ => VerdictResult.failed,
    };

    return Verdict(
      verdict: verdictResult,
      confidence: (map['confidence'] as num).toDouble(),
      matchScore: (map['matchScore'] as num).toDouble(),
      observations: List<String>.from(map['observations'] as List),
      discrepancies: List<String>.from(map['discrepancies'] as List),
      standardsApplied: List<String>.from(map['standardsApplied'] as List),
      recommendation: map['recommendation'] as String? ?? '',
      complianceLogId: map['complianceLogId'] as String? ?? '',
    );
  }
}
