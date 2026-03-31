import 'dart:convert';

enum VerdictResult { passed, needsReview, failed }

class Verdict {
  final VerdictResult verdict;
  final double confidence;
  final double matchScore;
  final List<String> observations;
  final List<String> discrepancies;
  final List<String> standardsApplied;
  final String recommendation;
  final String complianceLogId;

  Verdict({
    required this.verdict,
    required this.confidence,
    required this.matchScore,
    required this.observations,
    required this.discrepancies,
    required this.standardsApplied,
    required this.recommendation,
    required this.complianceLogId,
  });

  Map<String, dynamic> toMap() => {
        'verdict': verdict.name,
        'confidence': confidence,
        'matchScore': matchScore,
        'observations': jsonEncode(observations),
        'discrepancies': jsonEncode(discrepancies),
        'standardsApplied': jsonEncode(standardsApplied),
        'recommendation': recommendation,
        'complianceLogId': complianceLogId,
      };

  factory Verdict.fromMap(Map<String, dynamic> map) {
    final verdictStr = map['verdict'] as String;
    final verdictResult = verdictStr == 'passed'
        ? VerdictResult.passed
        : verdictStr == 'needsReview'
            ? VerdictResult.needsReview
            : VerdictResult.failed;

    return Verdict(
      verdict: verdictResult,
      confidence: (map['confidence'] as num).toDouble(),
      matchScore: (map['matchScore'] as num).toDouble(),
      observations: List<String>.from(jsonDecode(map['observations'] as String)),
      discrepancies: List<String>.from(jsonDecode(map['discrepancies'] as String)),
      standardsApplied: List<String>.from(jsonDecode(map['standardsApplied'] as String)),
      recommendation: map['recommendation'] as String? ?? '',
      complianceLogId: map['complianceLogId'] as String? ?? '',
    );
  }

  /// For embedding as JSON text inside a parent row's column
  String toJsonString() => jsonEncode(toMap());

  factory Verdict.fromJsonString(String jsonStr) =>
      Verdict.fromMap(jsonDecode(jsonStr) as Map<String, dynamic>);
}
