enum QuestionSourceType { memoryBased, preMec, predicted }

extension QuestionSourceTypeX on QuestionSourceType {
  String get label => switch (this) {
        QuestionSourceType.memoryBased => 'Memory-Based',
        QuestionSourceType.preMec => 'Pre-MEC Archive',
        QuestionSourceType.predicted => 'AI-Predicted',
      };

  static QuestionSourceType fromDb(String raw) => switch (raw) {
        'memory_based' => QuestionSourceType.memoryBased,
        'pre_mec' => QuestionSourceType.preMec,
        'predicted' => QuestionSourceType.predicted,
        _ => QuestionSourceType.memoryBased,
      };
}

class SubjectStat {
  final int id;
  final String name;
  final int mecQuota;
  final double avgHighYieldScore;

  const SubjectStat({
    required this.id,
    required this.name,
    required this.mecQuota,
    required this.avgHighYieldScore,
  });
}

class ConceptInsight {
  final int id;
  final String conceptName;
  final String chapterName;
  final String subjectName;
  final double predictionScore; // 0.0 - 1.0
  final double avgPerYear;
  final int? lastSeenYearBs;
  final bool isOverdue;

  const ConceptInsight({
    required this.id,
    required this.conceptName,
    required this.chapterName,
    required this.subjectName,
    required this.predictionScore,
    required this.avgPerYear,
    this.lastSeenYearBs,
    required this.isOverdue,
  });
}

class RoiItem {
  final ConceptInsight concept;
  final int attemptedCount;
  final double accuracy; // 0.0 - 1.0
  final double roiScore; // predictionScore * (1 - accuracy)

  const RoiItem({
    required this.concept,
    required this.attemptedCount,
    required this.accuracy,
    required this.roiScore,
  });
}

class Question {
  final int id;
  final int conceptId;
  final String subjectName;
  final String chapterName;
  final String conceptName;
  final String stem;
  final String? imageUrl;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final QuestionSourceType sourceType;
  final int? examYearBs;
  final int difficulty;

  const Question({
    required this.id,
    required this.conceptId,
    required this.subjectName,
    required this.chapterName,
    required this.conceptName,
    required this.stem,
    this.imageUrl,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.sourceType,
    this.examYearBs,
    required this.difficulty,
  });
}

class ExamSet {
  final int id;
  final String title;
  final String description;
  final String setType; // past_paper | predicted_mock | high_yield_drill
  final int durationMinutes;
  final double negativeMark;
  final int questionCount;

  const ExamSet({
    required this.id,
    required this.title,
    required this.description,
    required this.setType,
    required this.durationMinutes,
    required this.negativeMark,
    required this.questionCount,
  });
}
