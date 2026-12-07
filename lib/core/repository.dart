import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'demo_data.dart';
import 'models.dart';

class CeeRepository {
  // Local in-memory accuracy tracker for Demo Mode / Guest Mode
  final Map<int, List<bool>> _localConceptHistory = {};
  final List<Map<String, dynamic>> _localFlags = [];

  Future<List<ExamSet>> fetchExamSets() async {
    if (!AppConfig.isSupabaseConfigured) return DemoData.examSets;
    final rows = await Supabase.instance.client
        .from('exam_sets')
        .select('id, title, description, set_type, duration_minutes, negative_mark, exam_set_questions(count)')
        .eq('is_published', true)
        .order('id');
    return (rows as List).map((r) {
      final countList = r['exam_set_questions'] as List?;
      final qCount = (countList != null && countList.isNotEmpty)
          ? (countList.first['count'] as int? ?? 0)
          : 0;
      return ExamSet(
        id: r['id'] as int,
        title: r['title'] as String,
        description: (r['description'] as String?) ?? '',
        setType: r['set_type'] as String,
        durationMinutes: r['duration_minutes'] as int,
        negativeMark: (r['negative_mark'] as num).toDouble(),
        questionCount: qCount,
      );
    }).toList();
  }

  Future<List<Question>> fetchQuestionsForSet(int examSetId) async {
    if (!AppConfig.isSupabaseConfigured) {
      if (examSetId == 2) {
        return DemoData.questions
            .where((q) => q.sourceType == QuestionSourceType.memoryBased)
            .toList();
      }
      if (examSetId == 3) {
        return DemoData.questions
            .where((q) => q.sourceType == QuestionSourceType.predicted)
            .toList();
      }
      return DemoData.questions;
    }

    final rows = await Supabase.instance.client
        .from('exam_set_questions')
        .select(
          'position, questions(id, concept_id, stem, image_url, options, correct_index, explanation, source_type, exam_year_bs, difficulty, concepts(name, chapters(name, subjects(name))))',
        )
        .eq('exam_set_id', examSetId)
        .order('position');

    return (rows as List).map((row) {
      final q = row['questions'] as Map<String, dynamic>;
      final concept = q['concepts'] as Map<String, dynamic>;
      final chapter = concept['chapters'] as Map<String, dynamic>;
      final subject = chapter['subjects'] as Map<String, dynamic>;
      return Question(
        id: q['id'] as int,
        conceptId: q['concept_id'] as int,
        subjectName: subject['name'] as String,
        chapterName: chapter['name'] as String,
        conceptName: concept['name'] as String,
        stem: q['stem'] as String,
        imageUrl: q['image_url'] as String?,
        options: (q['options'] as List).cast<String>(),
        correctIndex: q['correct_index'] as int,
        explanation: q['explanation'] as String,
        sourceType: QuestionSourceTypeX.fromDb(q['source_type'] as String),
        examYearBs: q['exam_year_bs'] as int?,
        difficulty: q['difficulty'] as int,
      );
    }).toList();
  }

  Future<List<ConceptInsight>> fetchConceptInsights() async {
    if (!AppConfig.isSupabaseConfigured) return DemoData.concepts;

    final rows = await Supabase.instance.client
        .from('concepts')
        .select('id, name, prediction_score, avg_per_year, last_seen_year_bs, is_overdue, chapters(name, subjects(name))')
        .order('prediction_score', ascending: false);

    return (rows as List).map((r) {
      final ch = r['chapters'] as Map<String, dynamic>;
      final sub = ch['subjects'] as Map<String, dynamic>;
      return ConceptInsight(
        id: r['id'] as int,
        conceptName: r['name'] as String,
        chapterName: ch['name'] as String,
        subjectName: sub['name'] as String,
        predictionScore: (r['prediction_score'] as num).toDouble(),
        avgPerYear: (r['avg_per_year'] as num).toDouble(),
        lastSeenYearBs: r['last_seen_year_bs'] as int?,
        isOverdue: r['is_overdue'] as bool,
      );
    }).toList();
  }

  Future<List<SubjectStat>> fetchSubjectStats() async {
    return DemoData.subjects;
  }

  void recordLocalAnswers(List<Question> questions, Map<int, int> selectedByQuestionId) {
    for (final q in questions) {
      final sel = selectedByQuestionId[q.id];
      if (sel == null) continue;
      _localConceptHistory.putIfAbsent(q.conceptId, () => []).add(sel == q.correctIndex);
    }
  }

  Future<List<RoiItem>> fetchPersonalRoiRadar() async {
    final concepts = await fetchConceptInsights();
    final items = concepts.map((c) {
      final history = _localConceptHistory[c.id] ?? const <bool>[];
      final attempted = history.length;
      final accuracy = attempted == 0
          ? 0.0
          : history.where((ok) => ok).length / attempted;
      final roi = c.predictionScore * (1.0 - accuracy);
      return RoiItem(
        concept: c,
        attemptedCount: attempted,
        accuracy: accuracy,
        roiScore: roi,
      );
    }).toList()
      ..sort((a, b) => b.roiScore.compareTo(a.roiScore));
    return items;
  }

  Future<void> submitQuestionFlag({
    required int questionId,
    required String reason,
    required String note,
  }) async {
    if (!AppConfig.isSupabaseConfigured ||
        Supabase.instance.client.auth.currentUser == null) {
      _localFlags.add({
        'question_id': questionId,
        'reason': reason,
        'note': note,
        'created_at': DateTime.now().toIso8601String(),
      });
      return;
    }

    await Supabase.instance.client.from('question_flags').insert({
      'question_id': questionId,
      'user_id': Supabase.instance.client.auth.currentUser!.id,
      'reason': reason,
      'note': note,
    });
  }
}

final ceeRepositoryProvider = Provider<CeeRepository>((ref) => CeeRepository());
final roiRefreshTickProvider = StateProvider<int>((ref) => 0);

final examSetsProvider = FutureProvider<List<ExamSet>>(
  (ref) => ref.watch(ceeRepositoryProvider).fetchExamSets(),
);

final conceptInsightsProvider = FutureProvider<List<ConceptInsight>>(
  (ref) => ref.watch(ceeRepositoryProvider).fetchConceptInsights(),
);

final roiRadarProvider = FutureProvider<List<RoiItem>>((ref) {
  ref.watch(roiRefreshTickProvider);
  return ref.watch(ceeRepositoryProvider).fetchPersonalRoiRadar();
});
