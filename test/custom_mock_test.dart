import 'package:cee_prep/core/models.dart';
import 'package:cee_prep/core/repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CustomMockConfig & CeeRepository.buildCustomMockQuestions', () {
    List<Question> makePool() {
      final subjects = {
        'Physics': 25,
        'Chemistry': 25,
        'Botany': 20,
        'Zoology': 20,
        'MAT': 10,
      };
      final list = <Question>[];
      var id = 1;
      for (final entry in subjects.entries) {
        for (var i = 0; i < entry.value; i++) {
          list.add(Question(
            id: id++,
            conceptId: 1,
            subjectName: entry.key,
            chapterName: 'Ch',
            conceptName: 'Concept',
            stem: 'Question $id',
            options: const ['A', 'B', 'C', 'D'],
            correctIndex: 0,
            explanation: 'Exp',
            sourceType: i % 4 == 0
                ? QuestionSourceType.predicted
                : QuestionSourceType.memoryBased,
            difficulty: 1,
          ));
        }
      }
      return list;
    }

    test('MEC weighted mock preserves 25/25/20/20/10 subject ratios', () async {
      final repo = CeeRepository(initialPublishedCache: makePool());
      final result = await repo.buildCustomMockQuestions(
        const CustomMockConfig(
          title: 'Test Weighted',
          questionCount: 40,
          mecWeighted: true,
        ),
      );

      expect(result.length, 40);
      final counts = <String, int>{};
      for (final q in result) {
        counts[q.subjectName] = (counts[q.subjectName] ?? 0) + 1;
      }
      expect(counts['Physics'], 10);
      expect(counts['Chemistry'], 10);
      expect(counts['Botany'], 8);
      expect(counts['Zoology'], 8);
      expect(counts['MAT'], 4);
    });

    test('Subject and source filters return only matching questions', () async {
      final repo = CeeRepository(initialPublishedCache: makePool());
      final result = await repo.buildCustomMockQuestions(
        const CustomMockConfig(
          title: 'Physics Predicted',
          subjects: {'Physics'},
          sourceFilter: MockSourceFilter.predicted,
          questionCount: 50,
          mecWeighted: false,
        ),
      );

      expect(result, isNotEmpty);
      expect(result.every((q) => q.subjectName == 'Physics'), isTrue);
      expect(
        result.every((q) => q.sourceType == QuestionSourceType.predicted),
        isTrue,
      );
    });

    test('Chapter and topic/concept filters isolate exact focused questions', () async {
      const qA = Question(
        id: 1,
        conceptId: 1,
        subjectName: 'Physics',
        chapterName: 'Optics',
        conceptName: 'Young Double Slit',
        stem: 'YDSE?',
        options: ['A', 'B', 'C', 'D'],
        correctIndex: 0,
        explanation: 'Exp',
        sourceType: QuestionSourceType.memoryBased,
        difficulty: 1,
      );
      const qB = Question(
        id: 2,
        conceptId: 2,
        subjectName: 'Physics',
        chapterName: 'Mechanics',
        conceptName: 'Projectile Motion',
        stem: 'Projectile?',
        options: ['A', 'B', 'C', 'D'],
        correctIndex: 1,
        explanation: 'Exp',
        sourceType: QuestionSourceType.memoryBased,
        difficulty: 1,
      );

      final repo = CeeRepository(initialPublishedCache: [qA, qB]);
      final byChapter = await repo.buildCustomMockQuestions(
        const CustomMockConfig(
          title: 'Optics Only',
          subjects: {'Physics'},
          chapters: {'Optics'},
          questionCount: 10,
        ),
      );
      expect(byChapter.map((q) => q.id).toList(), [1]);

      final byConcept = await repo.buildCustomMockQuestions(
        const CustomMockConfig(
          title: 'Projectile Only',
          subjects: {'Physics'},
          concepts: {'Projectile Motion'},
          questionCount: 10,
        ),
      );
      expect(byConcept.map((q) => q.id).toList(), [2]);
    });

    test('Exam board, BS year filters, and past-paper display badges work accurately', () async {
      const qMec = Question(
        id: 10,
        conceptId: 1,
        subjectName: 'Physics',
        chapterName: 'Mechanics',
        conceptName: 'Units',
        stem: '6 N and 16 N resultant?',
        options: ['4 N', '8 N', '12 N', '24 N'],
        correctIndex: 2,
        explanation: 'MEC CEE 2081 BS',
        sourceType: QuestionSourceType.memoryBased,
        examBoard: 'MEC_CEE',
        examYearBs: 2081,
        questionStyle: 'numerical',
        difficulty: 1,
      );
      const qIom = Question(
        id: 11,
        conceptId: 2,
        subjectName: 'Chemistry',
        chapterName: 'Inorganic',
        conceptName: 's-Block & p-Block',
        stem: 'Aqua regia ratio?',
        options: ['1:3', '3:1', '1:1', '2:1'],
        correctIndex: 1,
        explanation: 'IOM 2076 BS',
        sourceType: QuestionSourceType.preMec,
        examBoard: 'IOM',
        examYearBs: 2076,
        questionStyle: 'exception_trap',
        difficulty: 1,
      );
      const qBpkihs = Question(
        id: 12,
        conceptId: 3,
        subjectName: 'Botany',
        chapterName: 'Taxonomy',
        conceptName: 'Families',
        stem: 'Pea stamen bundle?',
        options: ['(9)+1', '10 free', '(5)+(5)', '6'],
        correctIndex: 0,
        explanation: 'BPKIHS 2074 BS',
        sourceType: QuestionSourceType.preMec,
        examBoard: 'BPKIHS',
        examYearBs: 2074,
        questionStyle: 'direct_fact',
        difficulty: 1,
      );

      expect(qMec.paperBadgeLabel, 'MEC CEE 2081 BS');
      expect(qMec.styleDisplayLabel, 'Numerical');
      expect(qIom.paperBadgeLabel, 'IOM 2076 BS');
      expect(qIom.styleDisplayLabel, 'Exception Trap');
      expect(qBpkihs.paperBadgeLabel, 'BPKIHS 2074 BS');
      expect(qBpkihs.styleDisplayLabel, 'Direct Fact');

      final repo = CeeRepository(initialPublishedCache: [qMec, qIom, qBpkihs]);
      final iomOnly = await repo.buildCustomMockQuestions(
        const CustomMockConfig(
          title: 'IOM Vault',
          examBoards: {'IOM'},
          questionCount: 10,
          mecWeighted: false,
        ),
      );
      expect(iomOnly.map((q) => q.id).toList(), [11]);

      final year2074 = await repo.buildCustomMockQuestions(
        const CustomMockConfig(
          title: '2074 BS Vault',
          examYears: {2074},
          questionCount: 10,
          mecWeighted: false,
        ),
      );
      expect(year2074.map((q) => q.id).toList(), [12]);
    });
  });
}
