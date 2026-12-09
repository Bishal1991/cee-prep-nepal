import 'package:cee_prep/core/models.dart';
import 'package:cee_prep/core/repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fetchQuestionsForConcept filters exact concept questions for Topic Drills', () async {
    const q1 = Question(
      id: 1,
      conceptId: 10,
      subjectName: 'Physics',
      chapterName: 'Optics',
      conceptName: 'YDSE',
      stem: 'Fringe width?',
      options: ['A', 'B', 'C', 'D'],
      correctIndex: 2,
      explanation: 'beta = lambda D / d',
      sourceType: QuestionSourceType.memoryBased,
      difficulty: 1,
    );
    const q2 = Question(
      id: 2,
      conceptId: 20,
      subjectName: 'Botany',
      chapterName: 'Genetics',
      conceptName: 'Lac Operon',
      stem: 'Inducer?',
      options: ['A', 'B', 'C', 'D'],
      correctIndex: 1,
      explanation: 'Allolactose',
      sourceType: QuestionSourceType.predicted,
      difficulty: 2,
    );

    final repo = CeeRepository(initialPublishedCache: [q1, q2]);
    final drillQs = await repo.fetchQuestionsForConcept(10);
    expect(drillQs.length, 1);
    expect(drillQs.first.id, 1);

    final built = await repo.buildCustomMockQuestions(
      CustomMockConfig(
        title: 'YDSE Drill',
        studyMode: true,
        explicitQuestions: drillQs,
      ),
    );
    expect(built.length, 1);
    expect(built.first.conceptName, 'YDSE');
  });
}
