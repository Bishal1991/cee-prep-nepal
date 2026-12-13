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
  int _sectionIndex = 0; // 0 = Attempts, 1 = Mistakes, 2 = Bookmarks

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
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final attempts = ref.watch(attemptHistoryProvider);
    final mistakesAsync = ref.watch(mistakeQuestionsProvider);
    final bookmarksAsync = ref.watch(bookmarkedQuestionsProvider);

    final mistakes = mistakesAsync.valueOrNull ?? const <Question>[];
    final bookmarks = bookmarksAsync.valueOrNull ?? const <Question>[];

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;

    return ListView(
      padding: const EdgeInsets.fromLTRB(32, 32, 32, 56),
      children: [
        Text('Review', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 5),
        Text(
          'Re-practice wrong answers, revisit bookmarks, and track your score trend.',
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
              softBg: AppColors.dangerSoft,
              title: 'Mistake Bank',
              countLabel: '${mistakes.length} question${mistakes.length == 1 ? '' : 's'} to master',
              subtitle: 'Answered wrong in past tests. Automatically cleared when you get them right.',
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
              softBg: AppColors.warningSoft,
              title: 'Saved Bookmarks',
              countLabel: '${bookmarks.length} bookmarked MCQ${bookmarks.length == 1 ? '' : 's'}',
              subtitle: 'High-yield traps or formulas you saved during practice.',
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
        Align(
          alignment: Alignment.centerLeft,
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
        const SizedBox(height: 16),

        if (_sectionIndex == 0) ...[
          if (attempts.isEmpty)
            _EmptyStateCard(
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
            const _EmptyStateCard(
              icon: Icons.check_circle_outline_rounded,
              title: 'Mistake bank is clean!',
              message: 'Any question you miss in a test will appear here for focused re-practice.',
            )
          else
            ...mistakes.map((q) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _QuestionReviewTile(
                    question: q,
                    badgeLabel: 'Missed',
                    badgeColor: AppColors.danger,
                    badgeBg: AppColors.dangerSoft,
                  ),
                )),
        ] else ...[
          if (bookmarks.isEmpty)
            const _EmptyStateCard(
              icon: Icons.bookmark_border_rounded,
              title: 'No bookmarked questions yet',
              message: 'Tap the bookmark icon (or press B) during any test to save tricky questions for revision.',
            )
          else
            ...bookmarks.map((q) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _QuestionReviewTile(
                    question: q,
                    badgeLabel: 'Bookmarked',
                    badgeColor: AppColors.warning,
                    badgeBg: AppColors.warningSoft,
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
  final Color softBg;
  final String title;
  final String countLabel;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback? onPressed;

  const _ReviewActionCard({
    required this.icon,
    required this.accent,
    required this.softBg,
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
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: softBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: accent, size: 22),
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
              style: FilledButton.styleFrom(backgroundColor: accent),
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
    final spots = List.generate(attempts.length, (i) {
      return FlSpot(i.toDouble(), attempts[i].accuracyPercent.clamp(0, 100));
    });

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Accuracy Trend (%)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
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
                  gridData: const FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        getTitlesWidget: (val, _) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= attempts.length) return const SizedBox();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text('#${idx + 1}', style: const TextStyle(fontSize: 11)),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: AppColors.primary,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppColors.primary.withValues(alpha: 0.12),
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

  @override
  Widget build(BuildContext context) {
    final accPct = attempt.accuracyPercent.round();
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
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${attempt.score.toStringAsFixed(2)} / ${attempt.totalQuestions}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '$dateLabel  •  $accPct% accuracy  •  ✓ ${attempt.correct}  ✗ ${attempt.wrong}  — ${attempt.skipped}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (attempt.subjectScores.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: attempt.subjectScores.entries.map((e) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      '${e.key}: ${e.value.correct}/${e.value.total}',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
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
  final Color badgeColor;
  final Color badgeBg;
  final VoidCallback? onRemoveBookmark;

  const _QuestionReviewTile({
    required this.question,
    required this.badgeLabel,
    required this.badgeColor,
    required this.badgeBg,
    this.onRemoveBookmark,
  });

  @override
  Widget build(BuildContext context) {
    final answerLetter = String.fromCharCode(65 + question.correctIndex);
    return Card(
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: const Border(),
        title: LatexText(
          question.stem,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: badgeColor),
                ),
              ),
              Text(
                '${question.subjectName} • ${question.conceptName}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        trailing: onRemoveBookmark != null
            ? IconButton(
                tooltip: 'Remove bookmark',
                icon: const Icon(Icons.bookmark_remove_outlined, color: AppColors.muted),
                onPressed: onRemoveBookmark,
              )
            : null,
        children: [
          const Divider(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                const Text(
                  'Explanation:',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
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

class _EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyStateCard({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Icon(icon, size: 36, color: AppColors.muted),
            const SizedBox(height: 10),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 14),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
