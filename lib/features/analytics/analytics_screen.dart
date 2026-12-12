import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app.dart';
import '../../core/demo_data.dart';
import '../../core/models.dart';
import '../../core/repository.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  String _selectedSubject = 'All';
  bool _overdueOnly = false;

  @override
  Widget build(BuildContext context) {
    final insightsAsync = ref.watch(conceptInsightsProvider);
    final subjects = ['All', ...DemoData.subjects.map((s) => s.name)];

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('High-Yield Topic Analytics', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Layer 1 statistical probability from memory-based MEC CEE trends (Frequency + Recency + Overdue Boost).',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 20),
        _SubjectQuotaChart(),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ...subjects.map((sub) {
              return ChoiceChip(
                label: Text(sub),
                selected: _selectedSubject == sub,
                onSelected: (_) => setState(() => _selectedSubject = sub),
              );
            }),
            FilterChip(
              label: const Text('Overdue Only'),
              selected: _overdueOnly,
              selectedColor: AppColors.warningSoft,
              onSelected: (v) => setState(() => _overdueOnly = v),
            ),
          ],
        ),
        const SizedBox(height: 16),
        insightsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('Error loading insights: $e'),
          data: (items) {
            final filtered = items.where((c) {
              final subOk = _selectedSubject == 'All' || c.subjectName == _selectedSubject;
              final overdueOk = !_overdueOnly || c.isOverdue;
              return subOk && overdueOk;
            }).toList();

            if (filtered.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(Icons.filter_alt_off, size: 32, color: AppColors.muted),
                      const SizedBox(height: 8),
                      const Text('No concepts match this filter.'),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => setState(() {
                          _selectedSubject = 'All';
                          _overdueOnly = false;
                        }),
                        child: const Text('Reset Filters'),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Column(
              children: filtered
                  .map((c) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ConceptInsightCard(
                          concept: c,
                          onPractice: () async {
                            final qs = await ref
                                .read(ceeRepositoryProvider)
                                .fetchQuestionsForConcept(c.id);
                            if (!context.mounted) return;
                            if (qs.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('No published questions yet for this concept.'),
                                ),
                              );
                              return;
                            }
                            final config = CustomMockConfig(
                              title: '${c.conceptName} Study',
                              questionCount: qs.length,
                              durationMinutes: (qs.length * 2).clamp(5, 30),
                              negativeMark: 0.0,
                              shuffle: false,
                              studyMode: true,
                              explicitQuestions: qs,
                            );
                            ref.read(activeCustomMockProvider.notifier).state = config;
                            context.push('/exam/custom', extra: config);
                          },
                        ),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _SubjectQuotaChart extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final stats = DemoData.subjects;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Official MEC CEE Subject Weightage (200 MCQs)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 175,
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
                          width: 30,
                          color: AppColors.primary,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConceptInsightCard extends StatelessWidget {
  final ConceptInsight concept;
  final VoidCallback onPractice;

  const _ConceptInsightCard({
    required this.concept,
    required this.onPractice,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (concept.predictionScore * 100).round();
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
                    concept.conceptName,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
                if (concept.isOverdue)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.warningSoft,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'OVERDUE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                Text(
                  '$pct%',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${concept.subjectName} • ${concept.chapterName} • Avg ${concept.avgPerYear}/yr'
              '${concept.lastSeenYearBs != null ? ' • Last seen ${concept.lastSeenYearBs} BS' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: concept.predictionScore.clamp(0.0, 1.0),
              minHeight: 6,
              borderRadius: BorderRadius.circular(4),
              backgroundColor: AppColors.canvas,
              color: concept.isOverdue ? AppColors.warning : AppColors.primary,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onPractice,
                icon: const Icon(Icons.menu_book_rounded, size: 16),
                label: const Text('Practice Topic'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
