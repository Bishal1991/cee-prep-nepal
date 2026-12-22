import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app.dart';
import '../../core/models.dart';
import '../../core/repository.dart';
import '../../core/widgets/latex_text.dart';
import '../../core/widgets/studio_ui.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  final VoidCallback? onStartDiagnostic;

  const HistoryScreen({super.key, this.onStartDiagnostic});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  static const _subjects = ['All', 'Physics', 'Chemistry', 'Botany', 'Zoology', 'MAT'];

  int _sectionIndex = 0; // 0 = Attempts, 1 = Mistakes, 2 = Bookmarks
  String _selectedSubject = 'All';
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _launchExplicitPractice(String title, List<Question> questions) {
    if (questions.isEmpty) return;
    final config = CustomMockConfig(
      title: title,
      questionCount: questions.length,
      durationMinutes: (questions.length * 1.2).ceil().clamp(5, 90),
      negativeMark: 0.0,
      shuffle: false,
      studyMode: true,
      explicitQuestions: questions,
    );
    ref.read(activeCustomMockProvider.notifier).state = config;
    context.push('/exam/custom', extra: config);
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, $h:$m';
  }

  List<Question> _filterQuestions(List<Question> source) {
    final q = _searchQuery.toLowerCase();
    return source.where((item) {
      final subOk = _selectedSubject == 'All' || item.subjectName == _selectedSubject;
      if (!subOk) return false;
      if (q.isEmpty) return true;
      final note = ref.read(ceeRepositoryProvider).getBookmarkNote(item.id) ?? '';
      return item.stem.toLowerCase().contains(q) ||
          item.conceptName.toLowerCase().contains(q) ||
          item.chapterName.toLowerCase().contains(q) ||
          note.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _editBookmarkNote(Question q, String? currentNote) async {
    final ctrl = TextEditingController(text: currentNote ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return Dialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: theme.dividerColor),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    currentNote == null ? 'Add revision note' : 'Edit revision note',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${q.subjectName} · ${q.conceptName}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Personal mnemonic, formula, or exception note',
                      hintText: 'e.g., Remember: XeF4 has 2 axial lone pairs -> square planar',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (currentNote != null && currentNote.isNotEmpty)
                        TextButton(
                          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                          onPressed: () => Navigator.of(ctx).pop(''),
                          child: const Text('Clear note'),
                        ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    ctrl.dispose();
    if (result != null) {
      ref.read(ceeRepositoryProvider).setBookmarkNote(q.id, result);
      ref.read(roiRefreshTickProvider.notifier).state++;
    }
  }

  void _clearMistakeWithUndo(Question q) {
    final repo = ref.read(ceeRepositoryProvider);
    repo.clearMistake(q.id);
    ref.read(roiRefreshTickProvider.notifier).state++;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Marked as mastered and cleared from Mistake Bank.'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            repo.restoreMistake(q.id);
            ref.read(roiRefreshTickProvider.notifier).state++;
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final attempts = ref.watch(attemptHistoryProvider);
    final mistakesAsync = ref.watch(mistakeQuestionsProvider);
    final bookmarksAsync = ref.watch(bookmarkedQuestionsProvider);
    final bookmarkNotes = ref.watch(bookmarkNotesProvider);

    final mistakes = mistakesAsync.valueOrNull ?? const <Question>[];
    final bookmarks = bookmarksAsync.valueOrNull ?? const <Question>[];
    final filteredMistakes = _filterQuestions(mistakes);
    final filteredBookmarks = _filterQuestions(bookmarks);

    final theme = Theme.of(context);
    final muted = AppColors.mutedOf(context);

    return ListView(
      padding: StudioLayout.pagePaddingOf(context),
      children: [
        Text('Review', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 5),
        Text(
          'Re-practice wrong answers, add notes to bookmarks, and track your score trend.',
          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
        ),
        const SizedBox(height: 20),

        // Action Cards: Mistake Bank & Saved Bookmarks
        LayoutBuilder(
          builder: (context, c) {
            final isRow = c.maxWidth >= 620;
            final mistakeCard = _ReviewActionCard(
              icon: Icons.error_outline_rounded,
              accent: AppColors.danger,
              title: 'Mistake Bank',
              countLabel: '${mistakes.length} question${mistakes.length == 1 ? '' : 's'} to master',
              subtitle: 'Answered wrong in past tests. Cleared automatically when you solve them right.',
              buttonLabel: 'Practice Mistakes',
              onPressed: mistakes.isEmpty
                  ? null
                  : () => _launchExplicitPractice(
                        'Mistake Bank Review (${mistakes.length} Qs)',
                        mistakes,
                      ),
            );
            final bookmarkCard = _ReviewActionCard(
              icon: Icons.bookmark_rounded,
              accent: AppColors.warning,
              title: 'Saved Bookmarks',
              countLabel: '${bookmarks.length} bookmarked MCQ${bookmarks.length == 1 ? '' : 's'}',
              subtitle: 'High-yield traps or formulas you pinned with personal revision notes.',
              buttonLabel: 'Practice Bookmarks',
              onPressed: bookmarks.isEmpty
                  ? null
                  : () => _launchExplicitPractice(
                        'Bookmarked Questions (${bookmarks.length} Qs)',
                        bookmarks,
                      ),
            );

            if (isRow) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: mistakeCard),
                  const SizedBox(width: 12),
                  Expanded(child: bookmarkCard),
                ],
              );
            }
            return Column(
              children: [
                mistakeCard,
                const SizedBox(height: 12),
                bookmarkCard,
              ],
            );
          },
        ),
        const SizedBox(height: 20),

        // Score Trend Chart when 2+ attempts exist
        if (attempts.length >= 2) ...[
          _ScoreTrendCard(attempts: attempts.reversed.toList()),
          const SizedBox(height: 20),
        ],

        // Studio section switcher
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: StudioSegmentedControl<int>(
            segments: [
              StudioSegment(
                value: 0,
                icon: Icons.history_rounded,
                label: 'Attempts (${attempts.length})',
              ),
              StudioSegment(
                value: 1,
                icon: Icons.error_outline_rounded,
                label: 'Mistakes (${mistakes.length})',
              ),
              StudioSegment(
                value: 2,
                icon: Icons.bookmark_outline_rounded,
                label: 'Bookmarks (${bookmarks.length})',
              ),
            ],
            selected: _sectionIndex,
            onChanged: (v) => setState(() => _sectionIndex = v),
          ),
        ),
        const SizedBox(height: 14),

        if (_sectionIndex == 1 || _sectionIndex == 2) ...[
          StudioSearchField(
            controller: _searchCtrl,
            hintText: _sectionIndex == 1
                ? 'Search mistakes by keyword, chapter, or topic...'
                : 'Search bookmarks or personal notes...',
            onChanged: (v) => setState(() => _searchQuery = v.trim()),
          ),
          const SizedBox(height: 10),
          StudioFilterBar<String>(
            items: [for (final s in _subjects) (s, s)],
            selected: _selectedSubject,
            onSelected: (s) => setState(() => _selectedSubject = s),
          ),
          const SizedBox(height: 14),
        ],

        if (_sectionIndex == 0) ...[
          if (attempts.isEmpty)
            StudioEmptyState(
              icon: Icons.assignment_turned_in_outlined,
              title: 'No attempts yet',
              message: 'Complete any mock or custom drill to log your score and track progress over time.',
              actionLabel: widget.onStartDiagnostic != null ? 'Start Diagnostic' : null,
              onAction: widget.onStartDiagnostic,
            )
          else
            ...attempts.map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _AttemptCard(attempt: a, dateLabel: _formatDate(a.completedAt)),
                )),
        ] else if (_sectionIndex == 1) ...[
          if (mistakes.isEmpty)
            const StudioEmptyState(
              icon: Icons.check_circle_outline_rounded,
              title: 'Mistake bank is clean',
              message: 'Any question you miss in a test will appear here for focused re-practice.',
            )
          else if (filteredMistakes.isEmpty)
            StudioEmptyState(
              icon: Icons.filter_alt_off_outlined,
              title: 'No matching mistakes',
              message: 'Try clearing your search or subject filter.',
              actionLabel: 'Reset filters',
              onAction: () => setState(() {
                _selectedSubject = 'All';
                _searchCtrl.clear();
                _searchQuery = '';
              }),
            )
          else
            ...filteredMistakes.map((q) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _QuestionReviewTile(
                    question: q,
                    badgeLabel: 'Missed',
                    badgeTone: StudioTagTone.danger,
                    onMarkCleared: () => _clearMistakeWithUndo(q),
                  ),
                )),
        ] else ...[
          if (bookmarks.isEmpty)
            const StudioEmptyState(
              icon: Icons.bookmark_border_rounded,
              title: 'No bookmarked questions yet',
              message: 'Tap the bookmark icon (or press S) during any test to save tricky questions for revision.',
            )
          else if (filteredBookmarks.isEmpty)
            StudioEmptyState(
              icon: Icons.filter_alt_off_outlined,
              title: 'No matching bookmarks',
              message: 'Try clearing your search or subject filter.',
              actionLabel: 'Reset filters',
              onAction: () => setState(() {
                _selectedSubject = 'All';
                _searchCtrl.clear();
                _searchQuery = '';
              }),
            )
          else
            ...filteredBookmarks.map((q) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _QuestionReviewTile(
                    question: q,
                    badgeLabel: 'Bookmarked',
                    badgeTone: StudioTagTone.warning,
                    personalNote: bookmarkNotes[q.id],
                    onEditNote: () => _editBookmarkNote(q, bookmarkNotes[q.id]),
                    onRemoveBookmark: () {
                      ref.read(ceeRepositoryProvider).toggleBookmark(q.id);
                      ref.read(roiRefreshTickProvider.notifier).state++;
                    },
                  ),
                )),
        ],
      ],
    );
  }
}

class _ReviewActionCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String countLabel;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback? onPressed;

  const _ReviewActionCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.countLabel,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.softBgOf(context, accent),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.softBorderOf(context, accent)),
                  ),
                  child: Icon(icon, color: accent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        countLabel,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
              ),
              onPressed: onPressed,
              icon: const Icon(Icons.play_arrow_rounded, size: 18),
              label: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreTrendCard extends StatelessWidget {
  final List<AttemptRecord> attempts; // oldest -> newest

  const _ScoreTrendCard({required this.attempts});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppColors.accentOf(context);
    final muted = AppColors.mutedOf(context);
    final spots = List.generate(attempts.length, (i) {
      return FlSpot(i.toDouble(), attempts[i].accuracyPercent.clamp(0, 100));
    });

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Accuracy Trend (%)',
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 160,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: 100,
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      tooltipRoundedRadius: 8,
                      getTooltipColor: (_) => AppColors.ink,
                      getTooltipItems: (spots) => spots.map((s) {
                        final idx = s.x.toInt();
                        final a = attempts[idx];
                        return LineTooltipItem(
                          'Attempt #${idx + 1}\n',
                          const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                          children: [
                            TextSpan(
                              text: '${s.y.round()}% accuracy',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: '\nScore ${a.score.toStringAsFixed(2)} / ${a.totalQuestions}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: theme.dividerColor,
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        getTitlesWidget: (val, _) => Text(
                          '${val.toInt()}',
                          style: TextStyle(fontSize: 10.5, color: muted),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        getTitlesWidget: (val, _) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= attempts.length) return const SizedBox();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '#${idx + 1}',
                              style: TextStyle(fontSize: 11, color: muted),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: accent,
                      barWidth: 2.8,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: accent.withValues(alpha: 0.12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttemptCard extends StatelessWidget {
  final AttemptRecord attempt;
  final String dateLabel;

  const _AttemptCard({required this.attempt, required this.dateLabel});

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
    final accPct = attempt.accuracyPercent.round();
    final negLost = attempt.negativeMarksDeducted;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    attempt.examTitle,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.softBgOf(context, accent),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.softBorderOf(context, accent)),
                  ),
                  child: Text(
                    '${attempt.score.toStringAsFixed(2)} / ${attempt.totalQuestions}',
                    style: AppColors.mono(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '$dateLabel  ·  $accPct% accuracy  ·  ✓ ${attempt.correct}  ✗ ${attempt.wrong}  — ${attempt.skipped}'
              '${negLost > 0 ? '  ·  −${negLost.toStringAsFixed(2)} neg' : ''}'
              '${attempt.durationSeconds > 0 ? '  ·  ${_formatDuration(attempt.durationSeconds)}' : ''}',
              style: theme.textTheme.bodySmall,
            ),
            if (attempt.subjectScores.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: attempt.subjectScores.entries.map((e) {
                  return StudioTagPill(
                    label: '${e.key}: ${e.value.correct}/${e.value.total}',
                    tone: StudioTagTone.neutral,
                    mono: true,
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuestionReviewTile extends StatelessWidget {
  final Question question;
  final String badgeLabel;
  final StudioTagTone badgeTone;
  final String? personalNote;
  final VoidCallback? onEditNote;
  final VoidCallback? onRemoveBookmark;
  final VoidCallback? onMarkCleared;

  const _QuestionReviewTile({
    required this.question,
    required this.badgeLabel,
    required this.badgeTone,
    this.personalNote,
    this.onEditNote,
    this.onRemoveBookmark,
    this.onMarkCleared,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppColors.mutedOf(context);
    final accent = AppColors.accentOf(context);
    final answerLetter = String.fromCharCode(65 + question.correctIndex);

    return Card(
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: const Border(),
        title: LatexText(
          question.stem,
          style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            spacing: 7,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StudioTagPill(label: badgeLabel, tone: badgeTone),
              if (personalNote != null && personalNote!.isNotEmpty)
                const StudioTagPill(
                  icon: Icons.sticky_note_2_outlined,
                  label: 'Has note',
                  tone: StudioTagTone.primary,
                ),
              Text(
                '${question.subjectName} · ${question.conceptName}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onMarkCleared != null)
              IconButton(
                tooltip: 'Mark mastered & clear',
                icon: Icon(Icons.check_circle_outline_rounded, size: 19, color: muted),
                onPressed: onMarkCleared,
              ),
            if (onEditNote != null)
              IconButton(
                tooltip: personalNote == null ? 'Add revision note' : 'Edit revision note',
                icon: Icon(
                  personalNote == null
                      ? Icons.note_add_outlined
                      : Icons.edit_note_rounded,
                  size: 19,
                  color: personalNote != null ? accent : muted,
                ),
                onPressed: onEditNote,
              ),
            if (onRemoveBookmark != null)
              IconButton(
                tooltip: 'Remove bookmark',
                icon: Icon(Icons.bookmark_remove_outlined, size: 19, color: muted),
                onPressed: onRemoveBookmark,
              ),
          ],
        ),
        children: [
          Divider(height: 16, color: theme.dividerColor),
          Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (personalNote != null && personalNote!.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.softBgOf(context, accent),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.softBorderOf(context, accent)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.sticky_note_2_outlined, size: 14, color: accent),
                            const SizedBox(width: 6),
                            Text(
                              'Your Revision Note',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                            const Spacer(),
                            if (onEditNote != null)
                              GestureDetector(
                                onTap: onEditNote,
                                child: Text(
                                  'Edit',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: accent,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(personalNote!, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
                Text(
                  'Correct Answer ($answerLetter):',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(height: 4),
                LatexText(question.options[question.correctIndex]),
                const SizedBox(height: 10),
                Text(
                  'Explanation:',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                LatexText(question.explanation),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
