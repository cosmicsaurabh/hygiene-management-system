import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';
import '../../providers/task_provider.dart';
import '../../models/task.dart';
import '../../utils/constants.dart';
import '../../widgets/task_card.dart';
import '../../utils/task_actions.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  TaskStatus? _statusFilter;
  TaskPriority? _priorityFilter;

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TaskNotifier>().tasks;

    var filtered = tasks.toList();
    if (_statusFilter != null) {
      filtered = filtered.where((t) => t.status == _statusFilter).toList();
    }
    if (_priorityFilter != null) {
      filtered = filtered.where((t) => t.priority == _priorityFilter).toList();
    }

    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Text('All Tasks', style: Theme.of(context).textTheme.headlineLarge),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => context.go('/supervisor/create'),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New Task'),
              ),
            ],
          ),
        ),

        // Filters
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<TaskStatus?>(
                  initialValue: _statusFilter,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ...TaskStatus.values.map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(taskStatusLabel(s)),
                        )),
                  ],
                  onChanged: (v) => setState(() => _statusFilter = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<TaskPriority?>(
                  initialValue: _priorityFilter,
                  decoration: const InputDecoration(
                    labelText: 'Priority',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ...TaskPriority.values.map((p) => DropdownMenuItem(
                          value: p,
                          child: Text(taskPriorityLabel(p)),
                        )),
                  ],
                  onChanged: (v) => setState(() => _priorityFilter = v),
                ),
              ),
            ],
          ),
        ),

        // Task list
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.inbox_outlined, size: 48, color: AppColors.gray400),
                      SizedBox(height: 8),
                      Text('No tasks found', style: TextStyle(color: AppColors.gray400)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => context.read<TaskNotifier>().refresh(),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final task = filtered[index];
                      return TaskCard(
                        task: task,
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
