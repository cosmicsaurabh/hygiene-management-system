import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../models/task.dart';
import '../../providers/role_provider.dart';
import '../../providers/task_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/task_card.dart';
import '../../utils/task_actions.dart';
import '../../widgets/voice_panel.dart';
import '../../widgets/toast_notification.dart';
import '../../screens/completion_screen.dart';

class MyTasksScreen extends StatelessWidget {
  const MyTasksScreen({super.key});

  /// Returns true if the janitor has any tasks that voice commands can act on.
  bool _hasActionableTasks(List<Task> tasks) {
    return tasks.any((t) =>
        t.status == TaskStatus.pending ||
        t.status == TaskStatus.accepted ||
        t.status == TaskStatus.inprogress);
  }

  /// When multiple tasks match a command, let the user pick which one.
  Future<Task?> _pickTask(BuildContext context, List<Task> candidates, String action) async {
    if (candidates.length == 1) return candidates.first;

    return showModalBottomSheet<Task>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Multiple tasks to $action — pick one:',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ...candidates.map((task) => ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    leading: const Icon(Icons.cleaning_services, size: 20),
                    title: Text(task.title,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(task.location),
                    onTap: () => Navigator.pop(ctx, task),
                  )),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleVoiceCommand(BuildContext context, List<Task> tasks) async {
    final command = await showVoiceCommandPanel(context);
    if (command == null || !context.mounted) return;

    final notifier = context.read<TaskNotifier>();

    switch (command) {
      case 'accept':
        final candidates = tasks.where((t) => t.status == TaskStatus.pending).toList();
        if (candidates.isEmpty) {
          showAppToast(context, 'No pending tasks to accept', type: ToastType.warning);
          return;
        }
        final task = await _pickTask(context, candidates, 'accept');
        if (task == null || !context.mounted) return;
        HapticFeedback.heavyImpact();
        final janitor = getJanitorById(task.janitorId);
        await notifier.updateStatus(task.id, TaskStatus.accepted, 'Task accepted by ${janitor.name}');
        if (context.mounted) showAppToast(context, 'Task accepted: ${task.title}');

      case 'start':
        final candidates = tasks.where((t) => t.status == TaskStatus.accepted).toList();
        if (candidates.isEmpty) {
          showAppToast(context, 'No accepted tasks to start', type: ToastType.warning);
          return;
        }
        final task = await _pickTask(context, candidates, 'start');
        if (task == null || !context.mounted) return;
        HapticFeedback.heavyImpact();
        final janitor = getJanitorById(task.janitorId);
        await notifier.updateStatus(task.id, TaskStatus.inprogress, 'Task started by ${janitor.name}');
        if (context.mounted) showAppToast(context, 'Work started: ${task.title}');

      case 'complete':
        final candidates = tasks.where((t) => t.status == TaskStatus.inprogress).toList();
        if (candidates.isEmpty) {
          showAppToast(context, 'No in-progress tasks to complete', type: ToastType.warning);
          return;
        }
        final task = await _pickTask(context, candidates, 'complete');
        if (task == null || !context.mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CompletionScreen(task: task)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final janitorId = context.watch<JanitorIdNotifier>().value;
    final janitor = getJanitorById(janitorId);
    final tasks = context.watch<TaskNotifier>().janitorTasks(janitorId);

    final hasActionable = _hasActionableTasks(tasks);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'My Tasks — ${janitor.name}',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
              // Voice command button — disabled when no actionable tasks
              GestureDetector(
                onTap: hasActionable
                    ? () => _handleVoiceCommand(context, tasks)
                    : null,
                child: Opacity(
                  opacity: hasActionable ? 1.0 : 0.4,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: hasActionable ? AppColors.green800 : AppColors.gray400,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.mic, color: Colors.white, size: 22),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: tasks.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.task_alt, size: 48, color: AppColors.gray400),
                      SizedBox(height: 8),
                      Text('No tasks assigned', style: TextStyle(color: AppColors.gray400)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => context.read<TaskNotifier>().refresh(),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: tasks.length,
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      return TaskCard(
                        task: task,
                        showJanitor: false,
                        onTap: () => openTaskDetail(context, task),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
