import 'package:intl/intl.dart';

String timeAgo(DateTime dateTime) {
  final now = DateTime.now();
  final diff = now.difference(dateTime);

  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return DateFormat('dd MMM').format(dateTime);
}

String formatDeadline(DateTime dateTime) {
  return DateFormat('dd MMM HH:mm').format(dateTime);
}

String generateTaskTitle(String type, String location) {
  final shortLocation = location.split('—').first.trim();
  final capitalType = type[0].toUpperCase() + type.substring(1);
  return '$capitalType — $shortLocation';
}
