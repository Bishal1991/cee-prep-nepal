import 'package:cee_prep/core/local_store.dart';
import 'package:cee_prep/core/models.dart';
import 'package:cee_prep/core/repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Progress persists and restores cleanly across repository restarts', () async {
    final store = InMemoryProgressStore();
    const q = Question(
      id: 7,
      conceptId: 3,
      subjectName: 'Physics',
      chapterName: 'Mechanics',
      conceptName: 'Work & Energy',
      stem: 'Spring PE?',
      options: ['A', 'B', 'C', 'D'],
      correctIndex: 0,
      explanation: '1/2 kx^2',
      sourceType: QuestionSourceType.memoryBased,
      difficulty: 1,
    );

    final repo1 = CeeRepository(initialPublishedCache: [q], store: store);
    repo1.toggleBookmark(7);
    repo1.recordAttempt(
      examTitle: 'Morning Sprint',
      questions: [q],
      selectedByQuestionId: {7: 1}, // wrong -> goes to Mistake Bank
      negativeMark: 0.25,
    );

    // Allow microtask save to complete
    await Future<void>.delayed(Duration.zero);

    // Simulate fresh browser reload with a brand new CeeRepository
    final repo2 = CeeRepository(initialPublishedCache: [q], store: store);
    await repo2.loadSavedProgress();

    expect(repo2.isBookmarked(7), isTrue);
    expect(repo2.mistakeQuestionIds, {7});
    expect(repo2.attemptHistory.length, 1);
    expect(repo2.attemptHistory.first.examTitle, 'Morning Sprint');
    expect(repo2.attemptHistory.first.score, -0.25);

    // Verify SavedProgress JSON serialization round-trip
    final saved = await store.load();
    final roundTrip = SavedProgress.fromJson(saved.toJson());
    expect(roundTrip.bookmarkedQuestionIds, {7});
    expect(roundTrip.mistakeQuestionIds, {7});
    expect(roundTrip.conceptHistory[3], [false]);
    expect(roundTrip.attemptHistory.length, 1);
  });
}
