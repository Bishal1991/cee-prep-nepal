import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app.dart';
import '../../core/demo_data.dart';
import '../../core/models.dart';
import '../../core/repository.dart';

enum _TopicSortMode { priority, frequency }

class AnalyticsScreen extends ConsumerStatefulWidget {
  final VoidCallback? onStartDiagnostic;

  const AnalyticsScreen({super.key, this.onStartDiagnostic});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  _TopicSortMode _sortMode = _TopicSortMode.priority;
  String _selectedSubject = 'All';
  bool _overdueOnly = false;

  Future<void> _practiceConcept(ConceptInsight concept) async {
    final qs = await ref
        .read(ceeRepositoryProvider)
        .fetchQuestionsForConcept(concept.id);
    if (!mounted) return;
    if (qs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No published questions yet for this topic.'),
        ),
      );
      return;
    }
    final config = CustomMockConfig(
      title: '${concept.conceptName} Practice',
      questionCount: qs.length,
      durationMinutes: (qs.length * 2).clamp(5, 30),
      negativeMark: 0.0,
      shuffle: false,
      studyMode: true,
      explicitQuestions: qs,
    );
    ref.read(activeCustomMockProvider.notifier).state = config;
    context.push('/exam/custom', extra: config);
  }

  @override
  Widget build(BuildContext context) {
    final roiAsync = ref.watch(roiRadarProvider);
    final insightsAsync = ref.watch(conceptInsightsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;
    final accent = isDark ? AppColors.primaryDark : AppColors.primary;
    final subjects = ['All', ...DemoData.subjects.map((s) => s.name)];

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 680;
            final header = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Focus Topics', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Topics most likely to appear in CEE, ordered by what will raise your score fastest.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ],
            );

            final switcher = SegmentedButton<_TopicSortMode>(
              segments: const [
                ButtonSegment(
                  value: _TopicSortMode.priority,
                  icon: Icon(Icons.radar_rounded, size: 16),
                  label: Text('My Priority'),
                ),
                ButtonSegment(
                  value: _TopicSortMode.frequency,
                  icon: Icon(Icons.bar_chart_rounded, size: 16),
                  label: Text('Exam Trend'),
                ),
              ],
              selected: {_sortMode},
              onSelectionChanged: (s) => setState(() => _sortMode = s.first),
            );

            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: header),
                  const SizedBox(width: 16),
                  switcher,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                const SizedBox(height: 14),
                switcher,
              ],
            );
          },
        ),
        const SizedBox(height: 18),

        // Subject & Overdue Filters
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final sub in subjects)
              ChoiceChip(
                label: Text(sub),
                selected: _selectedSubject == sub,
                onSelected: (_) => setState(() => _selectedSubject = sub),
              ),
            FilterChip(
              label: const Text('Overdue only'),
              selected: _overdueOnly,
              selectedColor: isDark
                  ? AppColors.warning.withValues(alpha: 0.22)
                  : AppColors.warningSoft,
              onSelected: (v) => setState(() => _overdueOnly = v),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (_sortMode == _TopicSortMode.priority)
          roiAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Could not load priority topics: $e'),
              ),
            ),
            data: (items) {
              final hasAttempts = items.any((i) => i.attemptedCount > 0);
              final filtered = items.where((item) {
                final subOk = _selectedSubject == 'All' ||
                    item.concept.subjectName == _selectedSubject;
                final overdueOk = !_overdueOnly || item.concept.isOverdue;
                return subOk && overdueOk;
              }).toList();

              return Column(
                children: [
                  if (!hasAttempts && widget.onStartDiagnostic != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.primaryDark.withValues(alpha: 0.12)
                            : AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? AppColors.primaryDark.withValues(alpha: 0.3)
                              : AppColors.primaryBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.radar_rounded, size: 22, color: accent),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Personalize your topic order',
                                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Take a 15-min diagnostic so your weak topics rise to the top.',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            onPressed: widget.onStartDiagnostic,
                            child: const Text('Start diagnostic'),
                          ),
                        ],
                      ),
                    ),
                  if (filtered.isEmpty)
                    _EmptyFilterCard(
                      onReset: () => setState(() {
                        _selectedSubject = 'All';
                        _overdueOnly = false;
                      }),
                    )
                  else
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var i = 0; i < filtered.length; i++) ...[
                            _PriorityTopicRow(
                              item: filtered[i],
                              onPractice: () => _practiceConcept(filtered[i].concept),
                            ),
                            if (i < filtered.length - 1)
                              Divider(height: 1, thickness: 1, color: theme.dividerColor),
                          ],
                        ],
                      ),
                    ),
                ],
              );
            },
          )
        else
          insightsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Could not load exam trends: $e'),
              ),
            ),
            data: (items) {
              final filtered = items.where((c) {
                final subOk = _selectedSubject == 'All' || c.subjectName == _selectedSubject;
                final overdueOk = !_overdueOnly || c.isOverdue;
                return subOk && overdueOk;
              }).toList();

              if (filtered.isEmpty) {
                return _EmptyFilterCard(
                  onReset: () => setState(() {
                    _selectedSubject = 'All';
                    _overdueOnly = false;
                  }),
                );
              }

              return Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      _FrequencyTopicRow(
                        concept: filtered[i],
                        onPractice: () => _practiceConcept(filtered[i]),
                      ),
                      if (i < filtered.length - 1)
                        Divider(height: 1, thickness: 1, color: theme.dividerColor),
                    ],
                  ],
                ),
              );
            },
          ),

        const SizedBox(height: 24),
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            title: const Text(
              'MEC CEE 200-Mark Subject Blueprint',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            subtitle: Text(
              'Physics 50 · Chemistry 50 · Botany 40 · Zoology 40 · MAT 20',
              style: theme.textTheme.bodySmall,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
            children: const [
              _SubjectQuotaChart(),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyFilterCard extends StatelessWidget {
  final VoidCallback onReset;

  const _EmptyFilterCard({required this.onReset});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.filter_alt_off_outlined,
              size: 28,
              color: isDark ? AppColors.darkMuted : AppColors.muted,
            ),
            const SizedBox(height: 8),
            const Text('No topics match this filter.'),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onReset,
              child: const Text('Reset filters'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriorityTopicRow extends StatelessWidget {
  final RoiItem item;
  final VoidCallback onPractice;

  const _PriorityTopicRow({
    required this.item,
    required this.onPractice,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;
    final primary = isDark ? AppColors.primaryDark : AppColors.primary;

    final roiPct = (item.roiScore * 100).round();
    final accPct = (item.accuracy * 100).round();
    final probPct = (item.concept.predictionScore * 100).round();
    final isUrgent = roiPct >= 75;
    final barColor = isUrgent ? AppColors.danger : primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.concept.conceptName,
                          style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                        ),
                        if (item.concept.isOverdue)
                          _StatusPill(
                            label: 'Overdue',
                            color: AppColors.warning,
                            bg: isDark
                                ? AppColors.warning.withValues(alpha: 0.18)
                                : AppColors.warningSoft,
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.concept.subjectName} · ${item.concept.chapterName}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Priority $roiPct',
                    style: AppColors.mono(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: barColor,
                    ),
                  ),
                  Text(
                    '$probPct% exam chance',
                    style: TextStyle(fontSize: 11.5, color: muted),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: item.roiScore.clamp(0.0, 1.0),
            minHeight: 5,
            borderRadius: BorderRadius.circular(3),
            backgroundColor: isDark ? AppColors.darkCanvas : AppColors.canvas,
            color: barColor,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item.attemptedCount == 0
                    ? 'Not practiced yet'
                    : 'Your accuracy: $accPct% (${item.attemptedCount} Qs)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: item.attemptedCount == 0 ? FontWeight.w500 : FontWeight.w600,
                  color: item.attemptedCount == 0 ? muted : theme.colorScheme.onSurface,
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: onPractice,
                icon: const Icon(Icons.play_arrow_rounded, size: 16),
                label: const Text('Practice'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FrequencyTopicRow extends StatelessWidget {
  final ConceptInsight concept;
  final VoidCallback onPractice;

  const _FrequencyTopicRow({
    required this.concept,
    required this.onPractice,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primary;
    final pct = (concept.predictionScore * 100).round();
    final barColor = concept.isOverdue ? AppColors.warning : primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          concept.conceptName,
                          style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                        ),
                        if (concept.isOverdue)
                          _StatusPill(
                            label: 'Overdue',
                            color: AppColors.warning,
                            bg: isDark
                                ? AppColors.warning.withValues(alpha: 0.18)
                                : AppColors.warningSoft,
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${concept.subjectName} · ${concept.chapterName} · ~${concept.avgPerYear}/yr'
                      '${concept.lastSeenYearBs != null ? ' · Last seen ${concept.lastSeenYearBs} BS' : ''}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$pct%',
                style: AppColors.mono(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: barColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: concept.predictionScore.clamp(0.0, 1.0),
            minHeight: 5,
            borderRadius: BorderRadius.circular(3),
            backgroundColor: isDark ? AppColors.darkCanvas : AppColors.canvas,
            color: barColor,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: onPractice,
              icon: const Icon(Icons.play_arrow_rounded, size: 16),
              label: const Text('Practice'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;

  const _StatusPill({
    required this.label,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class _SubjectQuotaChart extends StatelessWidget {
  const _SubjectQuotaChart();

  @override
  Widget build(BuildContext context) {
    final stats = DemoData.subjects;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primary;

    return SizedBox(
      height: 165,
      child: BarChart(
        BarChartData(
          maxY: 60,
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, _) {
                  final idx = val.toInt();
                  if (idx < 0 || idx >= stats.length) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      stats[idx].name,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(stats.length, (i) {
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: stats[i].mecQuota.toDouble(),
                  width: 28,
                  color: primary,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
