import 'package:flutter/foundation.dart';
import '../models/task.dart';
import '../models/submission.dart';
import '../services/database_service.dart';

class TaskNotifier extends ChangeNotifier {
  List<Task> _tasks;

  TaskNotifier(List<Task> initial) : _tasks = List.from(initial);

  List<Task> get tasks => _tasks;

  // Computed getters (replace derived Riverpod providers)
  int get pendingCount => _tasks.where((t) => t.status == TaskStatus.pending).length;

  int get activeCount => _tasks
      .where((t) => t.status == TaskStatus.accepted || t.status == TaskStatus.inprogress)
      .length;

  int get completedCount => _tasks.where((t) => t.status == TaskStatus.completed).length;

  int get reviewCount => _tasks
      .where((t) =>
          t.submission != null &&
          t.submission!.supervisorAction == SupervisorAction.pendingReview)
      .length;

  List<Task> janitorTasks(String janitorId) =>
      _tasks.where((t) => t.janitorId == janitorId).toList();

  Future<void> refresh() async {
    _tasks = await DatabaseService.getAllTasks();
    notifyListeners();
  }

  Future<void> createTask(Task task) async {
    await DatabaseService.saveTask(task);
    _tasks = [..._tasks, task];
    notifyListeners();
  }

  Future<void> updateStatus(String taskId, TaskStatus newStatus, String description) async {
    _tasks = [
      for (final task in _tasks)
        if (task.id == taskId)
          task.copyWith(
            status: newStatus,
            activity: [
              ...task.activity,
              ActivityEntry(description: description, timestamp: DateTime.now()),
            ],
          )
        else
          task,
    ];
    notifyListeners();
    final updated = _tasks.where((t) => t.id == taskId).firstOrNull;
    if (updated != null) await DatabaseService.saveTask(updated);
  }

  Future<void> addSubmission(String taskId, Submission submission) async {
    _tasks = [
      for (final task in _tasks)
        if (task.id == taskId)
          task.copyWith(
            status: TaskStatus.completed,
            submission: submission,
            activity: [
              ...task.activity,
              ActivityEntry(
                description: 'Completion submitted for AI verification',
                timestamp: DateTime.now(),
              ),
            ],
          )
        else
          task,
    ];
    notifyListeners();
    final updated = _tasks.where((t) => t.id == taskId).firstOrNull;
    if (updated != null) await DatabaseService.saveTask(updated);
  }

  Future<void> supervisorAction(String taskId, SupervisorAction action) async {
    final label = action == SupervisorAction.approved ? 'approved' : 'rejected';
    _tasks = [
      for (final task in _tasks)
        if (task.id == taskId && task.submission != null)
          task.copyWith(
            status: action == SupervisorAction.rejected
                ? TaskStatus.failed
                : task.status,
            submission: task.submission!.copyWith(supervisorAction: action),
            activity: [
              ...task.activity,
              ActivityEntry(
                description: 'Supervisor $label this task',
                timestamp: DateTime.now(),
              ),
            ],
          )
        else
          task,
    ];
    notifyListeners();
    final updated = _tasks.where((t) => t.id == taskId).firstOrNull;
    if (updated != null) await DatabaseService.saveTask(updated);
  }
}
