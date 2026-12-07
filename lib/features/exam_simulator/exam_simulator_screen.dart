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
  final int examSetId;

  const ExamSimulatorScreen({super.key, required this.examSetId});

  @override
  ConsumerState<ExamSimulatorScreen> createState() => _ExamSimulatorScreenState();
}

class _ExamSimulatorScreenState extends ConsumerState<ExamSimulatorScreen> {
  List<Question> _questions = [];
  bool _loading = true;
  int _currentIndex = 0;
  final Map<int, int> _selectedAnswers = {};
  final Set<int> _markedForReview = {};
  bool _submitted = false;
  int _secondsLeft = 15 * 60;
  Timer? _timer;
  final FocusNode _keyboardFocus = FocusNode();

  static const double _negativeMark = 0.25;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    final questions = await ref
        .read(ceeRepositoryProvider)
        .fetchQuestionsForSet(widget.examSetId);
    if (!mounted) return;
    setState(() {
      _questions = questions;
      _loading = false;
      _secondsLeft = (questions.length >= 100 ? 180 : 15) * 60;
    });
    _startTimer();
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
    ref.read(ceeRepositoryProvider).recordLocalAnswers(_questions, _selectedAnswers);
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
            if (_currentIndex < _questions.length - 1) setState(() => _currentIndex++);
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
        },
        child: Focus(
          focusNode: _keyboardFocus,
          autofocus: true,
          child: Scaffold(
            appBar: AppBar(
              title: Text(
                'Q${_currentIndex + 1} / ${_questions.length}  •  ${q.subjectName}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: AppColors.border,
                  color: AppColors.primary,
                ),
              ),
              actions: [
                if (!_submitted)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isTimeLow ? AppColors.dangerSoft : AppColors.canvas,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isTimeLow ? AppColors.danger : AppColors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.timer_outlined,
                              size: 16,
                              color: isTimeLow ? AppColors.danger : AppColors.ink,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatTime(_secondsLeft),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: isTimeLow ? AppColors.danger : AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (!_submitted)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: FilledButton(
                      onPressed: _confirmSubmit,
                      child: const Text('Submit'),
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
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        if (_submitted && results != null)
                          _ResultSummaryCard(
                            results: results,
                            total: _questions.length,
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
                                  if (q.examYearBs != null)
                                    _TagPill(
                                      label: 'CEE ${q.examYearBs} BS',
                                      bg: AppColors.canvas,
                                      fg: AppColors.muted,
                                    ),
                                  _TagPill(
                                    label: q.chapterName,
                                    bg: AppColors.canvas,
                                    fg: AppColors.muted,
                                  ),
                                ],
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
                            padding: const EdgeInsets.all(20),
                            child: LatexText(
                              q.stem,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontSize: 16.5, height: 1.55),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Options
                        ...List.generate(q.options.length, (i) {
                          final letter = String.fromCharCode(65 + i);
                          final isSelected = selected == i;
                          final isCorrect = i == q.correctIndex;

                          Color bg = AppColors.surface;
                          Color border = AppColors.border;
                          Color badgeBg = AppColors.canvas;
                          Color badgeFg = AppColors.ink;

                          if (_submitted) {
                            if (isCorrect) {
                              bg = AppColors.successSoft.withValues(alpha: 0.6);
                              border = AppColors.success;
                              badgeBg = AppColors.success;
                              badgeFg = Colors.white;
                            } else if (isSelected && !isCorrect) {
                              bg = AppColors.dangerSoft.withValues(alpha: 0.6);
                              border = AppColors.danger;
                              badgeBg = AppColors.danger;
                              badgeFg = Colors.white;
                            }
                          } else if (isSelected) {
                            bg = AppColors.primarySoft.withValues(alpha: 0.45);
                            border = AppColors.primary;
                            badgeBg = AppColors.primary;
                            badgeFg = Colors.white;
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
                                onTap: _submitted ? null : () => _toggleOption(i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 14,
                                        backgroundColor: badgeBg,
                                        foregroundColor: badgeFg,
                                        child: Text(
                                          letter,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(child: LatexText(q.options[i])),
                                      if (_submitted && isCorrect)
                                        const Icon(Icons.check_circle, color: AppColors.success, size: 20),
                                      if (_submitted && isSelected && !isCorrect)
                                        const Icon(Icons.cancel, color: AppColors.danger, size: 20),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),

                        // High-Yield Explanation after Submit
                        if (_submitted) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.lightbulb_outline, size: 18, color: AppColors.primary),
                                    SizedBox(width: 6),
                                    Text(
                                      'High-Yield Explanation',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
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
                            FilledButton.icon(
                              onPressed: _currentIndex < _questions.length - 1
                                  ? () => setState(() => _currentIndex++)
                                  : null,
                              icon: const Icon(Icons.chevron_right),
                              label: const Text('Next'),
                            ),
                          ],
                        ),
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

  const _ResultSummaryCard({required this.results, required this.total});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Score: ${results.score.toStringAsFixed(2)} / $total',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const Spacer(),
                Text(
                  '✓ ${results.correct}   ✗ ${results.wrong} (-0.25)   — ${results.skipped}',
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
