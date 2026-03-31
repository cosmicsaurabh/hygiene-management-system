import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../models/submission.dart';
import '../providers/task_provider.dart';
import '../providers/role_provider.dart';
import '../utils/constants.dart';
import '../widgets/task_detail_sheet.dart';
import '../widgets/toast_notification.dart';
import '../screens/completion_screen.dart';

/// Opens the task detail sheet and handles the returned action.
Future<void> openTaskDetail(BuildContext context, Task task) async {
  final role = context.read<RoleNotifier>().value;
  final action = await showTaskDetailSheet(context, task, role);
  if (action == null || !context.mounted) return;

  final notifier = context.read<TaskNotifier>();
  final janitor = getJanitorById(task.janitorId);

  switch (action) {
    case 'accept':
      HapticFeedback.mediumImpact();
      await notifier.updateStatus(task.id, TaskStatus.accepted, 'Task accepted by ${janitor.name}');
      if (context.mounted) showAppToast(context, 'Task accepted');

    case 'start':
      HapticFeedback.mediumImpact();
      await notifier.updateStatus(task.id, TaskStatus.inprogress, 'Task started by ${janitor.name}');
      if (context.mounted) showAppToast(context, 'Work started');

    case 'complete':
      HapticFeedback.lightImpact();
      if (!context.mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CompletionScreen(task: task)),
      );

    case 'approve':
      HapticFeedback.mediumImpact();
      await notifier.supervisorAction(task.id, SupervisorAction.approved);
      if (context.mounted) showAppToast(context, 'Task approved');

    case 'reject':
      HapticFeedback.mediumImpact();
      await notifier.supervisorAction(task.id, SupervisorAction.rejected);
      if (context.mounted) showAppToast(context, 'Task rejected', type: ToastType.error);
  }
}
