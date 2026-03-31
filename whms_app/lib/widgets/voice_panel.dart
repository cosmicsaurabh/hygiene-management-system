import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart' show openAppSettings;
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/voice_provider.dart';
import '../services/voice_service.dart' show MicPermissionStatus;

/// A panel that shows transcript, confidence, and detected command.
/// Used as a bottom sheet for global voice commands.
class VoiceCommandPanel extends StatefulWidget {
  const VoiceCommandPanel({super.key});

  @override
  State<VoiceCommandPanel> createState() => _VoiceCommandPanelState();
}

class _VoiceCommandPanelState extends State<VoiceCommandPanel> {
  final _textController = TextEditingController();
  bool _useTextFallback = false;
  MicPermissionStatus? _micStatus;

  @override
  void initState() {
    super.initState();
    _startVoice();
  }

  Future<void> _startVoice() async {
    final notifier = context.read<VoiceNotifier>();
    await notifier.initialize();

    if (!notifier.isAvailable) {
      if (mounted) {
        setState(() {
          _micStatus = notifier.micPermissionStatus ?? MicPermissionStatus.denied;
          _useTextFallback = true;
        });
      }
      return;
    }

    await notifier.startListening(mode: VoiceMode.global);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _confirm(String command) {
    context.read<VoiceNotifier>().stopListening();
    Navigator.pop(context, command);
  }

  void _cancel() {
    context.read<VoiceNotifier>().cancel();
    Navigator.pop(context);
  }

  void _submitText() {
    final command = detectVoiceCommand(_textController.text);
    if (command != null) {
      Navigator.pop(context, command);
    }
  }

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceNotifier>();
    final voiceState = voice.state;
    final detectedCommand = detectVoiceCommand(voiceState.transcript);
    final confidenceOk = voiceState.confidence >= 0.6 || detectedCommand != null;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.gray400,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Row(
              children: [
                Icon(
                  _useTextFallback ? Icons.keyboard : Icons.mic,
                  color: voiceState.isListening ? AppColors.red500 : AppColors.green800,
                ),
                const SizedBox(width: 8),
                Text(
                  _useTextFallback
                      ? 'Type a Command'
                      : voiceState.isListening
                          ? 'Listening...'
                          : 'Voice Command',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                if (!_useTextFallback)
                  TextButton(
                    onPressed: () => setState(() => _useTextFallback = true),
                    child: const Text('Type instead'),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            if (_micStatus != null && _micStatus != MicPermissionStatus.granted) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.amber100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.amber500.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.mic_off, size: 18, color: AppColors.amber500),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _micStatus == MicPermissionStatus.permanentlyDenied
                                ? 'Microphone permission was permanently denied. '
                                    'Please enable it in your device settings.'
                                : 'Microphone permission denied or speech recognition unavailable. '
                                    'Type a command below instead.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.amber500,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_micStatus == MicPermissionStatus.permanentlyDenied) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => openAppSettings(),
                          icon: const Icon(Icons.settings, size: 16),
                          label: const Text('Open Settings'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.amber500,
                            side: const BorderSide(color: AppColors.amber500),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            if (_useTextFallback) ...[
              TextField(
                controller: _textController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Type: accept, start, complete, done...',
                  prefixIcon: Icon(Icons.text_fields),
                ),
                onSubmitted: (_) => _submitText(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _cancel,
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submitText,
                      child: const Text('Confirm'),
                    ),
                  ),
                ],
              ),
            ] else ...[
              // Transcript display
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 60),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: voiceState.isListening
                      ? AppColors.red100
                      : AppColors.gray100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: voiceState.isListening
                        ? AppColors.red500.withValues(alpha: 0.3)
                        : AppColors.gray200,
                  ),
                ),
                child: Text(
                  voiceState.transcript.isEmpty
                      ? (voiceState.isListening
                          ? 'Say a command: "accept", "start", "complete"...'
                          : 'Tap mic to start')
                      : voiceState.transcript,
                  style: TextStyle(
                    fontSize: 16,
                    fontStyle: voiceState.transcript.isEmpty
                        ? FontStyle.italic
                        : FontStyle.normal,
                    color: voiceState.transcript.isEmpty
                        ? AppColors.gray400
                        : AppColors.gray900,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Confidence + detected command
              if (voiceState.transcript.isNotEmpty) ...[
                Row(
                  children: [
                    // Confidence
                    Text(
                      'Confidence: ${(voiceState.confidence * 100).round()}%',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: confidenceOk
                            ? AppColors.green500
                            : AppColors.amber500,
                      ),
                    ),
                    const SizedBox(width: 16),
                    if (detectedCommand != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.green100,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '→ ${detectedCommand.toUpperCase()}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.green800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
              ],

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _cancel,
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (voiceState.isListening)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            context.read<VoiceNotifier>().stopListening(),
                        icon: const Icon(Icons.stop, size: 18),
                        label: const Text('Stop'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.red500,
                        ),
                      ),
                    )
                  else if (detectedCommand != null)
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _confirm(detectedCommand),
                        child: Text(
                            'Confirm: ${detectedCommand.toUpperCase()}'),
                      ),
                    )
                  else
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => context
                            .read<VoiceNotifier>()
                            .startListening(mode: VoiceMode.global),
                        icon: const Icon(Icons.mic, size: 18),
                        label: const Text('Try Again'),
                      ),
                    ),
                ],
              ),
            ],

            // Supported commands hint
            const SizedBox(height: 12),
            const Text(
              'Commands: accept · start · complete · done · ho gaya · shuru · khatam',
              style: TextStyle(fontSize: 11, color: AppColors.gray400),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows the voice command bottom sheet. Returns the detected command string
/// ('accept', 'start', 'complete') or null.
Future<String?> showVoiceCommandPanel(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const VoiceCommandPanel(),
  );
}
