import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app.dart';
import '../../core/models.dart';
import '../../core/repository.dart';
import '../../core/widgets/studio_ui.dart';

/// Practice-only launcher for past-year papers grouped by BS exam year (newest first).
/// Questions are never listed all at once — selecting a paper opens the one-by-one simulator.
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

  String? _subject;
  String? _board;

  void _launchPractice(
    int year,
    List<Question> yearQuestions, {
    required bool studyMode,
  }) {
    const order = {'Physics': 0, 'Chemistry': 1, 'Botany': 2, 'Zoology': 3, 'MAT': 4};
    final sorted = [...yearQuestions]
      ..sort((a, b) {
        final c = (order[a.subjectName] ?? 9).compareTo(order[b.subjectName] ?? 9);
        return c != 0 ? c : a.id.compareTo(b.id);
      });

    final label = _subject != null ? ' · $_subject' : '';
    final config = CustomMockConfig(
      title: '$year BS Past Paper$label (${sorted.length} Qs)',
      questionCount: sorted.length,
      durationMinutes: (sorted.length * 0.9).ceil().clamp(5, 180),
      negativeMark: studyMode ? 0.0 : 0.25,
      shuffle: false,
      studyMode: studyMode,
      explicitQuestions: sorted,
    );
    ref.read(activeCustomMockProvider.notifier).state = config;
    context.push('/exam/custom', extra: config);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(allPublishedQuestionsProvider);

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

        final byYear = <int, List<Question>>{};
        for (final q in past) {
          byYear.putIfAbsent(q.examYearBs!, () => []).add(q);
        }
        final years = byYear.keys.toList()..sort((a, b) => b.compareTo(a));

        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final muted = isDark ? AppColors.darkMuted : AppColors.muted;
        final primary = isDark ? AppColors.primaryDark : AppColors.primary;
        final primaryBg = isDark
            ? AppColors.primaryDark.withValues(alpha: 0.14)
            : AppColors.primarySoft;
        final chipBg = isDark ? AppColors.darkCanvas : AppColors.canvas;

        return ListView(
          padding: const EdgeInsets.fromLTRB(32, 32, 32, 56),
          children: [
            Text('Past Papers', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 5),
            Text(
              '${past.length} past questions across ${years.length} exam years · practice one question at a time',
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
            if (years.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No past questions match these filters.')),
              ),
            for (final year in years)
              _PastPaperPracticeCard(
                year: year,
                questions: byYear[year]!,
                primary: primary,
                primaryBg: primaryBg,
                chipBg: chipBg,
                muted: muted,
                onPracticeStudy: () => _launchPractice(year, byYear[year]!, studyMode: true),
                onPracticeTimed: () => _launchPractice(year, byYear[year]!, studyMode: false),
              ),
          ],
        );
      },
    );
  }
}

class _PastPaperPracticeCard extends StatelessWidget {
  final int year;
  final List<Question> questions;
  final Color primary;
  final Color primaryBg;
  final Color chipBg;
  final Color muted;
  final VoidCallback onPracticeStudy;
  final VoidCallback onPracticeTimed;

  const _PastPaperPracticeCard({
    required this.year,
    required this.questions,
    required this.primary,
    required this.primaryBg,
    required this.chipBg,
    required this.muted,
    required this.onPracticeStudy,
    required this.onPracticeTimed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final boards = questions.map((q) => q.boardDisplayLabel).toSet().join(', ');
    final subCounts = <String, int>{};
    for (final q in questions) {
      subCounts[q.subjectName] = (subCounts[q.subjectName] ?? 0) + 1;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPracticeStudy,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$year BS (${year - 57} AD)',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${questions.length} questions • $boards',
                          style: theme.textTheme.bodySmall?.copyWith(color: muted),
                        ),
                      ],
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: onPracticeTimed,
                        icon: const Icon(Icons.timer_outlined, size: 16),
                        label: const Text('Timed (-0.25)'),
                      ),
                      FilledButton.icon(
                        onPressed: onPracticeStudy,
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: const Text('Practice'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in const ['Physics', 'Chemistry', 'Botany', 'Zoology', 'MAT'])
                    if ((subCounts[s] ?? 0) > 0)
                      _Pill('$s: ${subCounts[s]}', chipBg, muted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  const _Pill(this.label, this.bg, this.fg);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
        child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg)),
      );
}
