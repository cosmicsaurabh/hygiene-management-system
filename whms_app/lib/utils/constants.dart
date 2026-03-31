import 'package:flutter/material.dart';
import '../models/janitor.dart';
import '../models/task.dart';
import '../theme/app_theme.dart';

enum UserRole { supervisor, janitor }

final List<Janitor> kJanitors = [
  Janitor(id: 'j1', name: 'Ramesh Kumar', zone: 'Ground Floor', avatar: '👷'),
  Janitor(id: 'j2', name: 'Suresh Patel', zone: 'First Floor', avatar: '👨‍🔧'),
  Janitor(id: 'j3', name: 'Anjali Singh', zone: 'Basement', avatar: '👩‍🔧'),
];

Janitor getJanitorById(String id) {
  return kJanitors.firstWhere(
    (j) => j.id == id,
    orElse: () => kJanitors.first,
  );
}

String taskTypeLabel(TaskType type) {
  switch (type) {
    case TaskType.cleaning:
      return 'Cleaning';
    case TaskType.restocking:
      return 'Restocking';
    case TaskType.inspection:
      return 'Inspection';
  }
}

String taskStatusLabel(TaskStatus status) {
  switch (status) {
    case TaskStatus.pending:
      return 'Pending';
    case TaskStatus.accepted:
      return 'Accepted';
    case TaskStatus.inprogress:
      return 'In Progress';
    case TaskStatus.completed:
      return 'Completed';
    case TaskStatus.failed:
      return 'Failed';
  }
}

String taskPriorityLabel(TaskPriority priority) {
  switch (priority) {
    case TaskPriority.low:
      return 'LOW';
    case TaskPriority.medium:
      return 'MEDIUM';
    case TaskPriority.high:
      return 'HIGH';
    case TaskPriority.urgent:
      return 'URGENT';
  }
}

Color statusColor(TaskStatus status) {
  switch (status) {
    case TaskStatus.pending:
      return AppColors.amber500;
    case TaskStatus.accepted:
      return AppColors.blue500;
    case TaskStatus.inprogress:
      return AppColors.purple500;
    case TaskStatus.completed:
      return AppColors.green500;
    case TaskStatus.failed:
      return AppColors.red500;
  }
}

Color statusBgColor(TaskStatus status) {
  switch (status) {
    case TaskStatus.pending:
      return AppColors.amber100;
    case TaskStatus.accepted:
      return AppColors.blue100;
    case TaskStatus.inprogress:
      return AppColors.purple100;
    case TaskStatus.completed:
      return AppColors.green100;
    case TaskStatus.failed:
      return AppColors.red100;
  }
}

Color priorityColor(TaskPriority priority) {
  switch (priority) {
    case TaskPriority.low:
      return AppColors.gray600;
    case TaskPriority.medium:
      return AppColors.blue500;
    case TaskPriority.high:
      return AppColors.amber500;
    case TaskPriority.urgent:
      return AppColors.red500;
  }
}

Color priorityBgColor(TaskPriority priority) {
  switch (priority) {
    case TaskPriority.low:
      return AppColors.gray100;
    case TaskPriority.medium:
      return AppColors.blue100;
    case TaskPriority.high:
      return AppColors.amber100;
    case TaskPriority.urgent:
      return AppColors.red100;
  }
}
