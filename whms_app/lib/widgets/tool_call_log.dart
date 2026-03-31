import 'package:flutter/material.dart';
import '../services/claude_service.dart';

class LogEntry {
  final String message;
  final LogLevel level;
  final DateTime timestamp;

  LogEntry(this.message, this.level) : timestamp = DateTime.now();
}

/// Dark terminal-style widget showing real-time Claude API log entries.
class ToolCallLog extends StatelessWidget {
  final List<LogEntry> entries;
  const ToolCallLog({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 200),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E2E),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF313244)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header bar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: const BoxDecoration(
                color: Color(0xFF313244),
              ),
              child: const Row(
                children: [
                  Icon(Icons.terminal, size: 14, color: Color(0xFF6C7086)),
                  SizedBox(width: 6),
                  Text(
                    'API Log',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF6C7086),
                    ),
                  ),
                ],
              ),
            ),
            // Log entries
            Flexible(
              child: ListView.builder(
                padding: const EdgeInsets.all(10),
                shrinkWrap: true,
                itemCount: entries.length,
                itemBuilder: (_, i) => _LogLine(entry: entries[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogLine extends StatelessWidget {
  final LogEntry entry;
  const _LogLine({required this.entry});

  @override
  Widget build(BuildContext context) {
    final color = switch (entry.level) {
      LogLevel.info => const Color(0xFF6C7086),
      LogLevel.toolCall => const Color(0xFFF9E2AF),
      LogLevel.result => const Color(0xFFA6E3A1),
      LogLevel.error => const Color(0xFFF38BA8),
    };
    final prefix = switch (entry.level) {
      LogLevel.info => '›',
      LogLevel.toolCall => '⚡',
      LogLevel.result => '✓',
      LogLevel.error => '✗',
    };

    final time =
        '${entry.timestamp.hour.toString().padLeft(2, '0')}:${entry.timestamp.minute.toString().padLeft(2, '0')}:${entry.timestamp.second.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$time ',
              style: const TextStyle(color: Color(0xFF585B70)),
            ),
            TextSpan(
              text: '$prefix ${entry.message}',
              style: TextStyle(color: color),
            ),
          ],
        ),
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 12,
          height: 1.4,
        ),
      ),
    );
  }
}
