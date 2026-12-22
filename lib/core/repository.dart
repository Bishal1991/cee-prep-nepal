import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'demo_data.dart';
import 'local_store.dart';
import 'models.dart';

class CeeRepository {
  CeeRepository({
    List<Question>? initialPublishedCache,
    List<ConceptInsight>? initialConceptInsights,
    ProgressStore? store,
  })  : _allPublishedCache = initialPublishedCache,
        _conceptInsightsCache = initialConceptInsights,
        _store = store ?? SharedPrefsProgressStore();

  final ProgressStore _store;
  // Persisted locally via SharedPreferences + synced to Supabase when signed in
  final Map<int, List<bool>> _localConceptHistory = {};
  final Set<int> _mistakeQuestionIds = {};
  final Set<int> _bookmarkedQuestionIds = {};
  final Map<int, String> _bookmarkNotes = {};
  final Set<int> _syncedRemoteAnswerIds = {};
  final List<AttemptRecord> _attemptHistory = [];
  final List<Map<String, dynamic>> _localFlags = [];
  StudentProfile _profile = StudentProfile.defaults;
  ExamDraft? _activeDraft;
  List<Question>? _allPublishedCache;
  List<ConceptInsight>? _conceptInsightsCache;

  StudentProfile get profile => _profile;
  ExamDraft? get activeDraft => _activeDraft;
  Map<int, String> get bookmarkNotes => Map.unmodifiable(_bookmarkNotes);

  static String makePaperKey(String examBoard, int yearBs) => '${examBoard}_$yearBs';

  Future<void> loadSavedProgress() async {
    final saved = await _store.load();
    _profile = await _store.loadProfile();
    _activeDraft = await _store.loadExamDraft();
    _localConceptHistory
      ..clear()
      ..addAll(saved.conceptHistory);
    _mistakeQuestionIds
      ..clear()
      ..addAll(saved.mistakeQuestionIds);
    _bookmarkedQuestionIds
      ..clear()
      ..addAll(saved.bookmarkedQuestionIds);
    _bookmarkNotes
      ..clear()
      ..addAll(saved.bookmarkNotes);
    _syncedRemoteAnswerIds
      ..clear()
      ..addAll(saved.syncedRemoteAnswerIds);
    _attemptHistory
      ..clear()
      ..addAll(saved.attemptHistory);
  }

  Future<void> updateProfile(StudentProfile next) async {
    _profile = next;
    await _store.saveProfile(next);
    if (AppConfig.isSupabaseConfigured) {
      try {
        final user = Supabase.instance.client.auth.currentUser;
        if (user != null) {
          await Supabase.instance.client.auth.updateUser(
            UserAttributes(data: {'cee_profile': next.toJson()}),
          );
        }
      } catch (_) {
        // Non-fatal: profile is already persisted locally
      }
    }
  }

  Future<void> resetLocalProgress() async {
    _localConceptHistory.clear();
    _mistakeQuestionIds.clear();
    _bookmarkedQuestionIds.clear();
    _bookmarkNotes.clear();
    _syncedRemoteAnswerIds.clear();
    _attemptHistory.clear();
    _activeDraft = null;
    await _store.saveExamDraft(null);
    await _persistProgress();
  }

  Future<void> saveExamDraft(ExamDraft draft) async {
    _activeDraft = draft;
    await _store.saveExamDraft(draft);
  }

  Future<void> clearExamDraft() async {
    _activeDraft = null;
    await _store.saveExamDraft(null);
  }

  Future<void> _persistProgress() {
    return _store.save(
      SavedProgress(
        conceptHistory: Map<int, List<bool>>.from(_localConceptHistory),
        mistakeQuestionIds: Set<int>.from(_mistakeQuestionIds),
        bookmarkedQuestionIds: Set<int>.from(_bookmarkedQuestionIds),
        bookmarkNotes: Map<int, String>.from(_bookmarkNotes),
        attemptHistory: List<AttemptRecord>.from(_attemptHistory),
        syncedRemoteAnswerIds: Set<int>.from(_syncedRemoteAnswerIds),
      ),
    );
  }

  /// Merges remote Supabase `user_answers` rows idempotently so repeated syncs
  /// never double-count `attemptedCount` or distort accuracy.
  int mergeRemoteAnswers(List<Map<String, dynamic>> rows) {
    var added = 0;
    for (final row in rows) {
      final ansId = (row['id'] as num?)?.toInt();
      if (ansId != null && _syncedRemoteAnswerIds.contains(ansId)) {
        continue;
      }
      final qId = (row['question_id'] as num?)?.toInt();
      final isCorrect = row['is_correct'] as bool?;
      final q = row['questions'] as Map<String, dynamic>?;
      final conceptId = (q?['concept_id'] as num?)?.toInt();

      if (ansId != null) {
        _syncedRemoteAnswerIds.add(ansId);
      }
      if (conceptId != null && isCorrect != null) {
        _localConceptHistory.putIfAbsent(conceptId, () => []).add(isCorrect);
        added++;
      }
      if (qId != null && isCorrect != null) {
        if (isCorrect) {
          _mistakeQuestionIds.remove(qId);
        } else {
          _mistakeQuestionIds.add(qId);
        }
      }
    }
    return added;
  }

  /// Merges remote Supabase `user_attempts` rows into local history without duplicates.
  int mergeRemoteAttempts(List<Map<String, dynamic>> rows) {
    var added = 0;
    for (final row in rows) {
      final rawId = (row['id'] as num?)?.toInt();
      if (rawId == null) continue;
      final remoteId = 'remote_$rawId';
      if (_attemptHistory.any((a) => a.id == remoteId)) continue;

      final submittedAtRaw = row['submitted_at'] as String?;
      final submittedAt = submittedAtRaw != null
          ? (DateTime.tryParse(submittedAtRaw) ?? DateTime.now())
          : DateTime.now();
      final examSetId = (row['exam_set_id'] as num?)?.toInt();

      // Skip if this attempt already exists locally with matching set & timestamp
      final hasLocalMatch = _attemptHistory.any(
        (a) =>
            a.examSetId == examSetId &&
            (a.completedAt.difference(submittedAt).inSeconds).abs() <= 10,
      );
      if (hasLocalMatch) continue;

      final correct = (row['correct_count'] as num?)?.toInt() ?? 0;
      final wrong = (row['wrong_count'] as num?)?.toInt() ?? 0;
      final skipped = (row['skipped_count'] as num?)?.toInt() ?? 0;
      final total = correct + wrong + skipped;
      final examSet = row['exam_sets'] as Map<String, dynamic>?;
      final title = (examSet?['title'] as String?) ??
          (examSetId != null ? 'CEE Exam Set #$examSetId' : 'Synced CEE Attempt');
      final negMark = (examSet?['negative_mark'] as num?)?.toDouble() ?? 0.25;
      final score = (row['score'] as num?)?.toDouble() ?? (correct - wrong * negMark);

      _attemptHistory.add(
        AttemptRecord(
          id: remoteId,
          examTitle: title,
          examSetId: examSetId,
          completedAt: submittedAt,
          totalQuestions: total,
          correct: correct,
          wrong: wrong,
          skipped: skipped,
          score: score,
          negativeMark: negMark,
          subjectScores: const {},
        ),
      );
      added++;
    }
    if (added > 0) {
      _attemptHistory.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    }
    return added;
  }

  Future<void> syncFromSupabase() async {
    if (!AppConfig.isSupabaseConfigured) return;

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      // Hydrate profile from auth.userMetadata when local profile is untouched
      final remoteProfileRaw = user.userMetadata?['cee_profile'];
      if (remoteProfileRaw is Map<String, dynamic> &&
          _profile.displayName.isEmpty &&
          _profile.targetProgram == StudentProfile.defaults.targetProgram &&
          _profile.targetScore == StudentProfile.defaults.targetScore &&
          _profile.dailyGoalQuestions == StudentProfile.defaults.dailyGoalQuestions) {
        _profile = StudentProfile.fromJson(remoteProfileRaw);
        await _store.saveProfile(_profile);
      }

      final answerRows = await Supabase.instance.client
          .from('user_answers')
          .select('id, question_id, is_correct, questions(concept_id)')
          .eq('user_id', user.id)
          .order('id');

      mergeRemoteAnswers(
        (answerRows as List).whereType<Map<String, dynamic>>().toList(),
      );

      final attemptRows = await Supabase.instance.client
          .from('user_attempts')
          .select('id, exam_set_id, submitted_at, score, correct_count, wrong_count, skipped_count, exam_sets(title, negative_mark)')
          .eq('user_id', user.id)
          .order('submitted_at', ascending: false)
          .limit(50);

      mergeRemoteAttempts(
        (attemptRows as List).whereType<Map<String, dynamic>>().toList(),
      );

      await _persistProgress();
    } catch (_) {
      // Keep local progress if offline or Supabase is not initialized
    }
  }

  Future<void> _syncAttemptToSupabase({
    required int examSetId,
    required AttemptRecord record,
    required List<Question> questions,
    required Map<int, int> selectedByQuestionId,
    Map<int, int>? timeSpentByQuestionId,
  }) async {
    if (!AppConfig.isSupabaseConfigured) return;

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final inserted = await Supabase.instance.client
          .from('user_attempts')
          .insert({
            'user_id': user.id,
            'exam_set_id': examSetId,
            'submitted_at': record.completedAt.toIso8601String(),
            'score': record.score,
            'correct_count': record.correct,
            'wrong_count': record.wrong,
            'skipped_count': record.skipped,
          })
          .select('id')
          .single();

      final attemptId = (inserted['id'] as num).toInt();
      final answerRows = <Map<String, dynamic>>[];
      for (final q in questions) {
        final sel = selectedByQuestionId[q.id];
        answerRows.add({
          'attempt_id': attemptId,
          'user_id': user.id,
          'question_id': q.id,
          'selected_index': sel,
          'is_correct': sel == null ? null : sel == q.correctIndex,
          'time_spent_sec': timeSpentByQuestionId?[q.id] ?? 0,
        });
      }
      if (answerRows.isNotEmpty) {
        final insertedAnswers = await Supabase.instance.client
            .from('user_answers')
            .insert(answerRows)
            .select('id');
        for (final row in (insertedAnswers as List)) {
          final id = (row['id'] as num?)?.toInt();
          if (id != null) _syncedRemoteAnswerIds.add(id);
        }
        await _persistProgress();
      }
    } catch (_) {
      // Non-fatal: attempt is already persisted locally
    }
  }

  Set<int> get mistakeQuestionIds => Set.unmodifiable(_mistakeQuestionIds);
  Set<int> get bookmarkedQuestionIds => Set.unmodifiable(_bookmarkedQuestionIds);
  List<AttemptRecord> get attemptHistory => List.unmodifiable(_attemptHistory);

  bool isBookmarked(int questionId) => _bookmarkedQuestionIds.contains(questionId);

  bool toggleBookmark(int questionId) {
    final bool saved;
    if (_bookmarkedQuestionIds.contains(questionId)) {
      _bookmarkedQuestionIds.remove(questionId);
      saved = false;
    } else {
      _bookmarkedQuestionIds.add(questionId);
      saved = true;
    }
    unawaited(_persistProgress());
    return saved;
  }

  String? getBookmarkNote(int questionId) => _bookmarkNotes[questionId];

  void setBookmarkNote(int questionId, String note) {
    final trimmed = note.trim();
    if (trimmed.isEmpty) {
      _bookmarkNotes.remove(questionId);
    } else {
      _bookmarkedQuestionIds.add(questionId);
      _bookmarkNotes[questionId] = trimmed;
    }
    unawaited(_persistProgress());
  }

  void clearMistake(int questionId) {
    if (_mistakeQuestionIds.remove(questionId)) {
      unawaited(_persistProgress());
    }
  }

  void restoreMistake(int questionId) {
    if (_mistakeQuestionIds.add(questionId)) {
      unawaited(_persistProgress());
    }
  }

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
          'position, questions(id, concept_id, stem, image_url, options, correct_index, explanation, source_type, exam_board, exam_year_bs, question_style, difficulty, concepts(name, chapters(name, subjects(name))))',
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
        examBoard: (q['exam_board'] as String?) ?? 'MEC_CEE',
        examYearBs: q['exam_year_bs'] as int?,
        questionStyle: (q['question_style'] as String?) ?? 'conceptual',
        difficulty: q['difficulty'] as int,
      );
    }).toList();
  }

  Future<List<Question>> fetchAllPublishedQuestions({bool forceRefresh = false}) async {
    if (!forceRefresh && _allPublishedCache != null) {
      return _allPublishedCache!;
    }
    if (!AppConfig.isSupabaseConfigured) {
      _allPublishedCache = DemoData.questions;
      return _allPublishedCache!;
    }

    const pageSize = 1000;
    final allRows = <Map<String, dynamic>>[];
    var offset = 0;
    while (true) {
      final batch = await Supabase.instance.client
          .from('questions')
          .select(
            'id, concept_id, stem, image_url, options, correct_index, explanation, source_type, exam_board, exam_year_bs, question_style, difficulty, concepts(name, chapters(name, subjects(name)))',
          )
          .eq('status', 'published')
          .order('id')
          .range(offset, offset + pageSize - 1);
      final typed = (batch as List).whereType<Map<String, dynamic>>().toList();
      allRows.addAll(typed);
      if (typed.length < pageSize) break;
      offset += pageSize;
    }

    final list = allRows.map((q) {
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
        examBoard: (q['exam_board'] as String?) ?? 'MEC_CEE',
        examYearBs: q['exam_year_bs'] as int?,
        questionStyle: (q['question_style'] as String?) ?? 'conceptual',
        difficulty: q['difficulty'] as int,
      );
    }).toList();

    _allPublishedCache = list;
    return list;
  }

  Future<List<Question>> buildCustomMockQuestions(CustomMockConfig config) async {
    if (config.explicitQuestions != null) {
      final list = List<Question>.from(config.explicitQuestions!);
      if (config.shuffle) list.shuffle(Random());
      return list;
    }

    final all = await fetchAllPublishedQuestions();
    final rng = Random();

    final filtered = all.where((q) {
      final subOk = config.subjects.isEmpty || config.subjects.contains(q.subjectName);
      final chOk = config.chapters.isEmpty || config.chapters.contains(q.chapterName);
      final conOk = config.concepts.isEmpty || config.concepts.contains(q.conceptName);
      final boardOk = config.examBoards.isEmpty || config.examBoards.contains(q.examBoard);
      final yearOk = config.examYears.isEmpty ||
          (q.examYearBs != null && config.examYears.contains(q.examYearBs));
      final srcOk = switch (config.sourceFilter) {
        MockSourceFilter.all => true,
        MockSourceFilter.memoryBased => q.sourceType == QuestionSourceType.memoryBased,
        MockSourceFilter.preMec => q.sourceType == QuestionSourceType.preMec,
        MockSourceFilter.predicted => q.sourceType == QuestionSourceType.predicted,
      };
      return subOk && chOk && conOk && boardOk && yearOk && srcOk;
    }).toList();

    if (filtered.isEmpty) return [];

    final targetCount = config.questionCount.clamp(1, filtered.length);
    final useMecWeights = config.mecWeighted &&
        config.chapters.isEmpty &&
        config.concepts.isEmpty &&
        (config.subjects.isEmpty || config.subjects.length == 5);

    if (!useMecWeights) {
      if (config.shuffle) filtered.shuffle(rng);
      return filtered.take(targetCount).toList();
    }

    // Official MEC CEE proportional ratios: Physics 25%, Chemistry 25%, Botany 20%, Zoology 20%, MAT 10%
    const quotas = <String, double>{
      'Physics': 0.25,
      'Chemistry': 0.25,
      'Botany': 0.20,
      'Zoology': 0.20,
      'MAT': 0.10,
    };

    final bySubject = <String, List<Question>>{};
    for (final q in filtered) {
      bySubject.putIfAbsent(q.subjectName, () => []).add(q);
    }
    if (config.shuffle) {
      for (final list in bySubject.values) {
        list.shuffle(rng);
      }
    }

    final picked = <Question>[];
    final pickedIds = <int>{};

    for (final entry in quotas.entries) {
      final pool = bySubject[entry.key] ?? const <Question>[];
      final want = (targetCount * entry.value).round();
      for (final q in pool.take(want)) {
        if (picked.length >= targetCount) break;
        picked.add(q);
        pickedIds.add(q.id);
      }
    }

    // Fill any rounding remainder from remaining questions
    if (picked.length < targetCount) {
      final leftovers = filtered.where((q) => !pickedIds.contains(q.id)).toList();
      if (config.shuffle) leftovers.shuffle(rng);
      for (final q in leftovers) {
        if (picked.length >= targetCount) break;
        picked.add(q);
      }
    }

    return picked;
  }

  Future<List<ConceptInsight>> fetchConceptInsights({bool forceRefresh = false}) async {
    if (!forceRefresh && _conceptInsightsCache != null) {
      return _conceptInsightsCache!;
    }
    if (!AppConfig.isSupabaseConfigured) {
      _conceptInsightsCache = DemoData.concepts;
      return _conceptInsightsCache!;
    }

    final rows = await Supabase.instance.client
        .from('concepts')
        .select('id, name, prediction_score, avg_per_year, last_seen_year_bs, is_overdue, chapters(name, subjects(name))')
        .order('prediction_score', ascending: false);

    final list = (rows as List).map((r) {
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
    _conceptInsightsCache = list;
    return list;
  }

  Future<List<SubjectStat>> fetchSubjectStats() async {
    return DemoData.subjects;
  }

  void recordLocalAnswers(List<Question> questions, Map<int, int> selectedByQuestionId) {
    for (final q in questions) {
      final sel = selectedByQuestionId[q.id];
      if (sel == null) continue;
      final isRight = sel == q.correctIndex;
      _localConceptHistory.putIfAbsent(q.conceptId, () => []).add(isRight);
      if (isRight) {
        _mistakeQuestionIds.remove(q.id);
      } else {
        _mistakeQuestionIds.add(q.id);
      }
    }
  }

  AttemptRecord recordAttempt({
    required String examTitle,
    int? examSetId,
    String? paperKey,
    required List<Question> questions,
    required Map<int, int> selectedByQuestionId,
    required double negativeMark,
    int durationSeconds = 0,
    Map<int, int>? timeSpentByQuestionId,
  }) {
    recordLocalAnswers(questions, selectedByQuestionId);

    var correct = 0;
    var wrong = 0;
    var skipped = 0;
    final subCorrect = <String, int>{};
    final subTotal = <String, int>{};

    for (final q in questions) {
      subTotal[q.subjectName] = (subTotal[q.subjectName] ?? 0) + 1;
      final sel = selectedByQuestionId[q.id];
      if (sel == null) {
        skipped++;
      } else if (sel == q.correctIndex) {
        correct++;
        subCorrect[q.subjectName] = (subCorrect[q.subjectName] ?? 0) + 1;
      } else {
        wrong++;
      }
    }

    final score = correct - (wrong * negativeMark);
    final record = AttemptRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      examTitle: examTitle,
      examSetId: examSetId,
      paperKey: paperKey,
      completedAt: DateTime.now(),
      totalQuestions: questions.length,
      correct: correct,
      wrong: wrong,
      skipped: skipped,
      score: score,
      negativeMark: negativeMark,
      durationSeconds: durationSeconds,
      subjectScores: {
        for (final sub in subTotal.keys)
          sub: SubjectScore(correct: subCorrect[sub] ?? 0, total: subTotal[sub]!),
      },
      selectedAnswers: Map<int, int>.from(selectedByQuestionId),
      timeSpentByQuestionId: timeSpentByQuestionId == null
          ? const {}
          : Map<int, int>.from(timeSpentByQuestionId),
    );

    _attemptHistory.insert(0, record);
    unawaited(_persistProgress());
    if (examSetId != null) {
      unawaited(
        _syncAttemptToSupabase(
          examSetId: examSetId,
          record: record,
          questions: questions,
          selectedByQuestionId: selectedByQuestionId,
          timeSpentByQuestionId: timeSpentByQuestionId,
        ),
      );
    }
    return record;
  }

  Map<String, PaperAttemptSummary> getAllPaperStats() {
    final grouped = <String, List<AttemptRecord>>{};
    for (final a in _attemptHistory) {
      final key = a.paperKey;
      if (key == null || key.isEmpty) continue;
      grouped.putIfAbsent(key, () => []).add(a);
    }
    final result = <String, PaperAttemptSummary>{};
    for (final entry in grouped.entries) {
      final list = entry.value;
      var bestScore = list.first.score;
      var bestAcc = list.first.accuracyPercent;
      var latest = list.first;
      for (final item in list) {
        if (item.score > bestScore) bestScore = item.score;
        if (item.accuracyPercent > bestAcc) bestAcc = item.accuracyPercent;
        if (item.completedAt.isAfter(latest.completedAt)) latest = item;
      }
      result[entry.key] = PaperAttemptSummary(
        paperKey: entry.key,
        attemptCount: list.length,
        bestScore: bestScore,
        bestAccuracyPercent: bestAcc,
        lastTotalQuestions: latest.totalQuestions,
        lastAttemptedAt: latest.completedAt,
      );
    }
    return result;
  }

  PaperAttemptSummary? getPaperStats(String examBoard, int yearBs) {
    return getAllPaperStats()[makePaperKey(examBoard, yearBs)];
  }

  /// Builds a personalized Smart Daily Drill blending:
  /// - up to 40% Mistake Bank questions
  /// - up to 40% top-ROI / overdue concept questions (preferring unseen MCQs)
  /// - remaining slots balanced across subjects
  Future<CustomMockConfig?> buildSmartDailyDrill({
    int count = 15,
    bool studyMode = false,
  }) async {
    final all = await fetchAllPublishedQuestions();
    if (all.isEmpty) return null;

    final target = count.clamp(1, all.length);
    final rng = Random();
    final picked = <Question>[];
    final pickedIds = <int>{};
    final seenIds = <int>{
      for (final a in _attemptHistory) ...a.selectedAnswers.keys,
    };

    // 1. Up to 40% from Mistake Bank
    final mistakeBudget = (target * 0.4).round();
    final mistakePool = all.where((q) => _mistakeQuestionIds.contains(q.id)).toList()
      ..shuffle(rng);
    for (final q in mistakePool.take(mistakeBudget)) {
      picked.add(q);
      pickedIds.add(q.id);
    }

    // 2. Up to 40% from top ROI / overdue concepts (prefer unseen)
    final roiItems = await fetchPersonalRoiRadar();
    final roiTarget = (target * 0.8).round();
    final byConcept = <int, List<Question>>{};
    for (final q in all) {
      byConcept.putIfAbsent(q.conceptId, () => []).add(q);
    }
    for (final item in roiItems) {
      if (picked.length >= roiTarget) break;
      final pool = (byConcept[item.concept.id] ?? const <Question>[])
          .where((q) => !pickedIds.contains(q.id))
          .toList();
      if (pool.isEmpty) continue;
      pool.sort((a, b) {
        final aSeen = seenIds.contains(a.id) ? 1 : 0;
        final bSeen = seenIds.contains(b.id) ? 1 : 0;
        return aSeen.compareTo(bSeen);
      });
      final takeN = item.concept.isOverdue ? 2 : 1;
      for (final q in pool.take(takeN)) {
        if (picked.length >= roiTarget) break;
        picked.add(q);
        pickedIds.add(q.id);
      }
    }

    // 3. Fill remainder preferring unseen & balanced across subjects
    if (picked.length < target) {
      final remaining = all.where((q) => !pickedIds.contains(q.id)).toList()..shuffle(rng);
      remaining.sort((a, b) {
        final aSeen = seenIds.contains(a.id) ? 1 : 0;
        final bSeen = seenIds.contains(b.id) ? 1 : 0;
        return aSeen.compareTo(bSeen);
      });
      for (final q in remaining) {
        if (picked.length >= target) break;
        picked.add(q);
        pickedIds.add(q.id);
      }
    }

    return CustomMockConfig(
      title: 'Smart Daily Drill (${picked.length} Qs)',
      questionCount: picked.length,
      durationMinutes: (picked.length * 1.0).ceil().clamp(5, 45),
      negativeMark: studyMode ? 0.0 : 0.25,
      shuffle: false,
      studyMode: studyMode,
      explicitQuestions: picked,
    );
  }

  /// Exports profile + progress as a portable JSON backup string.
  String exportBackupJson() {
    final payload = {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'profile': _profile.toJson(),
      'progress': SavedProgress(
        conceptHistory: Map<int, List<bool>>.from(_localConceptHistory),
        mistakeQuestionIds: Set<int>.from(_mistakeQuestionIds),
        bookmarkedQuestionIds: Set<int>.from(_bookmarkedQuestionIds),
        bookmarkNotes: Map<int, String>.from(_bookmarkNotes),
        attemptHistory: List<AttemptRecord>.from(_attemptHistory),
        syncedRemoteAnswerIds: Set<int>.from(_syncedRemoteAnswerIds),
      ).toJson(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Imports a previously exported JSON backup string.
  Future<void> importBackupJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic> ||
        decoded['progress'] is! Map<String, dynamic>) {
      throw const FormatException('Invalid CEE Prep backup format.');
    }
    final parsedProgress = SavedProgress.fromJson(
      decoded['progress'] as Map<String, dynamic>,
    );
    final parsedProfile = decoded['profile'] is Map<String, dynamic>
        ? StudentProfile.fromJson(decoded['profile'] as Map<String, dynamic>)
        : _profile;

    _localConceptHistory
      ..clear()
      ..addAll(parsedProgress.conceptHistory);
    _mistakeQuestionIds
      ..clear()
      ..addAll(parsedProgress.mistakeQuestionIds);
    _bookmarkedQuestionIds
      ..clear()
      ..addAll(parsedProgress.bookmarkedQuestionIds);
    _bookmarkNotes
      ..clear()
      ..addAll(parsedProgress.bookmarkNotes);
    _syncedRemoteAnswerIds
      ..clear()
      ..addAll(parsedProgress.syncedRemoteAnswerIds);
    _attemptHistory
      ..clear()
      ..addAll(parsedProgress.attemptHistory);
    _profile = parsedProfile;

    await _store.saveProfile(_profile);
    await _persistProgress();
  }

  Future<List<Question>> fetchMistakeQuestions() async {
    if (_mistakeQuestionIds.isEmpty) return const [];
    final all = await fetchAllPublishedQuestions();
    return all.where((q) => _mistakeQuestionIds.contains(q.id)).toList();
  }

  Future<List<Question>> fetchBookmarkedQuestions() async {
    if (_bookmarkedQuestionIds.isEmpty) return const [];
    final all = await fetchAllPublishedQuestions();
    return all.where((q) => _bookmarkedQuestionIds.contains(q.id)).toList();
  }

  Future<List<Question>> fetchQuestionsForConcept(int conceptId) async {
    final all = await fetchAllPublishedQuestions();
    return all.where((q) => q.conceptId == conceptId).toList();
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

final allPublishedQuestionsProvider = FutureProvider<List<Question>>(
  (ref) => ref.watch(ceeRepositoryProvider).fetchAllPublishedQuestions(),
);

final conceptInsightsProvider = FutureProvider<List<ConceptInsight>>(
  (ref) => ref.watch(ceeRepositoryProvider).fetchConceptInsights(),
);

final roiRadarProvider = FutureProvider<List<RoiItem>>((ref) {
  ref.watch(roiRefreshTickProvider);
  return ref.watch(ceeRepositoryProvider).fetchPersonalRoiRadar();
});

final attemptHistoryProvider = Provider<List<AttemptRecord>>((ref) {
  ref.watch(roiRefreshTickProvider);
  return ref.watch(ceeRepositoryProvider).attemptHistory;
});

final mistakeQuestionsProvider = FutureProvider<List<Question>>((ref) {
  ref.watch(roiRefreshTickProvider);
  return ref.watch(ceeRepositoryProvider).fetchMistakeQuestions();
});

final bookmarkedQuestionsProvider = FutureProvider<List<Question>>((ref) {
  ref.watch(roiRefreshTickProvider);
  return ref.watch(ceeRepositoryProvider).fetchBookmarkedQuestions();
});

final studentProfileProvider = Provider<StudentProfile>((ref) {
  ref.watch(roiRefreshTickProvider);
  return ref.watch(ceeRepositoryProvider).profile;
});

final activeExamDraftProvider = Provider<ExamDraft?>((ref) {
  ref.watch(roiRefreshTickProvider);
  return ref.watch(ceeRepositoryProvider).activeDraft;
});

final bookmarkNotesProvider = Provider<Map<int, String>>((ref) {
  ref.watch(roiRefreshTickProvider);
  return ref.watch(ceeRepositoryProvider).bookmarkNotes;
});

final paperStatsProvider = Provider<Map<String, PaperAttemptSummary>>((ref) {
  ref.watch(roiRefreshTickProvider);
  return ref.watch(ceeRepositoryProvider).getAllPaperStats();
});

final authStateProvider = StreamProvider<User?>((ref) {
  if (!AppConfig.isSupabaseConfigured) {
    return Stream<User?>.value(null);
  }
  return Supabase.instance.client.auth.onAuthStateChange
      .map((event) => event.session?.user);
});
