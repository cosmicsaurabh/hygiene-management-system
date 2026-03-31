import '../models/task.dart';
import '../models/submission.dart';
import '../models/verdict.dart';

List<Task> getSeedTasks() {
  final now = DateTime.now();
  return [
    Task(
      id: 't1',
      title: 'Cleaning — Washroom B2',
      location: 'Washroom B2 — Gate 4',
      type: TaskType.cleaning,
      priority: TaskPriority.urgent,
      status: TaskStatus.pending,
      janitorId: 'j1',
      notes: 'Deep clean required. Pay special attention to floor tiles and mirrors.',
      createdAt: now.subtract(const Duration(hours: 2)),
      deadline: now.add(const Duration(hours: 2)),
      activity: [
        ActivityEntry(
          description: 'Task created and assigned to Ramesh Kumar',
          timestamp: now.subtract(const Duration(hours: 2)),
        ),
      ],
    ),
    Task(
      id: 't2',
      title: 'Restocking — Main Lobby',
      location: 'Main Lobby — Level 1',
      type: TaskType.restocking,
      priority: TaskPriority.high,
      status: TaskStatus.accepted,
      janitorId: 'j2',
      notes: 'Restock soap dispensers and paper towels.',
      createdAt: now.subtract(const Duration(hours: 3)),
      deadline: now.add(const Duration(hours: 1)),
      activity: [
        ActivityEntry(
          description: 'Task created and assigned to Suresh Patel',
          timestamp: now.subtract(const Duration(hours: 3)),
        ),
        ActivityEntry(
          description: 'Task accepted by Suresh Patel',
          timestamp: now.subtract(const Duration(hours: 2, minutes: 30)),
        ),
      ],
    ),
    Task(
      id: 't3',
      title: 'Inspection — Food Court',
      location: 'Food Court — Level 2',
      type: TaskType.inspection,
      priority: TaskPriority.medium,
      status: TaskStatus.inprogress,
      janitorId: 'j3',
      notes: 'Routine hygiene inspection of food court washrooms.',
      createdAt: now.subtract(const Duration(hours: 4)),
      deadline: now.add(const Duration(hours: 3)),
      activity: [
        ActivityEntry(
          description: 'Task created and assigned to Anjali Singh',
          timestamp: now.subtract(const Duration(hours: 4)),
        ),
        ActivityEntry(
          description: 'Task accepted by Anjali Singh',
          timestamp: now.subtract(const Duration(hours: 3, minutes: 30)),
        ),
        ActivityEntry(
          description: 'Task started by Anjali Singh',
          timestamp: now.subtract(const Duration(hours: 1)),
        ),
      ],
    ),
    Task(
      id: 't4',
      title: 'Cleaning — Entry Gate 1',
      location: 'Entry Gate 1',
      type: TaskType.cleaning,
      priority: TaskPriority.low,
      status: TaskStatus.completed,
      janitorId: 'j1',
      notes: 'Standard cleaning of entry gate area.',
      createdAt: now.subtract(const Duration(hours: 6)),
      deadline: now.subtract(const Duration(hours: 2)),
      activity: [
        ActivityEntry(
          description: 'Task created and assigned to Ramesh Kumar',
          timestamp: now.subtract(const Duration(hours: 6)),
        ),
        ActivityEntry(
          description: 'Task accepted by Ramesh Kumar',
          timestamp: now.subtract(const Duration(hours: 5, minutes: 30)),
        ),
        ActivityEntry(
          description: 'Task started by Ramesh Kumar',
          timestamp: now.subtract(const Duration(hours: 4)),
        ),
        ActivityEntry(
          description: 'Completion submitted for AI verification',
          timestamp: now.subtract(const Duration(hours: 3)),
        ),
        ActivityEntry(
          description: 'AI verification complete — Passed (92% confidence)',
          timestamp: now.subtract(const Duration(hours: 2, minutes: 55)),
        ),
      ],
      submission: Submission(
        photoData: null,
        voiceNote: 'Safai ho gayi hai, floor aur mirrors saaf kar diye.',
        verdict: Verdict(
          verdict: VerdictResult.passed,
          confidence: 0.92,
          matchScore: 0.89,
          observations: [
            'Floor visibly clean and dry',
            'Mirrors streak-free',
            'Waste bins emptied',
            'Soap dispensers filled',
          ],
          discrepancies: [
            'Minor water spots near entrance',
          ],
          standardsApplied: [
            'Floor must be visibly clean and dry',
            'Mirrors and fixtures streak-free',
            'Dispensers filled and functional',
          ],
          recommendation: 'Good job overall. Minor touch-up needed near entrance area.',
          complianceLogId: 'CLG-ABC123',
        ),
        supervisorAction: SupervisorAction.pendingReview,
      ),
    ),
  ];
}
