import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/offline_queue_item.dart';
import '../models/submission.dart';
import '../models/verdict.dart';
import '../services/claude_service.dart';
import '../services/database_service.dart';
import '../screens/settings_screen.dart' show getApiKey;
import '../utils/photo_utils.dart';
import 'task_provider.dart';

class OfflineQueueNotifier extends ChangeNotifier {
  final TaskNotifier _taskNotifier;
  List<OfflineQueueItem> _items;
  bool _isSyncing = false;

  OfflineQueueNotifier(this._taskNotifier, [List<OfflineQueueItem> initial = const []])
      : _items = List.from(initial);

  List<OfflineQueueItem> get items => _items;
  bool get isSyncing => _isSyncing;

  int get pendingCount => _items.where((i) => i.status == QueueStatus.pending).length;

  Future<void> refresh() async {
    _items = await DatabaseService.getOfflineQueue();
    notifyListeners();
  }

  Future<void> enqueue(OfflineQueueItem item) async {
    await DatabaseService.addToQueue(item);
    _items = [..._items, item];
    notifyListeners();
  }

  Future<void> updateItemStatus(String id, QueueStatus status) async {
    await DatabaseService.updateQueueStatus(id, status);
    _items = [
      for (final item in _items)
        if (item.id == id) item.copyWith(status: status) else item,
    ];
    notifyListeners();
  }

  Future<void> clearSynced() async {
    await DatabaseService.clearSyncedItems();
    _items = _items.where((i) => i.status != QueueStatus.synced).toList();
    notifyListeners();
  }

  Future<void> syncItem(String id) async {
    await updateItemStatus(id, QueueStatus.syncing);

    try {
      final item = _items.firstWhere((i) => i.id == id);

      // Find the task for context
      final task = _taskNotifier.tasks.where((t) => t.id == item.taskId).firstOrNull;

      Verdict verdict;
      final apiKey = await getApiKey();

      if (apiKey != null && apiKey.isNotEmpty && task != null && item.photoData != null) {
        // Real API verification
        final completionBase64 = await imageToBase64(item.photoData!);
        final completionMime = getMimeType(item.photoData!);

        String? refBase64;
        String? refMime;
        if (task.refPhoto != null) {
          refBase64 = await imageToBase64(task.refPhoto!);
          refMime = getMimeType(task.refPhoto!);
        }

        verdict = await ClaudeService.verifyCompletion(
          task: task,
          completionPhotoBase64: completionBase64,
          completionMimeType: completionMime,
          apiKey: apiKey,
          refPhotoBase64: refBase64,
          refMimeType: refMime,
        );
      } else {
        // Mock verdict
        verdict = _generateMockVerdict();
      }

      final submission = Submission(
        photoData: item.photoData,
        voiceNote: item.voiceNote,
        verdict: verdict,
        supervisorAction: SupervisorAction.pendingReview,
      );

      await _taskNotifier.addSubmission(item.taskId, submission);
      await updateItemStatus(id, QueueStatus.synced);
    } catch (_) {
      await updateItemStatus(id, QueueStatus.failed);
    }
  }

  Future<int> syncAll() async {
    if (_isSyncing) return 0;
    _isSyncing = true;

    final pending = _items.where((i) => i.status == QueueStatus.pending).toList();
    int synced = 0;

    for (final item in pending) {
      await syncItem(item.id);
      final updated = _items.firstWhere((i) => i.id == item.id);
      if (updated.status == QueueStatus.synced) synced++;
    }

    _isSyncing = false;
    return synced;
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
}
