import 'dart:convert';
import 'submission.dart';

enum TaskType { cleaning, restocking, inspection }

enum TaskPriority { low, medium, high, urgent }

enum TaskStatus { pending, accepted, inprogress, completed, failed }

class ActivityEntry {
  final String description;
  final DateTime timestamp;

  ActivityEntry({
    required this.description,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'description': description,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ActivityEntry.fromMap(Map<String, dynamic> map) => ActivityEntry(
        description: map['description'] as String,
        timestamp: DateTime.parse(map['timestamp'] as String),
      );
}

class Task {
  final String id;
  final String title;
  final String location;
  final TaskType type;
  final TaskPriority priority;
  final TaskStatus status;
  final String janitorId;
  final String notes;
  final String? refPhoto;
  final DateTime createdAt;
  final DateTime deadline;
  final List<ActivityEntry> activity;
  final Submission? submission;

  Task({
    required this.id,
    required this.title,
    required this.location,
    required this.type,
    required this.priority,
    required this.status,
    required this.janitorId,
    this.notes = '',
    this.refPhoto,
    required this.createdAt,
    required this.deadline,
    List<ActivityEntry>? activity,
    this.submission,
  }) : activity = activity ?? [];

  Task copyWith({
    String? id,
    String? title,
    String? location,
    TaskType? type,
    TaskPriority? priority,
    TaskStatus? status,
    String? janitorId,
    String? notes,
    String? refPhoto,
    DateTime? createdAt,
    DateTime? deadline,
    List<ActivityEntry>? activity,
    Submission? submission,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      location: location ?? this.location,
      type: type ?? this.type,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      janitorId: janitorId ?? this.janitorId,
      notes: notes ?? this.notes,
      refPhoto: refPhoto ?? this.refPhoto,
      createdAt: createdAt ?? this.createdAt,
      deadline: deadline ?? this.deadline,
      activity: activity ?? List.from(this.activity),
      submission: submission ?? this.submission,
    );
  }

  /// Convert to a flat map for SQLite row storage.
  /// Lists/objects are stored as JSON strings.
  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'location': location,
        'type': type.name,
        'priority': priority.name,
        'status': status.name,
        'janitorId': janitorId,
        'notes': notes,
        'refPhoto': refPhoto,
        'createdAt': createdAt.toIso8601String(),
        'deadline': deadline.toIso8601String(),
        'activity': jsonEncode(activity.map((a) => a.toMap()).toList()),
        'submission': submission?.toJsonString(),
      };

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'] as String,
      title: map['title'] as String,
      location: map['location'] as String,
      type: TaskType.values.firstWhere((e) => e.name == map['type']),
      priority: TaskPriority.values.firstWhere((e) => e.name == map['priority']),
      status: TaskStatus.values.firstWhere((e) => e.name == map['status']),
      janitorId: map['janitorId'] as String,
      notes: map['notes'] as String? ?? '',
      refPhoto: map['refPhoto'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      deadline: DateTime.parse(map['deadline'] as String),
      activity: (jsonDecode(map['activity'] as String) as List)
          .map((e) => ActivityEntry.fromMap(e as Map<String, dynamic>))
          .toList(),
      submission: map['submission'] != null
          ? Submission.fromJsonString(map['submission'] as String)
          : null,
    );
  }
}
