import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app.dart';
import '../../core/demo_data.dart';
import '../../core/models.dart';
import '../../core/repository.dart';
import '../../core/widgets/studio_ui.dart';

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
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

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

  Future<void> _drillTopConcepts(List<ConceptInsight> concepts) async {
    if (concepts.isEmpty) return;
    final topIds = concepts.take(5).map((c) => c.id).toSet();
    final all = await ref.read(ceeRepositoryProvider).fetchAllPublishedQuestions();
    if (!mounted) return;
    final pool = all.where((q) => topIds.contains(q.conceptId)).toList()..shuffle();
    if (pool.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No published questions found for these topics yet.')),
      );
      return;
    }
    final picked = pool.take(15).toList();
    final scope = _selectedSubject == 'All' ? 'Top Priority' : '$_selectedSubject Top Priority';
    final config = CustomMockConfig(
      title: '$scope Drill (${picked.length} Qs)',
      questionCount: picked.length,
      durationMinutes: (picked.length * 1.2).ceil().clamp(5, 30),
      negativeMark: 0.0,
      shuffle: false,
      studyMode: true,
      explicitQuestions: picked,
    );
    ref.read(activeCustomMockProvider.notifier).state = config;
    context.push('/exam/custom', extra: config);
  }

  @override
  Widget build(BuildContext context) {
    final roiAsync = ref.watch(roiRadarProvider);
    final insightsAsync = ref.watch(conceptInsightsProvider);
    final allQs = ref.watch(allPublishedQuestionsProvider).valueOrNull ?? const <Question>[];
    final theme = Theme.of(context);
    final muted = AppColors.mutedOf(context);
    final accent = AppColors.accentOf(context);
    final subjects = ['All', ...DemoData.subjects.map((s) => s.name)];

    // Precompute per-concept question count and dominant question style
    final qCountByConcept = <int, int>{};
    final styleCountsByConcept = <int, Map<String, int>>{};
    for (final q in allQs) {
      qCountByConcept[q.conceptId] = (qCountByConcept[q.conceptId] ?? 0) + 1;
      final sm = styleCountsByConcept.putIfAbsent(q.conceptId, () => {});
      sm[q.styleDisplayLabel] = (sm[q.styleDisplayLabel] ?? 0) + 1;
    }
    String? dominantStyleFor(int conceptId) {
      final sm = styleCountsByConcept[conceptId];
      if (sm == null || sm.isEmpty) return null;
      return (sm.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
    }

    bool matchesSearch(ConceptInsight c) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return c.conceptName.toLowerCase().contains(q) ||
          c.chapterName.toLowerCase().contains(q) ||
          c.subjectName.toLowerCase().contains(q);
    }

    return ListView(
      padding: StudioLayout.pagePaddingOf(context),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 660;
            final header = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Focus Topics', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 5),
                Text(
                  'Topics most likely to appear in CEE, ordered by what will raise your score fastest.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ],
            );

            final switcher = StudioSegmentedControl<_TopicSortMode>(
              segments: const [
                StudioSegment(
                  value: _TopicSortMode.priority,
                  icon: Icons.radar_rounded,
                  label: 'My Priority',
                ),
                StudioSegment(
                  value: _TopicSortMode.frequency,
                  icon: Icons.bar_chart_rounded,
                  label: 'Exam Trend',
                ),
              ],
              selected: _sortMode,
              onChanged: (v) => setState(() => _sortMode = v),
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

        // Search + Subject & Overdue Filters
        StudioSearchField(
          controller: _searchCtrl,
          hintText: 'Search topics or chapters (e.g. Optics, Organic, ECG)...',
          onChanged: (v) => setState(() => _searchQuery = v.trim()),
        ),
        const SizedBox(height: 10),
        StudioFilterBar<String>(
          items: [for (final sub in subjects) (sub, sub)],
          selected: _selectedSubject,
          onSelected: (sub) => setState(() => _selectedSubject = sub),
          trailing: StudioTogglePill(
            label: 'Overdue only',
            selected: _overdueOnly,
            activeColor: AppColors.warning,
            onChanged: (v) => setState(() => _overdueOnly = v),
          ),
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
                return subOk && overdueOk && matchesSearch(item.concept);
              }).toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!hasAttempts && widget.onStartDiagnostic != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.softBgOf(context, accent),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.softBorderOf(context, accent)),
                      ),
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final wide = c.maxWidth >= 520;
                          final info = Row(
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
                            ],
                          );
                          final btn = FilledButton(
                            onPressed: widget.onStartDiagnostic,
                            child: const Text('Start diagnostic'),
                          );
                          if (wide) {
                            return Row(
                              children: [
                                Expanded(child: info),
                                const SizedBox(width: 12),
                                btn,
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [info, const SizedBox(height: 12), btn],
                          );
                        },
                      ),
                    ),
                  if (filtered.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Text(
                            '${filtered.length} topic${filtered.length == 1 ? '' : 's'}',
                            style: AppColors.mono(fontSize: 12, color: muted),
                          ),
                          const Spacer(),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () => _drillTopConcepts(
                              filtered.map((e) => e.concept).toList(),
                            ),
                            icon: Icon(Icons.bolt_rounded, size: 15, color: accent),
                            label: const Text('Drill top 5'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (filtered.isEmpty)
                    _EmptyFilterCard(
                      onReset: () => setState(() {
                        _selectedSubject = 'All';
                        _overdueOnly = false;
                        _searchCtrl.clear();
                        _searchQuery = '';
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
                              questionCount: qCountByConcept[filtered[i].concept.id] ?? 0,
                              dominantStyle: dominantStyleFor(filtered[i].concept.id),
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
                return subOk && overdueOk && matchesSearch(c);
              }).toList();

              if (filtered.isEmpty) {
                return _EmptyFilterCard(
                  onReset: () => setState(() {
                    _selectedSubject = 'All';
                    _overdueOnly = false;
                    _searchCtrl.clear();
                    _searchQuery = '';
                  }),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Text(
                          '${filtered.length} topic${filtered.length == 1 ? '' : 's'}',
                          style: AppColors.mono(fontSize: 12, color: muted),
                        ),
                        const Spacer(),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => _drillTopConcepts(filtered),
                          icon: Icon(Icons.bolt_rounded, size: 15, color: accent),
                          label: const Text('Drill top 5'),
                        ),
                      ],
                    ),
                  ),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < filtered.length; i++) ...[
                          _FrequencyTopicRow(
                            concept: filtered[i],
                            questionCount: qCountByConcept[filtered[i].id] ?? 0,
                            dominantStyle: dominantStyleFor(filtered[i].id),
                            onPractice: () => _practiceConcept(filtered[i]),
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
  final int questionCount;
  final String? dominantStyle;
  final VoidCallback onPractice;

  const _PriorityTopicRow({
    required this.item,
    required this.questionCount,
    this.dominantStyle,
    required this.onPractice,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppColors.mutedOf(context);
    final primary = AppColors.accentOf(context);

    final roiPct = (item.roiScore * 100).round();
    final accPct = (item.accuracy * 100).round();
    final probPct = (item.concept.predictionScore * 100).round();
    final isUrgent = roiPct >= 75;
    final barColor = isUrgent ? AppColors.danger : primary;

    return StudioHoverRow(
      onTap: onPractice,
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
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.concept.conceptName,
                          style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                        ),
                        if (item.concept.isOverdue)
                          const StudioTagPill(label: 'Overdue', tone: StudioTagTone.warning),
                        if (dominantStyle != null)
                          StudioTagPill(label: dominantStyle!, tone: StudioTagTone.neutral),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.concept.subjectName} · ${item.concept.chapterName}'
                      '${questionCount > 0 ? ' · $questionCount MCQs' : ''}',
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
            backgroundColor: AppColors.canvasOf(context),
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
  final int questionCount;
  final String? dominantStyle;
  final VoidCallback onPractice;

  const _FrequencyTopicRow({
    required this.concept,
    required this.questionCount,
    this.dominantStyle,
    required this.onPractice,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = AppColors.accentOf(context);
    final pct = (concept.predictionScore * 100).round();
    final barColor = concept.isOverdue ? AppColors.warning : primary;

    return StudioHoverRow(
      onTap: onPractice,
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
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          concept.conceptName,
                          style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                        ),
                        if (concept.isOverdue)
                          const StudioTagPill(label: 'Overdue', tone: StudioTagTone.warning),
                        if (dominantStyle != null)
                          StudioTagPill(label: dominantStyle!, tone: StudioTagTone.neutral),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${concept.subjectName} · ${concept.chapterName} · ~${concept.avgPerYear}/yr'
                      '${concept.lastSeenYearBs != null ? ' · Last seen ${concept.lastSeenYearBs} BS' : ''}'
                      '${questionCount > 0 ? ' · $questionCount MCQs' : ''}',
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
            backgroundColor: AppColors.canvasOf(context),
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
