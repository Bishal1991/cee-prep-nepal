import 'package:cee_prep/core/models.dart';
import 'package:cee_prep/core/repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sampleQuestions = [
    const Question(
      id: 101,
      conceptId: 1,
      subjectName: 'Physics',
      chapterName: 'Mechanics',
      conceptName: 'Projectile',
      stem: 'Q1',
      options: ['A', 'B', 'C', 'D'],
      correctIndex: 1,
      explanation: 'Exp 1',
      sourceType: QuestionSourceType.memoryBased,
      difficulty: 1,
    ),
    const Question(
      id: 102,
      conceptId: 2,
      subjectName: 'Chemistry',
      chapterName: 'Organic',
      conceptName: 'Aldehydes',
      stem: 'Q2',
      options: ['A', 'B', 'C', 'D'],
      correctIndex: 0,
      explanation: 'Exp 2',
      sourceType: QuestionSourceType.predicted,
      difficulty: 2,
    ),
  ];

  test('Mistake Bank tracks wrong answers and clears once mastered', () async {
    final repo = CeeRepository(initialPublishedCache: sampleQuestions);

    final attempt1 = repo.recordAttempt(
      examTitle: 'Test 1',
      questions: sampleQuestions,
      selectedByQuestionId: {101: 0, 102: 0}, // Q101 wrong, Q102 right
      negativeMark: 0.25,
    );

    expect(attempt1.correct, 1);
    expect(attempt1.wrong, 1);
    expect(attempt1.score, 0.75);
    expect(repo.mistakeQuestionIds, {101});

    final mistakes = await repo.fetchMistakeQuestions();
    expect(mistakes.map((q) => q.id).toList(), [101]);

    // Answer Q101 correctly in retry -> cleared from Mistake Bank
    repo.recordAttempt(
      examTitle: 'Mistake Retry',
      questions: [sampleQuestions.first],
      selectedByQuestionId: {101: 1},
      negativeMark: 0.0,
    );
    expect(repo.mistakeQuestionIds, isEmpty);
    expect(repo.attemptHistory.length, 2);
  });

  test('Bookmarks toggle and AttemptRecord serializes cleanly', () async {
    final repo = CeeRepository(initialPublishedCache: sampleQuestions);

    expect(repo.toggleBookmark(102), isTrue);
    expect(repo.isBookmarked(102), isTrue);
    final saved = await repo.fetchBookmarkedQuestions();
    expect(saved.map((q) => q.id).toList(), [102]);

    expect(repo.toggleBookmark(102), isFalse);
    expect(await repo.fetchBookmarkedQuestions(), isEmpty);

    final rec = repo.recordAttempt(
      examTitle: 'Serialization Test',
      examSetId: 5,
      questions: sampleQuestions,
      selectedByQuestionId: {101: 1},
      negativeMark: 0.25,
    );
    final roundTrip = AttemptRecord.fromJson(rec.toJson());
    expect(roundTrip.examTitle, rec.examTitle);
    expect(roundTrip.examSetId, 5);
    expect(roundTrip.score, 1.0);
    expect(roundTrip.skipped, 1);
    expect(roundTrip.subjectScores['Physics']?.correct, 1);
  });
}
