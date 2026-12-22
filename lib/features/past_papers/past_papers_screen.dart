import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app.dart';
import '../../core/models.dart';
import '../../core/repository.dart';
import '../../core/widgets/studio_ui.dart';

class _DiscretePaper {
  final String boardCode;
  final String boardLabel;
  final int yearBs;
  final List<Question> questions;

  const _DiscretePaper({
    required this.boardCode,
    required this.boardLabel,
    required this.yearBs,
    required this.questions,
  });

  String get paperKey => CeeRepository.makePaperKey(boardCode, yearBs);
}

/// Practice-only launcher for past-year papers separated by discrete (Board, BS Year).
/// Selecting a paper launches the one-by-one simulator and tracks personal best score.
class PastPapersScreen extends ConsumerStatefulWidget {
  const PastPapersScreen({super.key});

  @override
  ConsumerState<PastPapersScreen> createState() => _PastPapersScreenState();
}

class _PastPapersScreenState extends ConsumerState<PastPapersScreen> {
  static const _subjects = ['Physics', 'Chemistry', 'Botany', 'Zoology', 'MAT'];
  static const _boards = <String, String>{
    'MEC_CEE': 'MEC CEE',
    'IOM': 'IOM',
    'BPKIHS': 'BPKIHS',
    'MOE': 'MOE',
    'KU': 'KU',
  };
  static const _boardOrder = <String, int>{
    'MEC_CEE': 0,
    'IOM': 1,
    'BPKIHS': 2,
    'KU': 3,
    'MOE': 4,
  };

  String? _subject;
  String? _board;
  bool _largeOnly = false;

  void _launchPractice(
    _DiscretePaper paper, {
    required bool studyMode,
  }) {
    const order = {'Physics': 0, 'Chemistry': 1, 'Botany': 2, 'Zoology': 3, 'MAT': 4};
    final sorted = [...paper.questions]
      ..sort((a, b) {
        final c = (order[a.subjectName] ?? 9).compareTo(order[b.subjectName] ?? 9);
        return c != 0 ? c : a.id.compareTo(b.id);
      });

    final subSuffix = _subject != null ? ' · $_subject' : '';
    final config = CustomMockConfig(
      title: '${paper.boardLabel} ${paper.yearBs} BS$subSuffix (${sorted.length} Qs)',
      questionCount: sorted.length,
      durationMinutes: (sorted.length * 0.9).ceil().clamp(5, 180),
      negativeMark: studyMode ? 0.0 : 0.25,
      shuffle: false,
      studyMode: studyMode,
      paperKey: _subject == null ? paper.paperKey : null,
      explicitQuestions: sorted,
    );
    ref.read(activeCustomMockProvider.notifier).state = config;
    context.push('/exam/custom', extra: config);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(allPublishedQuestionsProvider);
    final paperStats = ref.watch(paperStatsProvider);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Could not load past papers: $e')),
      data: (all) {
        final past = all
            .where((q) =>
                q.sourceType != QuestionSourceType.predicted && q.examYearBs != null)
            .where((q) => _subject == null || q.subjectName == _subject)
            .where((q) => _board == null || q.examBoard == _board)
            .toList();

        // Separate discrete papers by (examBoard, examYearBs)
        final byKey = <String, List<Question>>{};
        for (final q in past) {
          final key = CeeRepository.makePaperKey(q.examBoard, q.examYearBs!);
          byKey.putIfAbsent(key, () => []).add(q);
        }

        var papers = byKey.values.map((qs) {
          final first = qs.first;
          return _DiscretePaper(
            boardCode: first.examBoard,
            boardLabel: first.boardDisplayLabel,
            yearBs: first.examYearBs!,
            questions: qs,
          );
        }).toList()
          ..sort((a, b) {
            final yrCmp = b.yearBs.compareTo(a.yearBs);
            if (yrCmp != 0) return yrCmp;
            final bCmp = (_boardOrder[a.boardCode] ?? 9)
                .compareTo(_boardOrder[b.boardCode] ?? 9);
            if (bCmp != 0) return bCmp;
            return a.boardLabel.compareTo(b.boardLabel);
          });

        if (_largeOnly) {
          papers = papers.where((p) => p.questions.length >= 50).toList();
        }

        final theme = Theme.of(context);
        final muted = AppColors.mutedOf(context);
        final accent = AppColors.accentOf(context);

        return ListView(
          padding: StudioLayout.pagePaddingOf(context),
          children: [
            Text('Past Papers', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 5),
            Text(
              '${past.length} past questions across ${papers.length} discrete exam paper${papers.length == 1 ? '' : 's'} · practice one question at a time',
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: 18),
            StudioFilterBar<String?>(
              items: [
                (null, 'All Boards'),
                for (final e in _boards.entries) (e.key, e.value),
              ],
              selected: _board,
              onSelected: (v) => setState(() => _board = v),
              trailing: StudioTogglePill(
                label: '50+ Qs only',
                selected: _largeOnly,
                activeColor: accent,
                onChanged: (v) => setState(() => _largeOnly = v),
              ),
            ),
            const SizedBox(height: 8),
            StudioFilterBar<String?>(
              items: [
                (null, 'All Subjects'),
                for (final s in _subjects) (s, s),
              ],
              selected: _subject,
              onSelected: (v) => setState(() => _subject = v),
            ),
            const SizedBox(height: 16),
            if (papers.isEmpty)
              StudioEmptyState(
                icon: Icons.menu_book_outlined,
                title: 'No past papers match these filters',
                message: 'Try clearing the board, subject, or 50+ Qs filter.',
                actionLabel: 'Reset filters',
                onAction: () => setState(() {
                  _board = null;
                  _subject = null;
                  _largeOnly = false;
                }),
              ),
            for (final paper in papers)
              _PastPaperPracticeCard(
                paper: paper,
                stats: _subject == null ? paperStats[paper.paperKey] : null,
                onPracticeStudy: () => _launchPractice(paper, studyMode: true),
                onPracticeTimed: () => _launchPractice(paper, studyMode: false),
              ),
          ],
        );
      },
    );
  }
}

class _PastPaperPracticeCard extends StatelessWidget {
  final _DiscretePaper paper;
  final PaperAttemptSummary? stats;
  final VoidCallback onPracticeStudy;
  final VoidCallback onPracticeTimed;

  const _PastPaperPracticeCard({
    required this.paper,
    required this.stats,
    required this.onPracticeStudy,
    required this.onPracticeTimed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppColors.mutedOf(context);
    final subCounts = <String, int>{};
    for (final q in paper.questions) {
      subCounts[q.subjectName] = (subCounts[q.subjectName] ?? 0) + 1;
    }
    final isFullPaper = paper.questions.length >= 180;
    final estMin = (paper.questions.length * 0.9).ceil().clamp(5, 180);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: StudioHoverRow(
        onTap: onPracticeStudy,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 560;
                final meta = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 7,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${paper.boardLabel} ${paper.yearBs} BS (${paper.yearBs - 57} AD)',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        if (isFullPaper)
                          const StudioTagPill(
                            label: 'Full 200-Q Paper',
                            tone: StudioTagTone.primary,
                          ),
                        if (stats != null)
                          StudioTagPill(
                            icon: Icons.check_circle_outline_rounded,
                            label:
                                'Best ${stats!.bestAccuracyPercent.round()}% · ${stats!.attemptCount}x',
                            tone: StudioTagTone.success,
                            mono: true,
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${paper.questions.length} MCQs · ~$estMin min timed',
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                  ],
                );

                final actions = Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onPracticeTimed,
                      icon: const Icon(Icons.timer_outlined, size: 16),
                      label: const Text('Timed (−0.25)'),
                    ),
                    FilledButton.icon(
                      onPressed: onPracticeStudy,
                      icon: const Icon(Icons.play_arrow_rounded, size: 17),
                      label: const Text('Study'),
                    ),
                  ],
                );

                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: meta),
                      const SizedBox(width: 14),
                      actions,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    meta,
                    const SizedBox(height: 12),
                    actions,
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in const ['Physics', 'Chemistry', 'Botany', 'Zoology', 'MAT'])
                  if ((subCounts[s] ?? 0) > 0)
                    StudioTagPill(
                      label: '$s: ${subCounts[s]}',
                      tone: StudioTagTone.neutral,
                      mono: true,
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
