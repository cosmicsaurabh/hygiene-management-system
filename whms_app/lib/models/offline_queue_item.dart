enum QueueStatus { pending, syncing, synced, failed }

class OfflineQueueItem {
  final String id;
  final String taskId;
  final String taskTitle;
  final String? photoData;
  final String? voiceNote;
  final DateTime queuedAt;
  final QueueStatus status;

  OfflineQueueItem({
    required this.id,
    required this.taskId,
    required this.taskTitle,
    this.photoData,
    this.voiceNote,
    required this.queuedAt,
    this.status = QueueStatus.pending,
  });

  OfflineQueueItem copyWith({QueueStatus? status}) {
    return OfflineQueueItem(
      id: id,
      taskId: taskId,
      taskTitle: taskTitle,
      photoData: photoData,
      voiceNote: voiceNote,
      queuedAt: queuedAt,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'taskId': taskId,
        'taskTitle': taskTitle,
        'photoData': photoData,
        'voiceNote': voiceNote,
        'queuedAt': queuedAt.toIso8601String(),
        'status': status.name,
      };

  factory OfflineQueueItem.fromMap(Map<String, dynamic> map) {
    return OfflineQueueItem(
      id: map['id'] as String,
      taskId: map['taskId'] as String,
      taskTitle: map['taskTitle'] as String,
      photoData: map['photoData'] as String?,
      voiceNote: map['voiceNote'] as String?,
      queuedAt: DateTime.parse(map['queuedAt'] as String),
      status: QueueStatus.values.firstWhere((e) => e.name == map['status']),
    );
  }
}
