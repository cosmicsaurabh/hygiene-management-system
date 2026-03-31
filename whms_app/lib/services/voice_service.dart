import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_recognition_error.dart';

enum MicPermissionStatus { granted, denied, permanentlyDenied }

class VoiceService {
  final SpeechToText _stt = SpeechToText();
  bool _initialized = false;
  MicPermissionStatus? _permissionStatus;

  bool get isAvailable => _initialized && _stt.isAvailable;
  bool get isListening => _stt.isListening;
  MicPermissionStatus? get permissionStatus => _permissionStatus;

  /// Request microphone permission explicitly.
  /// Returns the permission status.
  Future<MicPermissionStatus> requestMicPermission() async {
    final status = await Permission.microphone.request();

    if (status.isGranted) {
      _permissionStatus = MicPermissionStatus.granted;
    } else if (status.isPermanentlyDenied) {
      _permissionStatus = MicPermissionStatus.permanentlyDenied;
    } else {
      _permissionStatus = MicPermissionStatus.denied;
    }

    return _permissionStatus!;
  }

  /// Initialize speech-to-text. Requests permission first.
  /// Returns true if available.
  Future<bool> initialize() async {
    if (_initialized) return _stt.isAvailable;

    // Request mic permission first
    final permStatus = await requestMicPermission();
    if (permStatus != MicPermissionStatus.granted) return false;

    _initialized = await _stt.initialize(
      onError: (_) {},
      onStatus: (_) {},
    );
    return _initialized && _stt.isAvailable;
  }

  /// Start listening. [onResult] fires for both interim and final results.
  Future<void> startListening({
    required void Function(SpeechRecognitionResult result) onResult,
    void Function(SpeechRecognitionError error)? onError,
    String locale = 'en_IN',
  }) async {
    if (!isAvailable) return;
    await _stt.listen(
      onResult: onResult,
      localeId: locale,
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.dictation,
        cancelOnError: false,
        partialResults: true,
      ),
    );
  }

  /// Stop listening.
  Future<void> stopListening() async {
    if (_stt.isListening) {
      await _stt.stop();
    }
  }

  /// Cancel listening without processing.
  Future<void> cancel() async {
    if (_stt.isListening) {
      await _stt.cancel();
    }
  }
}
