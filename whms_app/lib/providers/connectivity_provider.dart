import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/connectivity_service.dart';

/// Combines real network state + manual offline override.
/// Also handles auto-sync when coming back online.
class ConnectivityNotifier extends ChangeNotifier {
  bool _manualOverride = false;
  bool _realOnline = true;
  StreamSubscription<bool>? _sub;

  /// Callback to trigger sync — set by main.dart after OfflineQueueNotifier is created.
  VoidCallback? onBackOnline;

  ConnectivityNotifier() {
    _init();
  }

  Future<void> _init() async {
    _realOnline = await ConnectivityService.checkConnection();
    notifyListeners();

    _sub = ConnectivityService.onConnectivityChanged.listen((online) {
      final wasOffline = isOffline;
      _realOnline = online;
      notifyListeners();

      // Auto-sync: if we just came back online, trigger callback
      if (wasOffline && !isOffline) {
        onBackOnline?.call();
      }
    });
  }

  bool get isOffline => _manualOverride || !_realOnline;

  bool get manualOverride => _manualOverride;

  void toggleManualOverride() {
    final wasOffline = isOffline;
    _manualOverride = !_manualOverride;
    notifyListeners();

    // If toggling back to online, trigger auto-sync
    if (wasOffline && !isOffline) {
      onBackOnline?.call();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
