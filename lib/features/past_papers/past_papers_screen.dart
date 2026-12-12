import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app.dart';
import '../../core/models.dart';
import '../../core/repository.dart';
import '../../core/widgets/latex_text.dart';

/// Read-only browser of past-year questions grouped by BS exam year (newest first).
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
  bool _showAnswers = true;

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
        const order = {'Physics': 0, 'Chemistry': 1, 'Botany': 2, 'Zoology': 3, 'MAT': 4};

        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final muted = isDark ? AppColors.darkMuted : AppColors.muted;

        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
          children: [
            Text('Past Papers', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              '${past.length} past questions across ${years.length} exam years · newest first',
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('All Boards'),
                  selected: _board == null,
                  onSelected: (_) => setState(() => _board = null),
                ),
                for (final e in _boards.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _board == e.key,
                    onSelected: (_) => setState(() => _board = e.key),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('All Subjects'),
                  selected: _subject == null,
                  onSelected: (_) => setState(() => _subject = null),
                ),
                for (final s in _subjects)
                  ChoiceChip(
                    label: Text(s),
                    selected: _subject == s,
                    onSelected: (_) => setState(() => _subject = s),
                  ),
              ],
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Show answers & explanations',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              value: _showAnswers,
              onChanged: (v) => setState(() => _showAnswers = v),
            ),
            const SizedBox(height: 4),
            if (years.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No past questions match these filters.')),
              ),
            for (final year in years)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ExpansionTile(
                  key: PageStorageKey('year-$year-$_board-$_subject'),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$year BS (${year - 57} AD)',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        onPressed: () {
                          final qs = _numbered(byYear[year]!, order)
                              .map((e) => e.$2)
                              .toList();
                          final config = CustomMockConfig(
                            title: '$year BS Past Paper (${qs.length} Qs)',
                            questionCount: qs.length,
                            durationMinutes: (qs.length * 1.0).ceil().clamp(5, 180),
                            negativeMark: 0.0,
                            shuffle: false,
                            studyMode: true,
                            explicitQuestions: qs,
                          );
                          ref.read(activeCustomMockProvider.notifier).state = config;
                          context.push('/exam/custom', extra: config);
                        },
                        icon: const Icon(Icons.play_arrow_rounded, size: 16),
                        label: const Text('Practice'),
                      ),
                    ],
                  ),
                  subtitle: Text(_yearSummary(byYear[year]!)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final entry in _numbered(byYear[year]!, order))
                      _QuestionReadTile(
                        number: entry.$1,
                        q: entry.$2,
                        showAnswer: _showAnswers,
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  String _yearSummary(List<Question> qs) {
    final boards = qs.map((q) => q.boardDisplayLabel).toSet().join(', ');
    return '${qs.length} questions • $boards';
  }

  List<(int, Question)> _numbered(List<Question> qs, Map<String, int> order) {
    final sorted = [...qs]
      ..sort((a, b) {
        final c = (order[a.subjectName] ?? 9).compareTo(order[b.subjectName] ?? 9);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    return [for (var i = 0; i < sorted.length; i++) (i + 1, sorted[i])];
  }
}

class _QuestionReadTile extends StatelessWidget {
  final int number;
  final Question q;
  final bool showAnswer;

  const _QuestionReadTile({
    required this.number,
    required this.q,
    required this.showAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primary;
    final primaryBg = isDark
        ? AppColors.primaryDark.withValues(alpha: 0.14)
        : AppColors.primarySoft;
    final chipBg = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final chipFg = isDark ? AppColors.darkMuted : AppColors.muted;

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _Pill('${q.subjectName} • ${q.boardDisplayLabel}', primaryBg, primary),
              _Pill(q.chapterName, chipBg, chipFg),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Q$number. ', style: const TextStyle(fontWeight: FontWeight.w700)),
              Expanded(child: LatexText(q.stem, style: theme.textTheme.bodyLarge)),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < q.options.length; i++)
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${String.fromCharCode(65 + i)}.  ',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: showAnswer && i == q.correctIndex ? AppColors.success : null,
                    ),
                  ),
                  Expanded(child: LatexText(q.options[i])),
                  if (showAnswer && i == q.correctIndex)
                    const Icon(Icons.check_circle, size: 16, color: AppColors.success),
                ],
              ),
            ),
          if (showAnswer) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: primaryBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: LatexText(q.explanation, style: theme.textTheme.bodySmall),
            ),
          ],
          const Divider(height: 24),
        ],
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
      );
}
