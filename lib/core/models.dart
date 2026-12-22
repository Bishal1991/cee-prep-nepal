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
  final String examBoard;
  final int? examYearBs;
  final String questionStyle;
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
    this.examBoard = 'MEC_CEE',
    this.examYearBs,
    this.questionStyle = 'conceptual',
    required this.difficulty,
  });

  String get boardDisplayLabel => switch (examBoard) {
        'MEC_CEE' => 'MEC CEE',
        'IOM' => 'IOM',
        'BPKIHS' => 'BPKIHS',
        'MOE' => 'MOE',
        'KU' => 'KU',
        'AI_PREDICTED' => 'AI-Predicted',
        _ => examBoard,
      };

  String? get paperBadgeLabel {
    if (sourceType == QuestionSourceType.predicted) return null;
    if (examYearBs != null) return '$boardDisplayLabel $examYearBs BS';
    if (examBoard != 'MEC_CEE' && examBoard != 'AI_PREDICTED') {
      return boardDisplayLabel;
    }
    return null;
  }

  String get styleDisplayLabel => switch (questionStyle) {
        'numerical' => 'Numerical',
        'conceptual' => 'Conceptual',
        'direct_fact' => 'Direct Fact',
        'reaction_mechanism' => 'Reaction / Mechanism',
        'exception_trap' => 'Exception Trap',
        'reasoning' => 'Reasoning',
        _ => 'Conceptual',
      };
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

enum MockSourceFilter { all, memoryBased, preMec, predicted }

class CustomMockConfig {
  final String title;
  final Set<String> subjects; // empty = all 5 subjects
  final Set<String> chapters; // empty = all chapters in selected subjects
  final Set<String> concepts; // empty = all topics/concepts in selected chapters
  final Set<String> examBoards; // empty = all boards (MEC_CEE, IOM, BPKIHS, MOE, KU)
  final Set<int> examYears; // empty = all BS exam years
  final int questionCount;
  final MockSourceFilter sourceFilter;
  final bool mecWeighted;
  final int durationMinutes;
  final double negativeMark;
  final bool shuffle;
  final bool studyMode;
  final String? paperKey;
  final List<Question>? explicitQuestions; // optional pre-selected questions (e.g. drills/reviews)

  const CustomMockConfig({
    required this.title,
    this.subjects = const {},
    this.chapters = const {},
    this.concepts = const {},
    this.examBoards = const {},
    this.examYears = const {},
    this.questionCount = 20,
    this.sourceFilter = MockSourceFilter.all,
    this.mecWeighted = true,
    this.durationMinutes = 20,
    this.negativeMark = 0.25,
    this.shuffle = true,
    this.studyMode = false,
    this.paperKey,
    this.explicitQuestions,
  });
}

class ExamDraft {
  final String key;
  final String examTitle;
  final int? examSetId;
  final String? paperKey;
  final bool studyMode;
  final double negativeMark;
  final int secondsLeft;
  final int elapsedSeconds;
  final int currentIndex;
  final List<int> questionIds;
  final Map<int, int> selectedAnswers;
  final Set<int> markedForReview;
  final Map<int, Set<int>> eliminatedOptions;
  final Map<int, int> timeSpentByQuestionId;
  final DateTime updatedAt;

  const ExamDraft({
    required this.key,
    required this.examTitle,
    this.examSetId,
    this.paperKey,
    required this.studyMode,
    required this.negativeMark,
    required this.secondsLeft,
    required this.elapsedSeconds,
    required this.currentIndex,
    required this.questionIds,
    required this.selectedAnswers,
    required this.markedForReview,
    required this.eliminatedOptions,
    required this.timeSpentByQuestionId,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'key': key,
        'examTitle': examTitle,
        'examSetId': examSetId,
        'paperKey': paperKey,
        'studyMode': studyMode,
        'negativeMark': negativeMark,
        'secondsLeft': secondsLeft,
        'elapsedSeconds': elapsedSeconds,
        'currentIndex': currentIndex,
        'questionIds': questionIds,
        'selectedAnswers': selectedAnswers.map((k, v) => MapEntry(k.toString(), v)),
        'markedForReview': markedForReview.toList(),
        'eliminatedOptions':
            eliminatedOptions.map((k, v) => MapEntry(k.toString(), v.toList())),
        'timeSpentByQuestionId':
            timeSpentByQuestionId.map((k, v) => MapEntry(k.toString(), v)),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ExamDraft.fromJson(Map<String, dynamic> json) {
    final rawSelected = (json['selectedAnswers'] as Map<String, dynamic>?) ?? {};
    final selectedMap = <int, int>{};
    for (final e in rawSelected.entries) {
      final qId = int.tryParse(e.key);
      if (qId != null && e.value is num) {
        selectedMap[qId] = (e.value as num).toInt();
      }
    }

    final rawElim = (json['eliminatedOptions'] as Map<String, dynamic>?) ?? {};
    final elimMap = <int, Set<int>>{};
    for (final e in rawElim.entries) {
      final qId = int.tryParse(e.key);
      if (qId != null && e.value is List) {
        elimMap[qId] = (e.value as List).whereType<num>().map((n) => n.toInt()).toSet();
      }
    }

    final rawTime = (json['timeSpentByQuestionId'] as Map<String, dynamic>?) ?? {};
    final timeMap = <int, int>{};
    for (final e in rawTime.entries) {
      final qId = int.tryParse(e.key);
      if (qId != null && e.value is num) {
        timeMap[qId] = (e.value as num).toInt();
      }
    }

    return ExamDraft(
      key: (json['key'] as String?) ?? 'custom',
      examTitle: (json['examTitle'] as String?) ?? 'Saved CEE Session',
      examSetId: (json['examSetId'] as num?)?.toInt(),
      paperKey: json['paperKey'] as String?,
      studyMode: (json['studyMode'] as bool?) ?? false,
      negativeMark: (json['negativeMark'] as num?)?.toDouble() ?? 0.25,
      secondsLeft: (json['secondsLeft'] as num?)?.toInt() ?? 900,
      elapsedSeconds: (json['elapsedSeconds'] as num?)?.toInt() ?? 0,
      currentIndex: (json['currentIndex'] as num?)?.toInt() ?? 0,
      questionIds: ((json['questionIds'] as List?) ?? const [])
          .whereType<num>()
          .map((n) => n.toInt())
          .toList(),
      selectedAnswers: selectedMap,
      markedForReview: ((json['markedForReview'] as List?) ?? const [])
          .whereType<num>()
          .map((n) => n.toInt())
          .toSet(),
      eliminatedOptions: elimMap,
      timeSpentByQuestionId: timeMap,
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}

class PaperAttemptSummary {
  final String paperKey;
  final int attemptCount;
  final double bestScore;
  final double bestAccuracyPercent;
  final int lastTotalQuestions;
  final DateTime lastAttemptedAt;

  const PaperAttemptSummary({
    required this.paperKey,
    required this.attemptCount,
    required this.bestScore,
    required this.bestAccuracyPercent,
    required this.lastTotalQuestions,
    required this.lastAttemptedAt,
  });
}

class SubjectScore {
  final int correct;
  final int total;

  const SubjectScore({required this.correct, required this.total});

  Map<String, dynamic> toJson() => {'correct': correct, 'total': total};

  factory SubjectScore.fromJson(Map<String, dynamic> json) => SubjectScore(
        correct: (json['correct'] as num).toInt(),
        total: (json['total'] as num).toInt(),
      );
}

class AttemptRecord {
  final String id;
  final String examTitle;
  final int? examSetId;
  final String? paperKey;
  final DateTime completedAt;
  final int totalQuestions;
  final int correct;
  final int wrong;
  final int skipped;
  final double score;
  final double negativeMark;
  final int durationSeconds;
  final Map<String, SubjectScore> subjectScores;
  final Map<int, int> selectedAnswers;
  final Map<int, int> timeSpentByQuestionId;

  const AttemptRecord({
    required this.id,
    required this.examTitle,
    this.examSetId,
    this.paperKey,
    required this.completedAt,
    required this.totalQuestions,
    required this.correct,
    required this.wrong,
    required this.skipped,
    required this.score,
    required this.negativeMark,
    this.durationSeconds = 0,
    required this.subjectScores,
    this.selectedAnswers = const {},
    this.timeSpentByQuestionId = const {},
  });

  double get accuracyPercent =>
      totalQuestions == 0 ? 0.0 : (correct / totalQuestions) * 100.0;

  double get negativeMarksDeducted => wrong * negativeMark;

  Map<String, dynamic> toJson() => {
        'id': id,
        'examTitle': examTitle,
        'examSetId': examSetId,
        'paperKey': paperKey,
        'completedAt': completedAt.toIso8601String(),
        'totalQuestions': totalQuestions,
        'correct': correct,
        'wrong': wrong,
        'skipped': skipped,
        'score': score,
        'negativeMark': negativeMark,
        'durationSeconds': durationSeconds,
        'subjectScores': subjectScores.map((k, v) => MapEntry(k, v.toJson())),
        if (selectedAnswers.isNotEmpty)
          'selectedAnswers': selectedAnswers.map((k, v) => MapEntry(k.toString(), v)),
        if (timeSpentByQuestionId.isNotEmpty)
          'timeSpentByQuestionId':
              timeSpentByQuestionId.map((k, v) => MapEntry(k.toString(), v)),
      };

  factory AttemptRecord.fromJson(Map<String, dynamic> json) {
    final rawSubs = (json['subjectScores'] as Map<String, dynamic>?) ?? {};
    final rawSel = (json['selectedAnswers'] as Map<String, dynamic>?) ?? {};
    final selMap = <int, int>{};
    for (final e in rawSel.entries) {
      final qId = int.tryParse(e.key);
      if (qId != null && e.value is num) selMap[qId] = (e.value as num).toInt();
    }
    final rawTime = (json['timeSpentByQuestionId'] as Map<String, dynamic>?) ?? {};
    final timeMap = <int, int>{};
    for (final e in rawTime.entries) {
      final qId = int.tryParse(e.key);
      if (qId != null && e.value is num) timeMap[qId] = (e.value as num).toInt();
    }

    return AttemptRecord(
      id: json['id'] as String,
      examTitle: json['examTitle'] as String,
      examSetId: (json['examSetId'] as num?)?.toInt(),
      paperKey: json['paperKey'] as String?,
      completedAt: DateTime.parse(json['completedAt'] as String),
      totalQuestions: (json['totalQuestions'] as num).toInt(),
      correct: (json['correct'] as num).toInt(),
      wrong: (json['wrong'] as num).toInt(),
      skipped: (json['skipped'] as num).toInt(),
      score: (json['score'] as num).toDouble(),
      negativeMark: (json['negativeMark'] as num?)?.toDouble() ?? 0.25,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      subjectScores: rawSubs.map(
        (k, v) => MapEntry(k, SubjectScore.fromJson(v as Map<String, dynamic>)),
      ),
      selectedAnswers: selMap,
      timeSpentByQuestionId: timeMap,
    );
  }
}

class StudentProfile {
  final String displayName;
  final String targetProgram;
  final int targetScore; // out of 200
  final int dailyGoalQuestions;

  const StudentProfile({
    this.displayName = '',
    this.targetProgram = 'MBBS (Scholarship)',
    this.targetScore = 165,
    this.dailyGoalQuestions = 40,
  });

  static const defaults = StudentProfile();

  StudentProfile copyWith({
    String? displayName,
    String? targetProgram,
    int? targetScore,
    int? dailyGoalQuestions,
  }) {
    return StudentProfile(
      displayName: displayName ?? this.displayName,
      targetProgram: targetProgram ?? this.targetProgram,
      targetScore: targetScore ?? this.targetScore,
      dailyGoalQuestions: dailyGoalQuestions ?? this.dailyGoalQuestions,
    );
  }

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'targetProgram': targetProgram,
        'targetScore': targetScore,
        'dailyGoalQuestions': dailyGoalQuestions,
      };

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    return StudentProfile(
      displayName: (json['displayName'] as String?) ?? '',
      targetProgram: (json['targetProgram'] as String?) ?? 'MBBS (Scholarship)',
      targetScore: ((json['targetScore'] as num?)?.toInt() ?? 165).clamp(80, 200),
      dailyGoalQuestions:
          ((json['dailyGoalQuestions'] as num?)?.toInt() ?? 40).clamp(10, 200),
    );
  }
}
