import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app.dart';
import '../../core/models.dart';
import '../../core/repository.dart';
import '../../core/widgets/latex_text.dart';
import '../flagging/flag_question_dialog.dart';

class ExamSimulatorScreen extends ConsumerStatefulWidget {
  final int? examSetId;
  final CustomMockConfig? customConfig;
  final bool studyMode;

  const ExamSimulatorScreen({
    super.key,
    this.examSetId,
    this.customConfig,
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
  bool _submitted = false;
  bool _studyMode = false;
  int _secondsLeft = 15 * 60;
  double _negativeMark = 0.25;
  String _examTitle = 'CEE Practice Exam';
  Timer? _timer;
  final FocusNode _keyboardFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _studyMode = widget.studyMode || (widget.customConfig?.studyMode ?? false);
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    final repo = ref.read(ceeRepositoryProvider);
    final List<Question> questions;
    int durationMin = 15;
    double negMark = 0.25;
    String title = 'CEE Practice Exam';

    if (widget.customConfig != null) {
      final cfg = widget.customConfig!;
      questions = await repo.buildCustomMockQuestions(cfg);
      durationMin = cfg.durationMinutes;
      negMark = cfg.negativeMark;
      title = cfg.title;
    } else {
      final setId = widget.examSetId ?? 1;
      questions = await repo.fetchQuestionsForSet(setId);
      final sets = await repo.fetchExamSets();
      final match = sets.where((s) => s.id == setId).firstOrNull;
      title = match?.title ?? 'CEE Exam Set #$setId';
      durationMin = match?.durationMinutes ?? (questions.length >= 100 ? 180 : 15);
      negMark = match?.negativeMark ?? 0.25;
    }

    if (!mounted) return;
    setState(() {
      _questions = questions;
      _loading = false;
      _secondsLeft = durationMin * 60;
      _negativeMark = negMark;
      _examTitle = title;
    });
    if (questions.isNotEmpty && !_studyMode) _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) {
        t.cancel();
        _finalizeSubmit();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _confirmSubmit() async {
    if (_submitted) return;
    final unanswered = _questions.length - _selectedAnswers.length;
    final marked = _markedForReview.length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Submit Exam?'),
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
            child: const Text('Submit & Score'),
          ),
        ],
      ),
    );
    if (confirmed == true) _finalizeSubmit();
  }

  void _finalizeSubmit() {
    if (_submitted) return;
    _timer?.cancel();
    ref.read(ceeRepositoryProvider).recordAttempt(
          examTitle: _examTitle,
          examSetId: widget.examSetId,
          questions: _questions,
          selectedByQuestionId: _selectedAnswers,
          negativeMark: _negativeMark,
        );
    ref.read(roiRefreshTickProvider.notifier).state++;
    setState(() => _submitted = true);
  }

  Future<bool> _confirmExit() async {
    if (_submitted || _selectedAnswers.isEmpty) return true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave Exam?'),
        content: const Text(
          'Your current attempt has not been submitted yet. Leaving now will discard your answers.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Stay'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Discard & Leave'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  void _toggleOption(int optionIndex) {
    if (_submitted || _questions.isEmpty) return;
    final q = _questions[_currentIndex];
    if (_studyMode && _selectedAnswers.containsKey(q.id)) return;
    setState(() {
      if (_selectedAnswers[q.id] == optionIndex) {
        _selectedAnswers.remove(q.id);
      } else {
        _selectedAnswers[q.id] = optionIndex;
      }
    });
  }

  void _toggleReview() {
    if (_submitted || _questions.isEmpty) return;
    final q = _questions[_currentIndex];
    setState(() {
      if (_markedForReview.contains(q.id)) {
        _markedForReview.remove(q.id);
      } else {
        _markedForReview.add(q.id);
      }
    });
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

    final q = _questions[_currentIndex];
    final selected = _selectedAnswers[q.id];
    final results = _submitted ? _computeResults() : null;
    final isTimeLow = !_submitted && _secondsLeft <= 120;
    final progress = _selectedAnswers.length / _questions.length;

    return PopScope(
      canPop: _submitted || _selectedAnswers.isEmpty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await _confirmExit();
        if (ok && context.mounted) context.pop();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
            if (_currentIndex > 0) setState(() => _currentIndex--);
          },
          const SingleActivator(LogicalKeyboardKey.arrowRight): () {
            if (_currentIndex < _questions.length - 1) {
              setState(() => _currentIndex++);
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
                    'Q${_currentIndex + 1} / ${_questions.length}  •  ${q.subjectName}',
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    _examTitle,
                    style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(2.5),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 2.5,
                  backgroundColor: Theme.of(context).dividerColor,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.primaryDark
                      : AppColors.primary,
                ),
              ),
              actions: [
                if (!_submitted && _studyMode)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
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
                          final isDark = Theme.of(context).brightness == Brightness.dark;
                          final accent = isDark ? AppColors.primaryDark : AppColors.primary;
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.primaryDark.withValues(alpha: 0.14)
                                  : AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.primaryDark.withValues(alpha: 0.35)
                                    : AppColors.primaryBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.menu_book_rounded, size: 14, color: accent),
                                const SizedBox(width: 6),
                                Text(
                                  answered == 0
                                      ? 'Study Mode • Untimed'
                                      : 'Study • $right/$answered right',
                                  style: AppColors.mono(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                    color: accent,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                if (!_submitted && !_studyMode)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Center(
                      child: Builder(
                        builder: (context) {
                          final isDark = Theme.of(context).brightness == Brightness.dark;
                          final fg = isTimeLow
                              ? AppColors.danger
                              : (isDark ? AppColors.darkInk : AppColors.ink);
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: isTimeLow
                                  ? AppColors.dangerSoft
                                  : (isDark ? AppColors.darkCanvas : AppColors.canvas),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isTimeLow
                                    ? AppColors.danger
                                    : Theme.of(context).dividerColor,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.timer_outlined, size: 15, color: fg),
                                const SizedBox(width: 6),
                                Text(
                                  _formatTime(_secondsLeft),
                                  style: AppColors.mono(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: fg,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                if (!_submitted)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: FilledButton(
                      onPressed: _confirmSubmit,
                      child: Text(_studyMode ? 'Finish' : 'Submit'),
                    ),
                  ),
              ],
            ),
            body: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 920;

                final questionPane = Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
                      children: [
                        if (_submitted && results != null)
                          _ResultSummaryCard(
                            results: results,
                            total: _questions.length,
                            negativeMark: _negativeMark,
                            onPracticeMistakes:
                                results.wrong > 0 ? _practiceWrongQuestions : null,
                          ),
                        // Question metadata & community report
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _TagPill(
                                    label: q.sourceType.label,
                                    bg: q.sourceType == QuestionSourceType.predicted
                                        ? AppColors.warningSoft
                                        : AppColors.primarySoft,
                                    fg: q.sourceType == QuestionSourceType.predicted
                                        ? AppColors.warning
                                        : AppColors.primary,
                                  ),
                                  if (q.paperBadgeLabel != null)
                                    _TagPill(
                                      label: q.paperBadgeLabel!,
                                      bg: Theme.of(context).brightness == Brightness.dark
                                          ? AppColors.darkSurface
                                          : AppColors.canvas,
                                      fg: Theme.of(context).brightness == Brightness.dark
                                          ? AppColors.darkInk
                                          : AppColors.ink,
                                    ),
                                  _TagPill(
                                    label: q.styleDisplayLabel,
                                    bg: Theme.of(context).brightness == Brightness.dark
                                        ? AppColors.darkCanvas
                                        : AppColors.canvas,
                                    fg: AppColors.muted,
                                  ),
                                  _TagPill(
                                    label: q.chapterName,
                                    bg: Theme.of(context).brightness == Brightness.dark
                                        ? AppColors.darkCanvas
                                        : AppColors.canvas,
                                    fg: AppColors.muted,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: ref.read(ceeRepositoryProvider).isBookmarked(q.id)
                                  ? 'Remove Bookmark (S)'
                                  : 'Bookmark Question (S)',
                              onPressed: () => _toggleBookmark(q),
                              icon: Icon(
                                ref.read(ceeRepositoryProvider).isBookmarked(q.id)
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                color: ref.read(ceeRepositoryProvider).isBookmarked(q.id)
                                    ? AppColors.warning
                                    : AppColors.muted,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => _openFlagDialog(q),
                              icon: const Icon(Icons.flag_outlined, size: 16),
                              label: const Text('Report'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Question Stem Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(22),
                            child: LatexText(
                              q.stem,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontSize: 17, height: 1.6),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Options
                        ...List.generate(q.options.length, (i) {
                          final letter = String.fromCharCode(65 + i);
                          final isSelected = selected == i;
                          final isCorrect = i == q.correctIndex;
                          final showReveal = _submitted ||
                              (_studyMode &&
                                  (selected != null || _revealedInStudy.contains(q.id)));

                          final isDark = Theme.of(context).brightness == Brightness.dark;
                          Color bg = isDark ? AppColors.darkSurface : AppColors.surface;
                          Color border = isDark ? AppColors.darkBorder : AppColors.border;
                          Color badgeBg = isDark ? AppColors.darkCanvas : AppColors.canvas;
                          Color badgeFg = isDark ? AppColors.darkInk : AppColors.ink;

                          if (showReveal) {
                            if (isCorrect) {
                              bg = isDark
                                  ? AppColors.success.withValues(alpha: 0.22)
                                  : AppColors.successSoft.withValues(alpha: 0.6);
                              border = AppColors.success;
                              badgeBg = AppColors.success;
                              badgeFg = Colors.white;
                            } else if (isSelected && !isCorrect) {
                              bg = isDark
                                  ? AppColors.danger.withValues(alpha: 0.22)
                                  : AppColors.dangerSoft.withValues(alpha: 0.6);
                              border = AppColors.danger;
                              badgeBg = AppColors.danger;
                              badgeFg = Colors.white;
                            }
                          } else if (isSelected) {
                            bg = isDark
                                ? AppColors.primaryDark.withValues(alpha: 0.22)
                                : AppColors.primarySoft.withValues(alpha: 0.45);
                            border = isDark ? AppColors.primaryDark : AppColors.primary;
                            badgeBg = isDark ? AppColors.primaryDark : AppColors.primary;
                            badgeFg = isDark ? AppColors.darkCanvas : Colors.white;
                          }

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: bg,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: border, width: isSelected ? 1.5 : 1),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: showReveal ? null : () => _toggleOption(i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                                            color: badgeFg,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(child: LatexText(q.options[i])),
                                      if (showReveal && isCorrect)
                                        const Icon(Icons.check_circle, color: AppColors.success, size: 20),
                                      if (showReveal && isSelected && !isCorrect)
                                        const Icon(Icons.cancel, color: AppColors.danger, size: 20),
                                    ],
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
                          Builder(
                            builder: (context) {
                              final isDark = Theme.of(context).brightness == Brightness.dark;
                              final accent = isDark ? AppColors.primaryDark : AppColors.primary;
                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.primaryDark.withValues(alpha: 0.12)
                                      : AppColors.primarySoft.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.primaryDark.withValues(alpha: 0.32)
                                        : AppColors.primaryBorder,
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
                              );
                            },
                          ),
                        ],
                        const SizedBox(height: 20),

                        // Navigation Controls
                        Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: _currentIndex > 0
                                  ? () => setState(() => _currentIndex--)
                                  : null,
                              icon: const Icon(Icons.chevron_left),
                              label: const Text('Previous'),
                            ),
                            const SizedBox(width: 8),
                            if (!_submitted)
                              OutlinedButton.icon(
                                onPressed: _toggleReview,
                                icon: Icon(
                                  _markedForReview.contains(q.id)
                                      ? Icons.bookmark
                                      : Icons.bookmark_border,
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
                                onPressed: () => setState(() => _currentIndex++),
                                icon: const Icon(Icons.chevron_right),
                                label: const Text('Next'),
                              )
                            else if (!_submitted)
                              FilledButton.icon(
                                onPressed: _confirmSubmit,
                                icon: const Icon(Icons.check_circle_outline, size: 18),
                                label: const Text('Finish & Submit'),
                              )
                            else
                              FilledButton.icon(
                                onPressed: () => context.pop(),
                                icon: const Icon(Icons.done_all_rounded, size: 18),
                                label: const Text('Done Reviewing'),
                              ),
                          ],
                        ),
                        if (isWide) ...[
                          const SizedBox(height: 18),
                          Text(
                            'Shortcuts · A–D or 1–4 select · ← → navigate · M mark · S bookmark',
                            textAlign: TextAlign.center,
                            style: AppColors.mono(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? AppColors.darkMuted
                                  : AppColors.muted,
                            ),
                          ),
                        ],
                        if (isWide && !_submitted) ...[
                          const SizedBox(height: 14),
                          const Center(
                            child: Text(
                              'Shortcuts: A–D / 1–4 to answer  •  ← / → to navigate  •  M to mark for review',
                              style: TextStyle(fontSize: 12, color: AppColors.muted),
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
                  onSelect: (idx) => setState(() => _currentIndex = idx),
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: questionPane),
                      SizedBox(width: 280, child: palette),
                    ],
                  );
                }

                return Column(
                  children: [
                    Expanded(child: questionPane),
                    SizedBox(height: 108, child: palette),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const _TagPill({required this.label, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg),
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
  final VoidCallback? onPracticeMistakes;

  const _ResultSummaryCard({
    required this.results,
    required this.total,
    required this.negativeMark,
    this.onPracticeMistakes,
  });

  @override
  Widget build(BuildContext context) {
    final negLabel = negativeMark > 0 ? ' (-$negativeMark)' : '';
    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Score: ${results.score.toStringAsFixed(2)} / $total',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  '✓ ${results.correct}   ✗ ${results.wrong}$negLabel   — ${results.skipped}',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: results.bySubject.entries.map((e) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    '${e.key}: ${e.value.correct}/${e.value.total}',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                );
              }).toList(),
            ),
            if (onPracticeMistakes != null) ...[
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                ),
                onPressed: onPracticeMistakes,
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: Text('Practice ${results.wrong} Wrong Question${results.wrong == 1 ? '' : 's'}'),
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
  final ValueChanged<int> onSelect;

  const _QuestionPalette({
    required this.questions,
    required this.currentIndex,
    required this.selectedAnswers,
    required this.markedForReview,
    required this.submitted,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          left: BorderSide(color: AppColors.border),
          top: BorderSide(color: AppColors.border),
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: submitted
                ? const [
                    _LegendDot(color: AppColors.success, label: 'Correct'),
                    _LegendDot(color: AppColors.danger, label: 'Wrong'),
                    _LegendDot(color: AppColors.border, label: 'Skipped'),
                  ]
                : const [
                    _LegendDot(color: AppColors.primary, label: 'Answered'),
                    _LegendDot(color: AppColors.warning, label: 'Review'),
                    _LegendDot(color: AppColors.border, label: 'Unvisited'),
                  ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(questions.length, (i) {
                  final q = questions[i];
                  final sel = selectedAnswers[q.id];
                  Color bg = AppColors.canvas;
                  Color fg = AppColors.ink;

                  if (submitted && sel != null) {
                    bg = sel == q.correctIndex ? AppColors.success : AppColors.danger;
                    fg = Colors.white;
                  } else if (markedForReview.contains(q.id)) {
                    bg = AppColors.warningSoft;
                    fg = AppColors.warning;
                  } else if (sel != null) {
                    bg = AppColors.primary;
                    fg = Colors.white;
                  }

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
                        border: i == currentIndex
                            ? Border.all(color: AppColors.ink, width: 2)
                            : Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(fontWeight: FontWeight.w700, color: fg, fontSize: 13),
                      ),
                    ),
                  );
                }),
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
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
      ],
    );
  }
}
