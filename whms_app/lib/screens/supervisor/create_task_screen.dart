import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../theme/app_theme.dart';
import '../../models/task.dart';
import '../../providers/task_provider.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/photo_box.dart';
import '../../widgets/toast_notification.dart';
import '../../utils/photo_utils.dart';

class CreateTaskScreen extends StatefulWidget {
  const CreateTaskScreen({super.key});

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();

  TaskType _type = TaskType.cleaning;
  TaskPriority _priority = TaskPriority.medium;
  String _janitorId = 'j1';
  DateTime _deadline = DateTime.now().add(const Duration(hours: 4));
  String? _refPhotoPath;

  @override
  void dispose() {
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitTask() async {
    if (!_formKey.currentState!.validate()) return;

    final location = _locationController.text.trim();
    final janitor = getJanitorById(_janitorId);
    final title = generateTaskTitle(_type.name, location);
    final task = Task(
      id: const Uuid().v4(),
      title: title,
      location: location,
      type: _type,
      priority: _priority,
      status: TaskStatus.pending,
      janitorId: _janitorId,
      notes: _notesController.text.trim(),
      refPhoto: _refPhotoPath,
      createdAt: DateTime.now(),
      deadline: _deadline,
      activity: [
        ActivityEntry(
          description: 'Task created and assigned to ${janitor.name}',
          timestamp: DateTime.now(),
        ),
      ],
    );

    await context.read<TaskNotifier>().createTask(task);

    if (!mounted) return;
    showAppToast(context, 'Task created and assigned to ${janitor.name}');
    context.go('/supervisor/tasks');
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline),
    );
    if (time == null || !mounted) return;

    setState(() {
      _deadline = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Create Task', style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 20),

            // Location
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'LOCATION',
                hintText: 'e.g. Washroom B2 — Ground Floor',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Location is required' : null,
            ),
            const SizedBox(height: 16),

            // Type & Priority row
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<TaskType>(
                    initialValue: _type,
                    decoration: const InputDecoration(
                      labelText: 'TYPE',
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    ),
                    items: TaskType.values.map((t) {
                      final label = taskTypeLabel(t);
                      final icon = switch (t) {
                        TaskType.cleaning => Icons.cleaning_services,
                        TaskType.restocking => Icons.inventory_2,
                        TaskType.inspection => Icons.search,
                      };
                      return DropdownMenuItem(
                        value: t,
                        child: Row(
                          children: [
                            Icon(icon, size: 16, color: AppColors.gray600),
                            const SizedBox(width: 8),
                            Text(label),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _type = v);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<TaskPriority>(
                    initialValue: _priority,
                    decoration: const InputDecoration(
                      labelText: 'PRIORITY',
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    ),
                    items: TaskPriority.values.map((p) {
                      return DropdownMenuItem(
                        value: p,
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: priorityColor(p),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(taskPriorityLabel(p)),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _priority = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Assign Janitor
            DropdownButtonFormField<String>(
              initialValue: _janitorId,
              decoration: const InputDecoration(
                labelText: 'ASSIGN TO',
                prefixIcon: Icon(Icons.person_outline),
              ),
              items: kJanitors.map((j) {
                return DropdownMenuItem(
                  value: j.id,
                  child: Text('${j.avatar} ${j.name} — ${j.zone}'),
                );
              }).toList(),
              onChanged: (v) {
                if (v != null) setState(() => _janitorId = v);
              },
            ),
            const SizedBox(height: 16),

            // Deadline picker
            GestureDetector(
              onTap: _pickDeadline,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'DEADLINE',
                  prefixIcon: Icon(Icons.schedule_outlined),
                  suffixIcon: Icon(Icons.calendar_today, size: 18),
                ),
                child: Text(
                  _formatDeadlineDisplay(_deadline),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Notes
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'NOTES',
                hintText: 'Additional instructions...',
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 40),
                  child: Icon(Icons.notes_outlined),
                ),
                alignLabelWithHint: true,
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 20),

            // Reference Photo
            const Text(
              'REFERENCE PHOTO',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
                color: AppColors.gray600,
              ),
            ),
            const SizedBox(height: 8),
            PhotoBox(
              photoPath: _refPhotoPath,
              label: 'Add Reference Photo',
              onTap: () async {
                final path = await pickAndSavePhoto(context);
                if (path != null && mounted) {
                  setState(() => _refPhotoPath = path);
                }
              },
            ),
            const SizedBox(height: 24),

            // Submit button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _submitTask,
                icon: const Icon(Icons.send, size: 18),
                label: const Text('Create & Assign'),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  String _formatDeadlineDisplay(DateTime dt) {
    final diff = dt.difference(DateTime.now());
    final timeStr =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    final dateStr = '${dt.day} ${_monthName(dt.month)} ${dt.year}';
    final relative = diff.inHours >= 1 ? '(in ${diff.inHours}h)' : '';
    return '$dateStr at $timeStr $relative';
  }

  String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }
}
