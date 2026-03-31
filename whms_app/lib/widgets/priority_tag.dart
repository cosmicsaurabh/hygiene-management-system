import 'package:flutter/material.dart';
import '../models/task.dart';
import '../utils/constants.dart';

class PriorityTag extends StatelessWidget {
  final TaskPriority priority;

  const PriorityTag({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: priorityBgColor(priority),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        taskPriorityLabel(priority),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: priorityColor(priority),
        ),
      ),
    );
  }
}
