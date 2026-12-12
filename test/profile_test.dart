import 'package:cee_prep/core/local_store.dart';
import 'package:cee_prep/core/models.dart';
import 'package:cee_prep/core/repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('StudentProfile persists across repository restarts and survives progress reset', () async {
    final store = InMemoryProgressStore();
    const q = Question(
      id: 99,
      conceptId: 12,
      subjectName: 'Chemistry',
      chapterName: 'Organic',
      conceptName: 'Aldol Reaction',
      stem: 'Sample stem',
      options: ['A', 'B', 'C', 'D'],
      correctIndex: 0,
      explanation: 'Sample explanation',
      sourceType: QuestionSourceType.memoryBased,
      difficulty: 2,
    );

    final repo1 = CeeRepository(initialPublishedCache: [q], store: store);
    await repo1.updateProfile(
      const StudentProfile(
        displayName: 'Aarav',
        targetProgram: 'BDS',
        targetScore: 145,
        dailyGoalQuestions: 60,
      ),
    );
    repo1.toggleBookmark(99);
    repo1.recordAttempt(
      examTitle: 'Chem Drill',
      questions: [q],
      selectedByQuestionId: {99: 1},
      negativeMark: 0.25,
    );
    await Future<void>.delayed(Duration.zero);

    final repo2 = CeeRepository(initialPublishedCache: [q], store: store);
    await repo2.loadSavedProgress();

    expect(repo2.profile.displayName, 'Aarav');
    expect(repo2.profile.targetProgram, 'BDS');
    expect(repo2.profile.targetScore, 145);
    expect(repo2.profile.dailyGoalQuestions, 60);
    expect(repo2.attemptHistory.length, 1);

    await repo2.resetLocalProgress();
    expect(repo2.attemptHistory, isEmpty);
    expect(repo2.mistakeQuestionIds, isEmpty);
    expect(repo2.isBookmarked(99), isFalse);
    // Profile goals remain intact after progress reset
    expect(repo2.profile.displayName, 'Aarav');
    expect(repo2.profile.targetScore, 145);
  });

  test('StudentProfile JSON round-trip clamps out-of-range values', () {
    final parsed = StudentProfile.fromJson({
      'displayName': 'Sita',
      'targetProgram': 'MBBS (Scholarship)',
      'targetScore': 250,
      'dailyGoalQuestions': 5,
    });
    expect(parsed.displayName, 'Sita');
    expect(parsed.targetScore, 200);
    expect(parsed.dailyGoalQuestions, 10);

    final roundTrip = StudentProfile.fromJson(parsed.toJson());
    expect(roundTrip.displayName, 'Sita');
    expect(roundTrip.targetProgram, 'MBBS (Scholarship)');
    expect(roundTrip.targetScore, 200);
    expect(roundTrip.dailyGoalQuestions, 10);
  });
}
