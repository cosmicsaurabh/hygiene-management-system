import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../models/submission.dart';
import '../models/verdict.dart';
import '../theme/app_theme.dart';
import '../providers/task_provider.dart';
import '../widgets/photo_box.dart';
import '../widgets/ai_loading_steps.dart';
import '../widgets/verdict_display.dart';
import '../widgets/tool_call_log.dart';
import '../widgets/toast_notification.dart';
import '../utils/photo_utils.dart';
import '../providers/voice_provider.dart';
import '../providers/offline_provider.dart';
import '../providers/connectivity_provider.dart';
import '../models/offline_queue_item.dart';
import '../services/claude_service.dart';
import '../screens/settings_screen.dart' show getApiKey;
import 'package:uuid/uuid.dart';

class CompletionScreen extends StatefulWidget {
  final Task task;
  const CompletionScreen({super.key, required this.task});

  @override
  State<CompletionScreen> createState() => _CompletionScreenState();
}

class _CompletionScreenState extends State<CompletionScreen> {
  String? _completionPhotoPath;
  String? _voiceNote;
  bool _isVerifying = false;
  Verdict? _verdict;
  bool _isRecording = false;
  String? _errorMessage;
  final List<LogEntry> _logEntries = [];

  late final List<AiStep> _steps;

  @override
  void initState() {
    super.initState();
    _steps = [
      AiStep(
        icon: Icons.upload_file,
        title: 'Uploading Images',
        subtitle: 'Sending reference and completion photos',
      ),
      AiStep(
        icon: Icons.compare,
        title: 'Analyzing Photos',
        subtitle: 'Comparing before and after images',
      ),
      AiStep(
        icon: Icons.checklist,
        title: 'Checking Standards',
        subtitle: 'Applying location-specific hygiene standards',
      ),
      AiStep(
        icon: Icons.assignment,
        title: 'Logging Compliance',
        subtitle: 'Creating compliance record',
      ),
      AiStep(
        icon: Icons.verified,
        title: 'Generating Verdict',
        subtitle: 'Preparing final assessment',
      ),
    ];
  }

  Future<void> _startRecording() async {
    final notifier = context.read<VoiceNotifier>();
    await notifier.initialize();

    if (!notifier.isAvailable) {
      if (!mounted) return;
      final text = await _showTextFallbackDialog();
      if (text != null && text.isNotEmpty && mounted) {
        setState(() => _voiceNote = text);
      }
      return;
    }

    setState(() {
      _isRecording = true;
    });

    await notifier.startListening(mode: VoiceMode.completion);
  }

  Future<void> _stopRecording() async {
    final notifier = context.read<VoiceNotifier>();
    await notifier.stopListening();
    setState(() {
      _isRecording = false;
      if (notifier.transcript.isNotEmpty) {
        _voiceNote = notifier.transcript;
      }
    });
    notifier.clearTranscript();
  }

  Future<String?> _showTextFallbackDialog() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Voice Note'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Type your voice note...',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingPanel() {
    final voice = context.watch<VoiceNotifier>();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.red100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.red500.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.mic, size: 18, color: AppColors.red500),
              const SizedBox(width: 8),
              Text(
                voice.isListening ? 'Listening...' : 'Processing...',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.red500,
                ),
              ),
            ],
          ),
          if (voice.transcript.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              voice.transcript,
              style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: AppColors.gray900),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    context.read<VoiceNotifier>().cancel();
                    setState(() {
                      _isRecording = false;
                    });
                  },
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _stopRecording,
                  icon: const Icon(Icons.stop, size: 18),
                  label: const Text('Done'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.red500),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _addLog(String message, LogLevel level) {
    if (!mounted) return;
    setState(() {
      _logEntries.add(LogEntry(message, level));
    });
  }

  Future<void> _startVerification() async {
    // Check if offline — queue instead of running AI
    final isOffline = context.read<ConnectivityNotifier>().isOffline;
    if (isOffline) {
      final queueNotifier = context.read<OfflineQueueNotifier>();
      final taskNotifier = context.read<TaskNotifier>();

      final item = OfflineQueueItem(
        id: const Uuid().v4(),
        taskId: widget.task.id,
        taskTitle: widget.task.title,
        photoData: _completionPhotoPath,
        voiceNote: _voiceNote,
        queuedAt: DateTime.now(),
      );
      await queueNotifier.enqueue(item);

      await taskNotifier.updateStatus(
        widget.task.id,
        TaskStatus.completed,
        'Completion queued offline — pending sync',
      );

      if (!mounted) return;
      showAppToast(context, 'Submission queued — will sync when online', type: ToastType.warning);
      Navigator.pop(context, true);
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
      _logEntries.clear();
    });

    // Check for API key
    final apiKey = await getApiKey();
    final useRealApi = apiKey != null && apiKey.isNotEmpty;

    if (useRealApi) {
      await _runRealVerification(apiKey);
    } else {
      await _runMockVerification();
    }
  }

  Future<void> _runRealVerification(String apiKey) async {
    try {
      // Step 1: Uploading images
      _setStep(0);
      _addLog('Preparing images for upload...', LogLevel.info);

      String? refBase64;
      String? refMime;
      if (widget.task.refPhoto != null) {
        refBase64 = await imageToBase64(widget.task.refPhoto!);
        refMime = getMimeType(widget.task.refPhoto!);
        _addLog('Reference photo encoded ($refMime)', LogLevel.info);
      }

      String completionBase64;
      String completionMime;
      if (_completionPhotoPath != null) {
        completionBase64 = await imageToBase64(_completionPhotoPath!);
        completionMime = getMimeType(_completionPhotoPath!);
      } else {
        // Use a placeholder — API will still work but comparison won't be meaningful
        completionBase64 = refBase64 ?? '';
        completionMime = refMime ?? 'image/jpeg';
      }
      _addLog('Completion photo encoded ($completionMime)', LogLevel.info);

      if (!mounted) return;
      _markStepDone(0);

      // Step 2: Analyzing — will be updated by log callback
      _setStep(1);
      _addLog('Sending to Claude API...', LogLevel.info);

      int currentToolStep = 1;

      final verdict = await ClaudeService.verifyCompletion(
        task: widget.task,
        completionPhotoBase64: completionBase64,
        completionMimeType: completionMime,
        apiKey: apiKey,
        refPhotoBase64: refBase64,
        refMimeType: refMime,
        onLog: (message, level) {
          _addLog(message, level);
          // Advance steps based on tool calls
          if (level == LogLevel.toolCall && mounted) {
            if (message.contains('get_location_standards') && currentToolStep < 2) {
              _markStepDone(1);
              _setStep(2);
              currentToolStep = 2;
            } else if (message.contains('log_compliance_record') && currentToolStep < 3) {
              _markStepDone(2);
              _setStep(3);
              currentToolStep = 3;
            }
          }
          if (level == LogLevel.result && message.contains('Verdict') && mounted) {
            _markStepDone(3);
            _setStep(4);
          }
        },
      );

      if (!mounted) return;

      // Mark all steps done
      for (int i = 0; i < _steps.length; i++) {
        _steps[i].state = AiStepState.done;
      }

      setState(() {
        _verdict = verdict;
        _isVerifying = false;
      });

      // Save submission
      final submission = Submission(
        photoData: _completionPhotoPath,
        voiceNote: _voiceNote,
        verdict: verdict,
        supervisorAction: SupervisorAction.pendingReview,
      );
      await context.read<TaskNotifier>().addSubmission(widget.task.id, submission);
    } catch (e) {
      if (!mounted) return;
      _addLog('Error: $e', LogLevel.error);

      // Mark current active step as error
      for (final step in _steps) {
        if (step.state == AiStepState.active) {
          step.state = AiStepState.error;
          break;
        }
      }

      setState(() {
        _isVerifying = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _runMockVerification() async {
    for (int i = 0; i < _steps.length; i++) {
      if (!mounted) return;
      setState(() {
        if (i > 0) _steps[i - 1].state = AiStepState.done;
        _steps[i].state = AiStepState.active;
      });
      await Future.delayed(Duration(milliseconds: 600 + Random().nextInt(400)));
    }

    if (!mounted) return;
    setState(() {
      _steps.last.state = AiStepState.done;
    });

    await Future.delayed(const Duration(milliseconds: 300));

    final verdict = _generateMockVerdict();

    if (!mounted) return;
    setState(() {
      _verdict = verdict;
      _isVerifying = false;
    });

    final submission = Submission(
      photoData: _completionPhotoPath,
      voiceNote: _voiceNote,
      verdict: verdict,
      supervisorAction: SupervisorAction.pendingReview,
    );
    await context.read<TaskNotifier>().addSubmission(widget.task.id, submission);
  }

  void _setStep(int index) {
    if (!mounted) return;
    setState(() {
      _steps[index].state = AiStepState.active;
    });
  }

  void _markStepDone(int index) {
    if (!mounted) return;
    setState(() {
      _steps[index].state = AiStepState.done;
    });
  }

  Verdict _generateMockVerdict() {
    final rng = Random();
    final matchScore = 0.75 + rng.nextDouble() * 0.2;
    final confidence = 0.80 + rng.nextDouble() * 0.15;
    final verdictResult = matchScore > 0.85
        ? VerdictResult.passed
        : matchScore > 0.7
            ? VerdictResult.needsReview
            : VerdictResult.failed;

    final allObservations = [
      'Floor visibly clean and dry',
      'Mirrors streak-free',
      'Waste bins emptied',
      'Soap dispensers filled',
      'Toilet seats sanitized',
      'Tiles free of stains',
      'Air freshener functional',
    ];
    final allDiscrepancies = [
      'Minor water spots near entrance',
      'Slight soap residue on counter',
      'Paper towel dispenser low',
      'Small scuff mark on wall',
    ];

    allObservations.shuffle(rng);
    allDiscrepancies.shuffle(rng);

    final complianceId =
        'CLG-${String.fromCharCodes(List.generate(3, (_) => rng.nextInt(26) + 65))}${rng.nextInt(900) + 100}';

    return Verdict(
      verdict: verdictResult,
      confidence: double.parse(confidence.toStringAsFixed(2)),
      matchScore: double.parse(matchScore.toStringAsFixed(2)),
      observations: allObservations.take(3 + rng.nextInt(2)).toList(),
      discrepancies: verdictResult == VerdictResult.passed
          ? allDiscrepancies.take(1).toList()
          : allDiscrepancies.take(2 + rng.nextInt(2)).toList(),
      standardsApplied: [
        'Floor must be visibly clean and dry',
        'Mirrors and fixtures streak-free',
        'Dispensers filled and functional',
      ],
      recommendation: verdictResult == VerdictResult.passed
          ? 'Good job overall. Minor touch-up may be needed.'
          : verdictResult == VerdictResult.needsReview
              ? 'Acceptable work but some areas need attention. Supervisor review recommended.'
              : 'Multiple issues found. Re-cleaning recommended before approval.',
      complianceLogId: complianceId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Task'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Task info
            Text(
              widget.task.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.location_on, size: 14, color: AppColors.gray400),
                const SizedBox(width: 4),
                Text(
                  widget.task.location,
                  style: const TextStyle(fontSize: 14, color: AppColors.gray600),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Step 1: Photos
            const Text(
              'STEP 1: PHOTOS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: AppColors.gray400,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      PhotoBox(
                        photoPath: widget.task.refPhoto,
                        label: 'Reference',
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Reference Photo',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.gray600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      PhotoBox(
                        photoPath: _completionPhotoPath,
                        label: 'Take Photo',
                        onTap: _isVerifying || _verdict != null
                            ? null
                            : () async {
                                final path = await pickAndSavePhoto(context);
                                if (path != null && mounted) {
                                  setState(() => _completionPhotoPath = path);
                                }
                              },
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Completion Photo',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.gray600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Step 2: Voice Note
            const Text(
              'STEP 2: VOICE NOTE (OPTIONAL)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: AppColors.gray400,
              ),
            ),
            const SizedBox(height: 12),
            if (_voiceNote != null && _voiceNote!.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.green50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.mic, size: 16, color: AppColors.green500),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _voiceNote!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                          color: AppColors.gray900,
                        ),
                      ),
                    ),
                    if (!_isVerifying && _verdict == null)
                      GestureDetector(
                        onTap: () => setState(() => _voiceNote = null),
                        child: const Icon(Icons.close, size: 16, color: AppColors.gray400),
                      ),
                  ],
                ),
              )
            else if (_isRecording)
              _buildRecordingPanel()
            else
              OutlinedButton.icon(
                onPressed: _isVerifying || _verdict != null
                    ? null
                    : _startRecording,
                icon: const Icon(Icons.mic, size: 18),
                label: const Text('Record Voice Note'),
              ),
            const SizedBox(height: 24),

            // Submit button or AI steps
            if (_verdict == null && !_isVerifying && _errorMessage == null) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _startVerification,
                  icon: const Icon(Icons.smart_toy, size: 18),
                  label: const Text('Submit & Verify with AI'),
                ),
              ),
            ],

            if (_isVerifying || _verdict != null || _errorMessage != null) ...[
              const Text(
                'AI VERIFICATION',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: AppColors.gray400,
                ),
              ),
              const SizedBox(height: 12),
              AiLoadingSteps(steps: _steps),
            ],

            // Tool call log (shown during real API flow)
            if (_logEntries.isNotEmpty) ...[
              const SizedBox(height: 16),
              ToolCallLog(entries: _logEntries),
            ],

            // Error state with retry
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.red100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.red500.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.error_outline, size: 18, color: AppColors.red500),
                        SizedBox(width: 8),
                        Text(
                          'Verification Failed',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.red500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(fontSize: 13, color: AppColors.gray900),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          // Reset steps
                          for (final step in _steps) {
                            step.state = AiStepState.pending;
                          }
                          setState(() {
                            _errorMessage = null;
                          });
                          _startVerification();
                        },
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Retry'),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_verdict != null) ...[
              const SizedBox(height: 16),
              VerdictDisplay(verdict: _verdict!),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    showAppToast(context, 'Submission sent for supervisor review');
                    Navigator.pop(context, true);
                  },
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Done — View Tasks'),
                ),
              ),
            ],

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
