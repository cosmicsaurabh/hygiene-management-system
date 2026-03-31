import 'dart:convert';
import 'verdict.dart';

enum SupervisorAction { pendingReview, approved, rejected }

class Submission {
  final String? photoData;
  final String? voiceNote;
  final Verdict? verdict;
  final SupervisorAction supervisorAction;

  Submission({
    this.photoData,
    this.voiceNote,
    this.verdict,
    this.supervisorAction = SupervisorAction.pendingReview,
  });

  Submission copyWith({
    String? photoData,
    String? voiceNote,
    Verdict? verdict,
    SupervisorAction? supervisorAction,
  }) {
    return Submission(
      photoData: photoData ?? this.photoData,
      voiceNote: voiceNote ?? this.voiceNote,
      verdict: verdict ?? this.verdict,
      supervisorAction: supervisorAction ?? this.supervisorAction,
    );
  }

  Map<String, dynamic> toMap() => {
        'photoData': photoData,
        'voiceNote': voiceNote,
        'verdict': verdict?.toJsonString(),
        'supervisorAction': supervisorAction.name,
      };

  factory Submission.fromMap(Map<String, dynamic> map) {
    final actionStr = map['supervisorAction'] as String? ?? 'pendingReview';
    final action = actionStr == 'approved'
        ? SupervisorAction.approved
        : actionStr == 'rejected'
            ? SupervisorAction.rejected
            : SupervisorAction.pendingReview;

    return Submission(
      photoData: map['photoData'] as String?,
      voiceNote: map['voiceNote'] as String?,
      verdict: map['verdict'] != null
          ? Verdict.fromJsonString(map['verdict'] as String)
          : null,
      supervisorAction: action,
    );
  }

  String toJsonString() => jsonEncode(toMap());

  factory Submission.fromJsonString(String jsonStr) =>
      Submission.fromMap(jsonDecode(jsonStr) as Map<String, dynamic>);
}
