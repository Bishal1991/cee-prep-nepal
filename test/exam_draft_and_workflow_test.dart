import 'package:cee_prep/core/demo_data.dart';
import 'package:cee_prep/core/local_store.dart';
import 'package:cee_prep/core/models.dart';
import 'package:cee_prep/core/repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sampleQuestions = [
    const Question(
      id: 1,
      conceptId: 1,
      subjectName: 'Physics',
      chapterName: 'Mechanics',
      conceptName: 'Escape Velocity & Orbital Speed',
      stem: 'Escape velocity ratio?',
      options: ['1', '√2', '2', '1/√2'],
      correctIndex: 1,
      explanation: 'v_e = √2 v_o',
      sourceType: QuestionSourceType.memoryBased,
      examBoard: 'MEC_CEE',
      examYearBs: 2081,
      difficulty: 1,
    ),
    const Question(
      id: 2,
      conceptId: 2,
      subjectName: 'Physics',
      chapterName: 'Optics',
      conceptName: 'Lens Maker Formula & Power',
      stem: 'Lens in equal refractive index?',
      options: ['20 cm', '40 cm', '0', '∞'],
      correctIndex: 3,
      explanation: 'f = ∞',
      sourceType: QuestionSourceType.preMec,
      examBoard: 'IOM',
      examYearBs: 2075,
      difficulty: 2,
    ),
    const Question(
      id: 3,
      conceptId: 4,
      subjectName: 'Chemistry',
      chapterName: 'Organic',
      conceptName: 'SN1 vs SN2 & Carbocation Stability',
      stem: 'Fastest SN1?',
      options: ['MeBr', 'EtBr', 'iPrBr', 'tBuBr'],
      correctIndex: 3,
      explanation: '3° carbocation',
      sourceType: QuestionSourceType.preMec,
      examBoard: 'BPKIHS',
      examYearBs: 2075,
      difficulty: 1,
    ),
  ];

  test('ExamDraft persists and restores answers, eliminations, and per-question timing', () async {
    final store = InMemoryProgressStore();
    final repo1 = CeeRepository(initialPublishedCache: sampleQuestions, store: store);

    final draft = ExamDraft(
      key: 'paper_MEC_CEE_2081',
      examTitle: 'MEC CEE 2081 BS (3 Qs)',
      paperKey: 'MEC_CEE_2081',
      studyMode: false,
      negativeMark: 0.25,
      secondsLeft: 642,
      elapsedSeconds: 258,
      currentIndex: 1,
      questionIds: [1, 2, 3],
      selectedAnswers: {1: 1},
      markedForReview: {2},
      eliminatedOptions: {
        2: {0, 1},
      },
      timeSpentByQuestionId: {1: 48, 2: 95},
      updatedAt: DateTime(2026, 12, 22, 10, 30),
    );

    await repo1.saveExamDraft(draft);

    final repo2 = CeeRepository(initialPublishedCache: sampleQuestions, store: store);
    await repo2.loadSavedProgress();

    final loaded = repo2.activeDraft;
    expect(loaded, isNotNull);
    expect(loaded!.examTitle, 'MEC CEE 2081 BS (3 Qs)');
    expect(loaded.secondsLeft, 642);
    expect(loaded.elapsedSeconds, 258);
    expect(loaded.currentIndex, 1);
    expect(loaded.selectedAnswers, {1: 1});
    expect(loaded.markedForReview, {2});
    expect(loaded.eliminatedOptions[2], {0, 1});
    expect(loaded.timeSpentByQuestionId, {1: 48, 2: 95});

    await repo2.clearExamDraft();
    expect(repo2.activeDraft, isNull);
  });

  test('AttemptRecord.fromJson stays backwards-compatible with legacy v1 payloads', () {
    final legacyJson = {
      'id': '12345',
      'examTitle': 'Legacy Drill',
      'examSetId': 1,
      'completedAt': '2026-01-10T08:00:00.000',
      'totalQuestions': 10,
      'correct': 7,
      'wrong': 2,
      'skipped': 1,
      'score': 6.5,
      'negativeMark': 0.25,
      'subjectScores': {
        'Physics': {'correct': 4, 'total': 5},
      },
    };

    final parsed = AttemptRecord.fromJson(legacyJson);
    expect(parsed.durationSeconds, 0);
    expect(parsed.paperKey, isNull);
    expect(parsed.selectedAnswers, isEmpty);
    expect(parsed.timeSpentByQuestionId, isEmpty);
    expect(parsed.negativeMarksDeducted, 0.5);
  });

  test('Bookmark notes, manual mistake clearing, and per-paper stats work accurately', () async {
    final store = InMemoryProgressStore();
    final repo = CeeRepository(initialPublishedCache: sampleQuestions, store: store);

    repo.setBookmarkNote(2, 'Equal refractive index means focal length becomes infinity');
    expect(repo.isBookmarked(2), isTrue);
    expect(repo.getBookmarkNote(2), contains('infinity'));

    // Record attempts on two separate boards in the same 2075 BS year
    repo.recordAttempt(
      examTitle: 'IOM 2075 BS',
      paperKey: CeeRepository.makePaperKey('IOM', 2075),
      questions: [sampleQuestions[1]],
      selectedByQuestionId: {2: 0}, // wrong
      negativeMark: 0.25,
      durationSeconds: 50,
      timeSpentByQuestionId: {2: 50},
    );
    repo.recordAttempt(
      examTitle: 'BPKIHS 2075 BS',
      paperKey: CeeRepository.makePaperKey('BPKIHS', 2075),
      questions: [sampleQuestions[2]],
      selectedByQuestionId: {3: 3}, // right
      negativeMark: 0.25,
      durationSeconds: 30,
      timeSpentByQuestionId: {3: 30},
    );

    expect(repo.getPaperStats('IOM', 2075)?.bestAccuracyPercent, 0.0);
    expect(repo.getPaperStats('BPKIHS', 2075)?.bestAccuracyPercent, 100.0);
    expect(repo.mistakeQuestionIds, {2});

    repo.clearMistake(2);
    expect(repo.mistakeQuestionIds, isEmpty);
    repo.restoreMistake(2);
    expect(repo.mistakeQuestionIds, {2});
  });

  test('buildSmartDailyDrill prioritizes active mistakes and high-ROI concepts', () async {
    final repo = CeeRepository(
      initialPublishedCache: sampleQuestions,
      initialConceptInsights: DemoData.concepts,
      store: InMemoryProgressStore(),
    );

    // Miss question #1 so it enters Mistake Bank
    repo.recordAttempt(
      examTitle: 'Diag',
      questions: [sampleQuestions[0]],
      selectedByQuestionId: {1: 0},
      negativeMark: 0.25,
    );

    final drill = await repo.buildSmartDailyDrill(count: 2, studyMode: true);
    expect(drill, isNotNull);
    expect(drill!.explicitQuestions, isNotNull);
    expect(drill.explicitQuestions!.length, 2);
    expect(drill.explicitQuestions!.map((q) => q.id), contains(1));
  });

  test('mergeRemoteAnswers and mergeRemoteAttempts are idempotent across repeated syncs', () async {
    final repo = CeeRepository(
      initialPublishedCache: sampleQuestions,
      initialConceptInsights: DemoData.concepts,
      store: InMemoryProgressStore(),
    );

    final remoteAnswers = [
      {
        'id': 501,
        'question_id': 1,
        'is_correct': true,
        'questions': {'concept_id': 1},
      },
      {
        'id': 502,
        'question_id': 2,
        'is_correct': false,
        'questions': {'concept_id': 2},
      },
    ];
    final remoteAttempts = [
      {
        'id': 88,
        'exam_set_id': 1,
        'submitted_at': '2026-12-20T09:00:00Z',
        'score': 0.75,
        'correct_count': 1,
        'wrong_count': 1,
        'skipped_count': 0,
        'exam_sets': {'title': 'Diagnostic', 'negative_mark': 0.25},
      },
    ];

    expect(repo.mergeRemoteAnswers(remoteAnswers), 2);
    expect(repo.mergeRemoteAttempts(remoteAttempts), 1);

    // Running sync a second time must NOT duplicate concept counts or attempt records
    expect(repo.mergeRemoteAnswers(remoteAnswers), 0);
    expect(repo.mergeRemoteAttempts(remoteAttempts), 0);
    expect(repo.attemptHistory.length, 1);

    final roi = await repo.fetchPersonalRoiRadar();
    final c1 = roi.firstWhere((r) => r.concept.id == 1);
    final c2 = roi.firstWhere((r) => r.concept.id == 2);
    expect(c1.attemptedCount, 1);
    expect(c1.accuracy, 1.0);
    expect(c2.attemptedCount, 1);
    expect(c2.accuracy, 0.0);
  });

  test('JSON backup export and import restores profile, bookmarks, notes, and attempts', () async {
    final store1 = InMemoryProgressStore();
    final repo1 = CeeRepository(initialPublishedCache: sampleQuestions, store: store1);
    await repo1.updateProfile(
      const StudentProfile(
        displayName: 'Nabin',
        targetProgram: 'MBBS (Scholarship)',
        targetScore: 175,
        dailyGoalQuestions: 60,
      ),
    );
    repo1.setBookmarkNote(3, 'Tertiary carbocation is most stable');
    repo1.recordAttempt(
      examTitle: 'Morning Mock',
      questions: sampleQuestions,
      selectedByQuestionId: {1: 1, 2: 3, 3: 3},
      negativeMark: 0.25,
      durationSeconds: 120,
    );

    final backupJson = repo1.exportBackupJson();

    final store2 = InMemoryProgressStore();
    final repo2 = CeeRepository(initialPublishedCache: sampleQuestions, store: store2);
    await repo2.importBackupJson(backupJson);

    expect(repo2.profile.displayName, 'Nabin');
    expect(repo2.profile.targetScore, 175);
    expect(repo2.getBookmarkNote(3), 'Tertiary carbocation is most stable');
    expect(repo2.attemptHistory.length, 1);
    expect(repo2.attemptHistory.first.durationSeconds, 120);

    expect(
      () => repo2.importBackupJson('{"not_valid": true}'),
      throwsA(isA<FormatException>()),
    );
  });
}
