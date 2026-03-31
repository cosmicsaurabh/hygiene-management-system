import 'package:flutter/foundation.dart';
import '../services/voice_service.dart';

enum VoiceMode { global, completion }

class VoiceState {
  final bool isListening;
  final String transcript;
  final double confidence;
  final VoiceMode mode;
  final bool isAvailable;
  final String? error;

  const VoiceState({
    this.isListening = false,
    this.transcript = '',
    this.confidence = 0.0,
    this.mode = VoiceMode.global,
    this.isAvailable = false,
    this.error,
  });

  VoiceState copyWith({
    bool? isListening,
    String? transcript,
    double? confidence,
    VoiceMode? mode,
    bool? isAvailable,
    String? error,
  }) {
    return VoiceState(
      isListening: isListening ?? this.isListening,
      transcript: transcript ?? this.transcript,
      confidence: confidence ?? this.confidence,
      mode: mode ?? this.mode,
      isAvailable: isAvailable ?? this.isAvailable,
      error: error,
    );
  }
}

class VoiceNotifier extends ChangeNotifier {
  final VoiceService _service = VoiceService();
  VoiceState _state = const VoiceState();

  VoiceState get state => _state;

  // Convenience getters used by widgets
  bool get isListening => _state.isListening;
  String get transcript => _state.transcript;
  double get confidence => _state.confidence;
  bool get isAvailable => _state.isAvailable;
  MicPermissionStatus? get micPermissionStatus => _service.permissionStatus;

  Future<void> initialize() async {
    final available = await _service.initialize();
    _state = _state.copyWith(isAvailable: available);
    notifyListeners();
  }

  Future<void> startListening({VoiceMode mode = VoiceMode.global}) async {
    if (!_state.isAvailable) {
      _state = _state.copyWith(error: 'Speech recognition not available');
      notifyListeners();
      return;
    }

    _state = _state.copyWith(
      isListening: true,
      transcript: '',
      confidence: 0.0,
      mode: mode,
      error: null,
    );
    notifyListeners();

    await _service.startListening(
      onResult: (result) {
        _state = _state.copyWith(
          transcript: result.recognizedWords,
          confidence: result.confidence,
          isListening: !result.finalResult,
        );
        notifyListeners();
      },
    );
  }

  Future<void> stopListening() async {
    await _service.stopListening();
    _state = _state.copyWith(isListening: false);
    notifyListeners();
  }

  Future<void> cancel() async {
    await _service.cancel();
    _state = _state.copyWith(
      isListening: false,
      transcript: '',
      confidence: 0.0,
    );
    notifyListeners();
  }

  void clearTranscript() {
    _state = _state.copyWith(transcript: '', confidence: 0.0);
    notifyListeners();
  }
}

/// Detects a voice command from the transcript. Returns the action string
/// ('accept', 'start', 'complete') or null if no match.
String? detectVoiceCommand(String transcript) {
  final text = transcript.toLowerCase().trim();
  if (text.isEmpty) return null;

  final acceptPatterns = [
    'accept', 'accept kar', 'qabool', 'sweekar', 'manzoor',
  ];
  for (final p in acceptPatterns) {
    if (text.contains(p)) return 'accept';
  }

  final startPatterns = [
    'start', 'shuru', 'kaam shuru', 'begin',
  ];
  for (final p in startPatterns) {
    if (text.contains(p)) return 'start';
  }

  final completePatterns = [
    'complete', 'ho gaya', 'ho gayi', 'safai ho', 'khatam', 'done', 'finish',
  ];
  for (final p in completePatterns) {
    if (text.contains(p)) return 'complete';
  }

  return null;
}
