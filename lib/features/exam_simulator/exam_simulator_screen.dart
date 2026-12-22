import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app.dart';
import '../../core/models.dart';
import '../../core/repository.dart';
import '../../core/widgets/latex_text.dart';
import '../../core/widgets/studio_ui.dart';
import '../flagging/flag_question_dialog.dart';

enum _PaletteStatusFilter { all, unanswered, marked, wrong, skipped, correct }

class ExamSimulatorScreen extends ConsumerStatefulWidget {
  final int? examSetId;
  final CustomMockConfig? customConfig;
  final ExamDraft? resumeDraft;
  final bool studyMode;

  const ExamSimulatorScreen({
    super.key,
    this.examSetId,
    this.customConfig,
    this.resumeDraft,
    this.studyMode = false,
  });

  @override
  ConsumerState<ExamSimulatorScreen> createState() => _ExamSimulatorScreenState();
}

class _ExamSimulatorScreenState extends ConsumerState<ExamSimulatorScreen> {
  List<Question> _questions = [];
  bool _loading = true;
  int _currentIndex = 0;
  final Map<int, int> _selectedAnswers = {};
  final Set<int> _markedForReview = {};
  final Set<int> _revealedInStudy = {};
  final Map<int, Set<int>> _eliminatedOptions = {};
  final Map<int, int> _timeSpentByQuestionId = {};
  bool _submitted = false;
  bool _studyMode = false;
  bool _paused = false;
  int _secondsLeft = 15 * 60;
  int _elapsedSeconds = 0;
  double _negativeMark = 0.25;
  String _examTitle = 'CEE Practice Exam';
  String? _paperKey;
  int? _effectiveExamSetId;
  String _draftKey = 'custom';
  String? _paletteSubject;
  _PaletteStatusFilter _paletteFilter = _PaletteStatusFilter.all;
  Timer? _timer;
  final FocusNode _keyboardFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _studyMode = widget.resumeDraft?.studyMode ??
        widget.studyMode || (widget.customConfig?.studyMode ?? false);
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    final repo = ref.read(ceeRepositoryProvider);
    List<Question> questions = [];
    int durationSec = 15 * 60;
    int elapsedSec = 0;
    int startIdx = 0;
    double negMark = 0.25;
    String title = 'CEE Practice Exam';
    String? paperKey;
    int? examSetId = widget.examSetId;
    String draftKey = 'custom';

    if (widget.resumeDraft != null) {
      final draft = widget.resumeDraft!;
      examSetId = draft.examSetId;
      paperKey = draft.paperKey;
      draftKey = draft.key;
      title = draft.examTitle;
      negMark = draft.negativeMark;
      durationSec = draft.secondsLeft.clamp(1, 36000);
      elapsedSec = draft.elapsedSeconds;
      _studyMode = draft.studyMode;

      final List<Question> sourcePool = draft.examSetId != null
          ? await repo.fetchQuestionsForSet(draft.examSetId!)
          : await repo.fetchAllPublishedQuestions();
      final byId = {for (final q in sourcePool) q.id: q};
      questions = [
        for (final id in draft.questionIds)
          if (byId[id] != null) byId[id]!,
      ];
      if (questions.isEmpty && sourcePool.isNotEmpty) {
        questions = sourcePool;
      }
      _selectedAnswers
        ..clear()
        ..addAll(draft.selectedAnswers);
      _markedForReview
        ..clear()
        ..addAll(draft.markedForReview);
      _eliminatedOptions
        ..clear()
        ..addAll({
          for (final e in draft.eliminatedOptions.entries)
            e.key: Set<int>.from(e.value),
        });
      _timeSpentByQuestionId
        ..clear()
        ..addAll(draft.timeSpentByQuestionId);
      startIdx = questions.isEmpty ? 0 : draft.currentIndex.clamp(0, questions.length - 1);
    } else if (widget.customConfig != null) {
      final cfg = widget.customConfig!;
      questions = await repo.buildCustomMockQuestions(cfg);
      durationSec = cfg.durationMinutes * 60;
      negMark = cfg.negativeMark;
      title = cfg.title;
      paperKey = cfg.paperKey;
      draftKey = cfg.paperKey != null ? 'paper_${cfg.paperKey}' : 'custom';
    } else {
      final setId = widget.examSetId ?? 1;
      examSetId = setId;
      draftKey = 'set_$setId';
      questions = await repo.fetchQuestionsForSet(setId);
      final sets = await repo.fetchExamSets();
      final match = sets.where((s) => s.id == setId).firstOrNull;
      title = match?.title ?? 'CEE Exam Set #$setId';
      durationSec = (match?.durationMinutes ?? (questions.length >= 100 ? 180 : 15)) * 60;
      negMark = match?.negativeMark ?? 0.25;
    }

    if (!mounted) return;
    setState(() {
      _questions = questions;
      _loading = false;
      _currentIndex = startIdx;
      _secondsLeft = durationSec;
      _elapsedSeconds = elapsedSec;
      _negativeMark = negMark;
      _examTitle = title;
      _paperKey = paperKey;
      _effectiveExamSetId = examSetId;
      _draftKey = draftKey;
    });
    if (questions.isNotEmpty) _startTimer();
  }

  ExamDraft _buildDraftSnapshot() {
    return ExamDraft(
      key: _draftKey,
      examTitle: _examTitle,
      examSetId: _effectiveExamSetId,
      paperKey: _paperKey,
      studyMode: _studyMode,
      negativeMark: _negativeMark,
      secondsLeft: _secondsLeft,
      elapsedSeconds: _elapsedSeconds,
      currentIndex: _currentIndex,
      questionIds: _questions.map((q) => q.id).toList(),
      selectedAnswers: Map<int, int>.from(_selectedAnswers),
      markedForReview: Set<int>.from(_markedForReview),
      eliminatedOptions: {
        for (final e in _eliminatedOptions.entries)
          if (e.value.isNotEmpty) e.key: Set<int>.from(e.value),
      },
      timeSpentByQuestionId: Map<int, int>.from(_timeSpentByQuestionId),
      updatedAt: DateTime.now(),
    );
  }

  Future<void> _saveDraftSilently({bool notifyUi = false}) async {
    if (_submitted || _questions.isEmpty) return;
    await ref.read(ceeRepositoryProvider).saveExamDraft(_buildDraftSnapshot());
    if (notifyUi && mounted) {
      ref.read(roiRefreshTickProvider.notifier).state++;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_submitted || _paused || _questions.isEmpty) return;
      final activeQId = _questions[_currentIndex].id;
      if (!_studyMode && _secondsLeft <= 1) {
        t.cancel();
        _elapsedSeconds++;
        _timeSpentByQuestionId[activeQId] =
            (_timeSpentByQuestionId[activeQId] ?? 0) + 1;
        _finalizeSubmit();
        return;
      }

      setState(() {
        _elapsedSeconds++;
        _timeSpentByQuestionId[activeQId] =
            (_timeSpentByQuestionId[activeQId] ?? 0) + 1;
        if (!_studyMode) {
          _secondsLeft--;
        }
      });

      if (_elapsedSeconds % 15 == 0 && _selectedAnswers.isNotEmpty) {
        unawaited(_saveDraftSilently());
      }
    });
  }

  void _togglePause() {
    if (_submitted || _studyMode) return;
    setState(() => _paused = !_paused);
    if (_paused) {
      unawaited(_saveDraftSilently(notifyUi: true));
    }
  }

  Future<void> _saveAndExit() async {
    await _saveDraftSilently(notifyUi: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Session saved. Resume anytime from Practice.'),
      ),
    );
    context.pop();
  }

  Future<void> _confirmSubmit() async {
    if (_submitted) return;
    final unanswered = _questions.length - _selectedAnswers.length;
    final marked = _markedForReview.length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_studyMode ? 'Finish Study Session?' : 'Submit Exam?'),
        content: Text(
          unanswered == 0 && marked == 0
              ? 'You have answered all ${_questions.length} questions. Ready to score your attempt?'
              : 'You still have $unanswered unanswered and $marked marked for review. Submit anyway?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Reviewing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(_studyMode ? 'Finish & Log' : 'Submit & Score'),
          ),
        ],
      ),
    );
    if (confirmed == true) _finalizeSubmit();
  }

  void _finalizeSubmit() {
    if (_submitted) return;
    _timer?.cancel();
    final repo = ref.read(ceeRepositoryProvider);
    repo.recordAttempt(
      examTitle: _examTitle,
      examSetId: _effectiveExamSetId,
      paperKey: _paperKey,
      questions: _questions,
      selectedByQuestionId: _selectedAnswers,
      negativeMark: _negativeMark,
      durationSeconds: _elapsedSeconds,
      timeSpentByQuestionId: _timeSpentByQuestionId,
    );
    unawaited(repo.clearExamDraft());
    ref.read(roiRefreshTickProvider.notifier).state++;
    setState(() {
      _paused = false;
      _submitted = true;
      _paletteFilter = _PaletteStatusFilter.all;
    });
  }

  Future<bool> _confirmExit() async {
    if (_submitted || (_selectedAnswers.isEmpty && _elapsedSeconds < 20)) {
      return true;
    }
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pause or Leave Session?'),
        content: const Text(
          'You can save your current answers and timer to resume later, or discard this attempt.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('stay'),
            child: const Text('Stay'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop('discard'),
            child: const Text('Discard'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop('save'),
            child: const Text('Save & Exit'),
          ),
        ],
      ),
    );
    if (action == 'save') {
      await _saveDraftSilently(notifyUi: true);
      return true;
    }
    if (action == 'discard') {
      await ref.read(ceeRepositoryProvider).clearExamDraft();
      ref.read(roiRefreshTickProvider.notifier).state++;
      return true;
    }
    return false;
  }

  void _toggleOption(int optionIndex) {
    if (_submitted || _paused || _questions.isEmpty) return;
    final q = _questions[_currentIndex];
    if (_studyMode && _selectedAnswers.containsKey(q.id)) return;
    setState(() {
      _eliminatedOptions[q.id]?.remove(optionIndex);
      if (_selectedAnswers[q.id] == optionIndex) {
        _selectedAnswers.remove(q.id);
      } else {
        _selectedAnswers[q.id] = optionIndex;
      }
    });
    unawaited(_saveDraftSilently());
  }

  void _toggleEliminate(int questionId, int optionIndex) {
    if (_submitted || _paused) return;
    setState(() {
      final set = _eliminatedOptions.putIfAbsent(questionId, () => <int>{});
      if (set.contains(optionIndex)) {
        set.remove(optionIndex);
      } else {
        set.add(optionIndex);
        if (_selectedAnswers[questionId] == optionIndex) {
          _selectedAnswers.remove(questionId);
        }
      }
    });
    unawaited(_saveDraftSilently());
  }

  void _toggleReview() {
    if (_submitted || _paused || _questions.isEmpty) return;
    final q = _questions[_currentIndex];
    setState(() {
      if (_markedForReview.contains(q.id)) {
        _markedForReview.remove(q.id);
      } else {
        _markedForReview.add(q.id);
      }
    });
    unawaited(_saveDraftSilently());
  }

  void _toggleBookmark(Question q) {
    final saved = ref.read(ceeRepositoryProvider).toggleBookmark(q.id);
    ref.read(roiRefreshTickProvider.notifier).state++;
    setState(() {});
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 1),
        content: Text(saved ? 'Saved to Bookmarks' : 'Removed from Bookmarks'),
      ),
    );
  }

  void _jumpToQuestion(int idx) {
    if (idx < 0 || idx >= _questions.length) return;
    setState(() => _currentIndex = idx);
    if (!_submitted && _selectedAnswers.isNotEmpty) {
      unawaited(_saveDraftSilently());
    }
  }

  void _jumpToFirstWrong() {
    final idx = _questions.indexWhere((q) {
      final sel = _selectedAnswers[q.id];
      return sel != null && sel != q.correctIndex;
    });
    setState(() {
      _paletteFilter = _PaletteStatusFilter.wrong;
      _paletteSubject = null;
      if (idx != -1) _currentIndex = idx;
    });
  }

  void _practiceWrongQuestions() {
    final wrongQs = _questions.where((q) {
      final sel = _selectedAnswers[q.id];
      return sel != null && sel != q.correctIndex;
    }).toList();
    if (wrongQs.isEmpty) return;
    final config = CustomMockConfig(
      title: 'Mistake Review (${wrongQs.length} Qs)',
      questionCount: wrongQs.length,
      durationMinutes: (wrongQs.length * 1.2).ceil().clamp(5, 60),
      negativeMark: 0.0,
      shuffle: false,
      studyMode: true,
      explicitQuestions: wrongQs,
    );
    ref.read(activeCustomMockProvider.notifier).state = config;
    context.pushReplacement('/exam/custom', extra: config);
  }

  void _openImageZoom(String imageUrl) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Theme.of(ctx).colorScheme.surface,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Theme.of(ctx).dividerColor),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820, maxHeight: 620),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
                child: Row(
                  children: [
                    Text(
                      'Question Figure — Pinch or scroll to zoom',
                      style: Theme.of(ctx).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: Theme.of(ctx).dividerColor),
              Flexible(
                child: InteractiveViewer(
                  minScale: 0.7,
                  maxScale: 4.0,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Image.network(imageUrl, fit: BoxFit.contain),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openMobileNavigator() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              minChildSize: 0.4,
              builder: (_, __) => _QuestionPalette(
                questions: _questions,
                currentIndex: _currentIndex,
                selectedAnswers: _selectedAnswers,
                markedForReview: _markedForReview,
                submitted: _submitted,
                selectedSubject: _paletteSubject,
                statusFilter: _paletteFilter,
                onSubjectChanged: (sub) {
                  setState(() => _paletteSubject = sub);
                  setSheetState(() {});
                },
                onFilterChanged: (f) {
                  setState(() => _paletteFilter = f);
                  setSheetState(() {});
                },
                onSelect: (idx) {
                  _jumpToQuestion(idx);
                  Navigator.of(sheetCtx).pop();
                },
                inSheet: true,
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _keyboardFocus.dispose();
    super.dispose();
  }

  String _formatTime(int totalSeconds) {
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  ({
    int correct,
    int wrong,
    int skipped,
    double score,
    Map<String, ({int correct, int total})> bySubject,
  }) _computeResults() {
    var correct = 0;
    var wrong = 0;
    var skipped = 0;
    final bySubject = <String, ({int correct, int total})>{};

    for (final q in _questions) {
      final prev = bySubject[q.subjectName] ?? (correct: 0, total: 0);
      final sel = _selectedAnswers[q.id];
      var isRight = false;
      if (sel == null) {
        skipped++;
      } else if (sel == q.correctIndex) {
        correct++;
        isRight = true;
      } else {
        wrong++;
      }
      bySubject[q.subjectName] = (
        correct: prev.correct + (isRight ? 1 : 0),
        total: prev.total + 1,
      );
    }

    final score = correct - (wrong * _negativeMark);
    return (
      correct: correct,
      wrong: wrong,
      skipped: skipped,
      score: score,
      bySubject: bySubject,
    );
  }

  Future<void> _openFlagDialog(Question q) async {
    final reported = await showDialog<bool>(
      context: context,
      builder: (_) => FlagQuestionDialog(questionId: q.id),
    );
    if (reported == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thanks! Your correction report has been logged.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Exam Simulator')),
        body: const Center(child: Text('No questions found in this exam set.')),
      );
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = AppColors.accentOf(context);
    final muted = AppColors.mutedOf(context);

    final q = _questions[_currentIndex];
    final selected = _selectedAnswers[q.id];
    final eliminated = _eliminatedOptions[q.id] ?? const <int>{};
    final qSeconds = _timeSpentByQuestionId[q.id] ?? 0;
    final isSlowQuestion = qSeconds >= 90;
    final results = _submitted ? _computeResults() : null;
    final isTimeLow = !_submitted && !_studyMode && _secondsLeft <= 120;
    final progress = _selectedAnswers.length / _questions.length;
    final isBookmarked = ref.read(ceeRepositoryProvider).isBookmarked(q.id);

    return PopScope(
      canPop: _submitted || (_selectedAnswers.isEmpty && _elapsedSeconds < 20),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await _confirmExit();
        if (ok && context.mounted) context.pop();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
            if (!_paused && _currentIndex > 0) _jumpToQuestion(_currentIndex - 1);
          },
          const SingleActivator(LogicalKeyboardKey.arrowRight): () {
            if (_paused) return;
            if (_currentIndex < _questions.length - 1) {
              _jumpToQuestion(_currentIndex + 1);
            } else if (!_submitted) {
              _confirmSubmit();
            }
          },
          const SingleActivator(LogicalKeyboardKey.digit1): () => _toggleOption(0),
          const SingleActivator(LogicalKeyboardKey.digit2): () => _toggleOption(1),
          const SingleActivator(LogicalKeyboardKey.digit3): () => _toggleOption(2),
          const SingleActivator(LogicalKeyboardKey.digit4): () => _toggleOption(3),
          const SingleActivator(LogicalKeyboardKey.keyA): () => _toggleOption(0),
          const SingleActivator(LogicalKeyboardKey.keyB): () => _toggleOption(1),
          const SingleActivator(LogicalKeyboardKey.keyC): () => _toggleOption(2),
          const SingleActivator(LogicalKeyboardKey.keyD): () => _toggleOption(3),
          const SingleActivator(LogicalKeyboardKey.keyM): _toggleReview,
          const SingleActivator(LogicalKeyboardKey.keyS): () {
            if (_questions.isNotEmpty) _toggleBookmark(_questions[_currentIndex]);
          },
          const SingleActivator(LogicalKeyboardKey.keyP): _togglePause,
        },
        child: Focus(
          focusNode: _keyboardFocus,
          autofocus: true,
          child: Scaffold(
            appBar: AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Q${_currentIndex + 1} / ${_questions.length}  ·  ${q.subjectName}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    _examTitle,
                    style: TextStyle(fontSize: 11.5, color: muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(2.5),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 2.5,
                  backgroundColor: theme.dividerColor,
                  color: accent,
                ),
              ),
              actions: [
                if (!_submitted && _studyMode)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Center(
                      child: Builder(
                        builder: (context) {
                          final answered = _selectedAnswers.length;
                          var right = 0;
                          for (final item in _questions) {
                            if (_selectedAnswers[item.id] == item.correctIndex) {
                              right++;
                            }
                          }
                          return StudioTagPill(
                            icon: Icons.menu_book_rounded,
                            label: answered == 0
                                ? 'Study · Untimed'
                                : 'Study · $right/$answered',
                            tone: StudioTagTone.primary,
                            mono: true,
                          );
                        },
                      ),
                    ),
                  ),
                if (!_submitted && !_studyMode) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isTimeLow
                              ? AppColors.softBgOf(context, AppColors.danger)
                              : AppColors.canvasOf(context),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isTimeLow
                                ? AppColors.danger
                                : theme.dividerColor,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _paused ? Icons.pause_circle_outline_rounded : Icons.timer_outlined,
                              size: 14.5,
                              color: isTimeLow ? AppColors.danger : theme.colorScheme.onSurface,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _formatTime(_secondsLeft),
                              style: AppColors.mono(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isTimeLow ? AppColors.danger : theme.colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _paused ? 'Resume (P)' : 'Pause exam (P)',
                    visualDensity: VisualDensity.compact,
                    onPressed: _togglePause,
                    icon: Icon(
                      _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                      size: 20,
                    ),
                  ),
                ],
                if (!_submitted)
                  Padding(
                    padding: const EdgeInsets.only(right: 12, left: 4),
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      ),
                      onPressed: _confirmSubmit,
                      child: Text(_studyMode ? 'Finish' : 'Submit'),
                    ),
                  ),
              ],
            ),
            body: Stack(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 920;
                    final hPad = constraints.maxWidth < 600 ? 16.0 : 24.0;

                    final questionPane = Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 700),
                        child: ListView(
                          padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 40),
                          children: [
                            if (_submitted && results != null)
                              _ResultSummaryCard(
                                results: results,
                                total: _questions.length,
                                negativeMark: _negativeMark,
                                elapsedSeconds: _elapsedSeconds,
                                onReviewWrongOnly: results.wrong > 0 ? _jumpToFirstWrong : null,
                                onPracticeMistakes:
                                    results.wrong > 0 ? _practiceWrongQuestions : null,
                              ),

                            // Question metadata & quick actions
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      StudioTagPill(
                                        label: q.sourceType.label,
                                        tone: q.sourceType == QuestionSourceType.predicted
                                            ? StudioTagTone.warning
                                            : StudioTagTone.primary,
                                      ),
                                      if (q.paperBadgeLabel != null)
                                        StudioTagPill(
                                          label: q.paperBadgeLabel!,
                                          tone: StudioTagTone.neutral,
                                          mono: true,
                                        ),
                                      StudioTagPill(
                                        label: q.styleDisplayLabel,
                                        tone: StudioTagTone.neutral,
                                      ),
                                      StudioTagPill(
                                        label: q.chapterName,
                                        tone: StudioTagTone.neutral,
                                      ),
                                      if (qSeconds > 0)
                                        StudioTagPill(
                                          icon: Icons.schedule_rounded,
                                          label: _submitted &&
                                                  selected != null &&
                                                  selected != q.correctIndex &&
                                                  isSlowQuestion
                                              ? '${_formatTime(qSeconds)} · Slow'
                                              : _formatTime(qSeconds),
                                          tone: isSlowQuestion && (!_studyMode || _submitted)
                                              ? StudioTagTone.warning
                                              : StudioTagTone.neutral,
                                          mono: true,
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: isBookmarked
                                      ? 'Remove Bookmark (S)'
                                      : 'Bookmark Question (S)',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _toggleBookmark(q),
                                  icon: Icon(
                                    isBookmarked
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_border_rounded,
                                    size: 20,
                                    color: isBookmarked ? AppColors.warning : muted,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Report / Suggest Fix',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _openFlagDialog(q),
                                  icon: Icon(Icons.flag_outlined, size: 19, color: muted),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // Question Stem Card (+ optional Zoomable Diagram)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    LatexText(
                                      q.stem,
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontSize: 16.5,
                                        height: 1.6,
                                      ),
                                    ),
                                    if (q.imageUrl != null && q.imageUrl!.trim().isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      _QuestionDiagramBox(
                                        imageUrl: q.imageUrl!.trim(),
                                        onZoom: () => _openImageZoom(q.imageUrl!.trim()),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Options with Strikethrough Elimination
                            ...List.generate(q.options.length, (i) {
                              final letter = String.fromCharCode(65 + i);
                              final isSelected = selected == i;
                              final isCorrect = i == q.correctIndex;
                              final isEliminated = eliminated.contains(i) && !isSelected;
                              final showReveal = _submitted ||
                                  (_studyMode &&
                                      (selected != null || _revealedInStudy.contains(q.id)));

                              Color bg = AppColors.surfaceOf(context);
                              Color border = theme.dividerColor;
                              Color badgeBg = AppColors.canvasOf(context);
                              Color badgeFg = theme.colorScheme.onSurface;

                              if (showReveal) {
                                if (isCorrect) {
                                  bg = AppColors.softBgOf(context, AppColors.success);
                                  border = AppColors.success;
                                  badgeBg = AppColors.success;
                                  badgeFg = Colors.white;
                                } else if (isSelected && !isCorrect) {
                                  bg = AppColors.softBgOf(context, AppColors.danger);
                                  border = AppColors.danger;
                                  badgeBg = AppColors.danger;
                                  badgeFg = Colors.white;
                                }
                              } else if (isSelected) {
                                bg = AppColors.softBgOf(context, accent);
                                border = accent;
                                badgeBg = accent;
                                badgeFg = isDark ? AppColors.darkCanvas : Colors.white;
                              }

                              final optTextStyle = theme.textTheme.bodyMedium?.copyWith(
                                decoration:
                                    isEliminated && !showReveal ? TextDecoration.lineThrough : null,
                                color: isEliminated && !showReveal
                                    ? muted.withValues(alpha: 0.65)
                                    : theme.colorScheme.onSurface,
                              );

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 9),
                                child: GestureDetector(
                                  onSecondaryTap: showReveal
                                      ? null
                                      : () => _toggleEliminate(q.id, i),
                                  child: Material(
                                    color: bg,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(11),
                                      side: BorderSide(
                                        color: border,
                                        width: isSelected || (showReveal && isCorrect) ? 1.5 : 1,
                                      ),
                                    ),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(11),
                                      onTap: showReveal ? null : () => _toggleOption(i),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 28,
                                              height: 28,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: badgeBg,
                                                borderRadius: BorderRadius.circular(7),
                                                border: Border.all(
                                                  color: isSelected || (showReveal && isCorrect)
                                                      ? Colors.transparent
                                                      : border,
                                                ),
                                              ),
                                              child: Text(
                                                letter,
                                                style: AppColors.mono(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: isEliminated && !showReveal
                                                      ? muted
                                                      : badgeFg,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 13),
                                            Expanded(
                                              child: Opacity(
                                                opacity: isEliminated && !showReveal ? 0.55 : 1.0,
                                                child: LatexText(q.options[i], style: optTextStyle),
                                              ),
                                            ),
                                            if (!showReveal)
                                              IconButton(
                                                tooltip: isEliminated
                                                    ? 'Restore option'
                                                    : 'Cross out option (right-click)',
                                                visualDensity: VisualDensity.compact,
                                                constraints: const BoxConstraints(
                                                  minWidth: 30,
                                                  minHeight: 30,
                                                ),
                                                padding: EdgeInsets.zero,
                                                onPressed: () => _toggleEliminate(q.id, i),
                                                icon: Icon(
                                                  isEliminated
                                                      ? Icons.undo_rounded
                                                      : Icons.strikethrough_s_rounded,
                                                  size: 16,
                                                  color: isEliminated
                                                      ? accent
                                                      : muted.withValues(alpha: 0.65),
                                                ),
                                              ),
                                            if (showReveal && isCorrect)
                                              const Icon(
                                                Icons.check_circle,
                                                color: AppColors.success,
                                                size: 20,
                                              ),
                                            if (showReveal && isSelected && !isCorrect)
                                              const Icon(
                                                Icons.cancel,
                                                color: AppColors.danger,
                                                size: 20,
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),

                            // Study Mode: instant "Reveal Answer" button before guessing
                            if (!_submitted &&
                                _studyMode &&
                                selected == null &&
                                !_revealedInStudy.contains(q.id)) ...[
                              const SizedBox(height: 4),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: OutlinedButton.icon(
                                  onPressed: () => setState(() => _revealedInStudy.add(q.id)),
                                  icon: const Icon(Icons.visibility_outlined, size: 17),
                                  label: const Text('Reveal Answer & Explanation'),
                                ),
                              ),
                            ],

                            // High-Yield Explanation after Submit or instant reveal in Study Mode
                            if (_submitted ||
                                (_studyMode &&
                                    (selected != null || _revealedInStudy.contains(q.id)))) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.softBgOf(context, accent),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.softBorderOf(context, accent),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.lightbulb_outline, size: 17, color: accent),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Explanation',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                            color: accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    LatexText(q.explanation),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),

                            // Navigation Controls
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _currentIndex > 0
                                      ? () => _jumpToQuestion(_currentIndex - 1)
                                      : null,
                                  icon: const Icon(Icons.chevron_left, size: 18),
                                  label: const Text('Previous'),
                                ),
                                const SizedBox(width: 8),
                                if (!_submitted)
                                  OutlinedButton.icon(
                                    onPressed: _toggleReview,
                                    icon: Icon(
                                      _markedForReview.contains(q.id)
                                          ? Icons.flag_rounded
                                          : Icons.outlined_flag_rounded,
                                      size: 17,
                                      color: _markedForReview.contains(q.id)
                                          ? AppColors.warning
                                          : null,
                                    ),
                                    label: Text(
                                      _markedForReview.contains(q.id) ? 'Marked' : 'Review',
                                    ),
                                  ),
                                const Spacer(),
                                if (_currentIndex < _questions.length - 1)
                                  FilledButton.icon(
                                    onPressed: () => _jumpToQuestion(_currentIndex + 1),
                                    icon: const Icon(Icons.chevron_right, size: 18),
                                    label: const Text('Next'),
                                  )
                                else if (!_submitted)
                                  FilledButton.icon(
                                    onPressed: _confirmSubmit,
                                    icon: const Icon(Icons.check_circle_outline, size: 17),
                                    label: const Text('Finish & Submit'),
                                  )
                                else
                                  FilledButton.icon(
                                    onPressed: () => context.pop(),
                                    icon: const Icon(Icons.done_all_rounded, size: 17),
                                    label: const Text('Done Reviewing'),
                                  ),
                              ],
                            ),

                            if (isWide) ...[
                              const SizedBox(height: 18),
                              Text(
                                _studyMode
                                    ? 'Shortcuts · A–D or 1–4 select · ← → navigate · M mark · S bookmark · Right-click cross out'
                                    : 'Shortcuts · A–D or 1–4 select · ← → navigate · M mark · S bookmark · P pause · Right-click cross out',
                                textAlign: TextAlign.center,
                                style: AppColors.mono(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: muted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );

                    final palette = _QuestionPalette(
                      questions: _questions,
                      currentIndex: _currentIndex,
                      selectedAnswers: _selectedAnswers,
                      markedForReview: _markedForReview,
                      submitted: _submitted,
                      selectedSubject: _paletteSubject,
                      statusFilter: _paletteFilter,
                      onSubjectChanged: (sub) => setState(() => _paletteSubject = sub),
                      onFilterChanged: (f) => setState(() => _paletteFilter = f),
                      onSelect: _jumpToQuestion,
                    );

                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: questionPane),
                          SizedBox(width: 304, child: palette),
                        ],
                      );
                    }

                    // Mobile: sleek status bar + expandable Navigator sheet
                    return Column(
                      children: [
                        Expanded(child: questionPane),
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceOf(context),
                            border: Border(top: BorderSide(color: theme.dividerColor)),
                          ),
                          child: SafeArea(
                            top: false,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _submitted
                                          ? 'Q${_currentIndex + 1}/${_questions.length} · ✓ ${results!.correct} · ✗ ${results.wrong}'
                                          : '${_selectedAnswers.length}/${_questions.length} answered · ${_markedForReview.length} marked',
                                      style: AppColors.mono(fontSize: 12, color: muted),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    onPressed: _openMobileNavigator,
                                    icon: const Icon(Icons.grid_view_rounded, size: 16),
                                    label: const Text('Navigator'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),

                // Calm Pause Overlay (hides question stem while timer is frozen)
                if (_paused && !_submitted)
                  Positioned.fill(
                    child: Container(
                      color: theme.scaffoldBackgroundColor.withValues(alpha: 0.96),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 380),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(26),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppColors.softBgOf(context, accent),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppColors.softBorderOf(context, accent),
                                    ),
                                  ),
                                  child: Icon(Icons.pause_rounded, color: accent, size: 26),
                                ),
                                const SizedBox(height: 14),
                                Text('Exam Paused', style: theme.textTheme.headlineSmall),
                                const SizedBox(height: 6),
                                Text(
                                  'Timer frozen at ${_formatTime(_secondsLeft)} · ${_selectedAnswers.length}/${_questions.length} answered.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: _togglePause,
                                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                    label: const Text('Resume Exam'),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: _saveAndExit,
                                    icon: const Icon(Icons.bookmark_added_outlined, size: 16),
                                    label: const Text('Save & Exit for Later'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestionDiagramBox extends StatelessWidget {
  final String imageUrl;
  final VoidCallback onZoom;

  const _QuestionDiagramBox({
    required this.imageUrl,
    required this.onZoom,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppColors.mutedOf(context);

    return GestureDetector(
      onTap: onZoom,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.canvasOf(context),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, progress) {
                    if (progress == null) return child;
                    return const SizedBox(
                      height: 140,
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    );
                  },
                  errorBuilder: (_, __, ___) => Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.broken_image_outlined, size: 18, color: muted),
                        const SizedBox(width: 8),
                        Text('Figure could not load offline.', style: TextStyle(color: muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: theme.dividerColor)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Icon(Icons.zoom_in_rounded, size: 14, color: muted),
                    const SizedBox(width: 4),
                    Text('Tap to zoom', style: TextStyle(fontSize: 11.5, color: muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultSummaryCard extends StatelessWidget {
  final ({
    int correct,
    int wrong,
    int skipped,
    double score,
    Map<String, ({int correct, int total})> bySubject,
  }) results;
  final int total;
  final double negativeMark;
  final int elapsedSeconds;
  final VoidCallback? onReviewWrongOnly;
  final VoidCallback? onPracticeMistakes;

  const _ResultSummaryCard({
    required this.results,
    required this.total,
    required this.negativeMark,
    required this.elapsedSeconds,
    this.onReviewWrongOnly,
    this.onPracticeMistakes,
  });

  String _formatDuration(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    if (m == 0) return '${s}s';
    return '${m}m ${s}s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppColors.accentOf(context);
    final muted = AppColors.mutedOf(context);
    final accPct = total == 0 ? 0 : ((results.correct / total) * 100).round();
    final projected200 =
        total == 0 ? 0 : ((results.score / total) * 200).clamp(0, 200).round();
    final negDeducted = results.wrong * negativeMark;
    final avgSec = total == 0 ? 0 : (elapsedSeconds / total).round();

    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 14,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Score: ${results.score.toStringAsFixed(2)} / $total',
                      style: AppColors.mono(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Projected CEE: $projected200 / 200  ·  $accPct% accuracy',
                      style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StudioTagPill(
                      label: '✓ ${results.correct}',
                      tone: StudioTagTone.success,
                      mono: true,
                    ),
                    StudioTagPill(
                      label: negDeducted > 0
                          ? '✗ ${results.wrong} (−${negDeducted.toStringAsFixed(2)})'
                          : '✗ ${results.wrong}',
                      tone: StudioTagTone.danger,
                      mono: true,
                    ),
                    StudioTagPill(
                      label: '— ${results.skipped}',
                      tone: StudioTagTone.neutral,
                      mono: true,
                    ),
                    if (elapsedSeconds > 0)
                      StudioTagPill(
                        icon: Icons.timer_outlined,
                        label: '${_formatDuration(elapsedSeconds)} (~${avgSec}s/Q)',
                        tone: avgSec > 60 ? StudioTagTone.warning : StudioTagTone.neutral,
                        mono: true,
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: theme.dividerColor),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: results.bySubject.entries.map((e) {
                final subPct = e.value.total == 0
                    ? 0.0
                    : (e.value.correct / e.value.total).clamp(0.0, 1.0);
                final barColor = subPct >= 0.75
                    ? AppColors.success
                    : subPct >= 0.5
                        ? accent
                        : AppColors.warning;
                return Container(
                  width: 144,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.canvasOf(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              e.key,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${e.value.correct}/${e.value.total}',
                            style: AppColors.mono(fontSize: 11.5, color: muted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      LinearProgressIndicator(
                        value: subPct,
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(2),
                        backgroundColor: theme.dividerColor,
                        color: barColor,
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            if (onPracticeMistakes != null || onReviewWrongOnly != null) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (onReviewWrongOnly != null)
                    OutlinedButton.icon(
                      onPressed: onReviewWrongOnly,
                      icon: const Icon(Icons.filter_list_rounded, size: 16),
                      label: const Text('Review Wrong Only'),
                    ),
                  if (onPracticeMistakes != null)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                      onPressed: onPracticeMistakes,
                      icon: const Icon(Icons.replay_rounded, size: 17),
                      label: Text(
                        'Practice ${results.wrong} Wrong Question${results.wrong == 1 ? '' : 's'}',
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuestionPalette extends StatelessWidget {
  final List<Question> questions;
  final int currentIndex;
  final Map<int, int> selectedAnswers;
  final Set<int> markedForReview;
  final bool submitted;
  final String? selectedSubject;
  final _PaletteStatusFilter statusFilter;
  final ValueChanged<String?> onSubjectChanged;
  final ValueChanged<_PaletteStatusFilter> onFilterChanged;
  final ValueChanged<int> onSelect;
  final bool inSheet;

  const _QuestionPalette({
    required this.questions,
    required this.currentIndex,
    required this.selectedAnswers,
    required this.markedForReview,
    required this.submitted,
    required this.selectedSubject,
    required this.statusFilter,
    required this.onSubjectChanged,
    required this.onFilterChanged,
    required this.onSelect,
    this.inSheet = false,
  });

  static String _shortSub(String s) => switch (s) {
        'Physics' => 'Phy',
        'Chemistry' => 'Chem',
        'Botany' => 'Bot',
        'Zoology' => 'Zoo',
        _ => s,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = AppColors.accentOf(context);
    final muted = AppColors.mutedOf(context);

    final subjects = <String>[];
    for (final q in questions) {
      if (!subjects.contains(q.subjectName)) subjects.add(q.subjectName);
    }

    final visibleIndices = <int>[];
    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      if (selectedSubject != null && q.subjectName != selectedSubject) continue;
      final sel = selectedAnswers[q.id];
      final ok = switch (statusFilter) {
        _PaletteStatusFilter.all => true,
        _PaletteStatusFilter.unanswered => sel == null,
        _PaletteStatusFilter.marked => markedForReview.contains(q.id),
        _PaletteStatusFilter.wrong => sel != null && sel != q.correctIndex,
        _PaletteStatusFilter.skipped => sel == null,
        _PaletteStatusFilter.correct => sel != null && sel == q.correctIndex,
      };
      if (ok) visibleIndices.add(i);
    }

    final filterOptions = submitted
        ? const [
            (_PaletteStatusFilter.all, 'All'),
            (_PaletteStatusFilter.wrong, 'Wrong'),
            (_PaletteStatusFilter.skipped, 'Skipped'),
            (_PaletteStatusFilter.correct, 'Correct'),
          ]
        : const [
            (_PaletteStatusFilter.all, 'All'),
            (_PaletteStatusFilter.unanswered, 'Unanswered'),
            (_PaletteStatusFilter.marked, 'Marked'),
          ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        border: inSheet
            ? null
            : Border(left: BorderSide(color: theme.dividerColor)),
      ),
      padding: EdgeInsets.fromLTRB(16, inSheet ? 4 : 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Question Navigator',
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 13.5),
              ),
              const Spacer(),
              Text(
                '${selectedAnswers.length}/${questions.length}',
                style: AppColors.mono(fontSize: 12, color: muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: submitted
                ? [
                    const _LegendDot(color: AppColors.success, label: 'Correct'),
                    const _LegendDot(color: AppColors.danger, label: 'Wrong'),
                    _LegendDot(color: theme.dividerColor, label: 'Skipped'),
                  ]
                : [
                    _LegendDot(color: accent, label: 'Answered'),
                    const _LegendDot(color: AppColors.warning, label: 'Marked'),
                    _LegendDot(color: theme.dividerColor, label: 'Unvisited'),
                  ],
          ),
          if (subjects.length > 1) ...[
            const SizedBox(height: 12),
            StudioFilterBar<String?>(
              items: [
                (null, 'All'),
                for (final s in subjects) (s, _shortSub(s)),
              ],
              selected: selectedSubject,
              onSelected: onSubjectChanged,
            ),
          ],
          const SizedBox(height: 8),
          StudioFilterBar<_PaletteStatusFilter>(
            items: filterOptions,
            selected: statusFilter,
            onSelected: onFilterChanged,
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: theme.dividerColor),
          const SizedBox(height: 12),
          Expanded(
            child: visibleIndices.isEmpty
                ? Center(
                    child: Text(
                      'No questions in this filter.',
                      style: theme.textTheme.bodySmall,
                    ),
                  )
                : SingleChildScrollView(
                    child: Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final i in visibleIndices)
                          Builder(
                            builder: (context) {
                              final q = questions[i];
                              final sel = selectedAnswers[q.id];
                              Color bg = AppColors.canvasOf(context);
                              Color fg = theme.colorScheme.onSurface;
                              Color tileBorder = theme.dividerColor;

                              if (submitted && sel != null) {
                                bg = sel == q.correctIndex
                                    ? AppColors.success
                                    : AppColors.danger;
                                fg = Colors.white;
                                tileBorder = bg;
                              } else if (!submitted && markedForReview.contains(q.id)) {
                                bg = AppColors.softBgOf(context, AppColors.warning);
                                fg = AppColors.warning;
                                tileBorder = AppColors.softBorderOf(context, AppColors.warning);
                              } else if (sel != null) {
                                bg = accent;
                                fg = isDark ? AppColors.darkCanvas : Colors.white;
                                tileBorder = accent;
                              }

                              final isCurrent = i == currentIndex;
                              return InkWell(
                                onTap: () => onSelect(i),
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: bg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isCurrent
                                          ? theme.colorScheme.onSurface
                                          : tileBorder,
                                      width: isCurrent ? 2 : 1,
                                    ),
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: AppColors.mono(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: fg,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: AppColors.mutedOf(context)),
        ),
      ],
    );
  }
}
