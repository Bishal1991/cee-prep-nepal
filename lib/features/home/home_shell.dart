import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app.dart';
import '../../core/config.dart';
import '../../core/models.dart';
import '../../core/repository.dart';
import '../analytics/analytics_screen.dart';
import '../roi_radar/roi_radar_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;

  void _goToTab(int idx) => setState(() => _tabIndex = idx);

  @override
  Widget build(BuildContext context) {
    final pages = [
      _PracticeHubView(onOpenAnalytics: () => _goToTab(1), onOpenRoi: () => _goToTab(2)),
      const AnalyticsScreen(),
      RoiRadarScreen(onStartDiagnostic: () => context.push('/exam/1')),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 840;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.biotech_rounded, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                const Text(
                  'CEE Prep Nepal',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                ),
              ],
            ),
            actions: [
              if (!AppConfig.isSupabaseConfigured)
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Tooltip(
                    message: 'Running with local sample MEC CEE data. Add Supabase keys to sync.',
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.bolt, size: 14, color: AppColors.primary),
                          SizedBox(width: 4),
                          Text(
                            'Demo Mode',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: Row(
            children: [
              if (isDesktop)
                NavigationRail(
                  selectedIndex: _tabIndex,
                  onDestinationSelected: _goToTab,
                  extended: constraints.maxWidth >= 1120,
                  backgroundColor: AppColors.surface,
                  indicatorColor: AppColors.primarySoft,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.assignment_outlined),
                      selectedIcon: Icon(Icons.assignment, color: AppColors.primary),
                      label: Text('Mocks & Past Papers'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.bar_chart_outlined),
                      selectedIcon: Icon(Icons.bar_chart, color: AppColors.primary),
                      label: Text('High-Yield Analytics'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.radar_outlined),
                      selectedIcon: Icon(Icons.radar, color: AppColors.primary),
                      label: Text('Personal ROI Radar'),
                    ),
                  ],
                ),
              if (isDesktop) const VerticalDivider(width: 1, color: AppColors.border),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1040),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: KeyedSubtree(
                        key: ValueKey(_tabIndex),
                        child: pages[_tabIndex],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: isDesktop
              ? null
              : NavigationBar(
                  selectedIndex: _tabIndex,
                  onDestinationSelected: _goToTab,
                  backgroundColor: AppColors.surface,
                  indicatorColor: AppColors.primarySoft,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.assignment_outlined),
                      selectedIcon: Icon(Icons.assignment, color: AppColors.primary),
                      label: 'Mocks',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.bar_chart_outlined),
                      selectedIcon: Icon(Icons.bar_chart, color: AppColors.primary),
                      label: 'Analytics',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.radar_outlined),
                      selectedIcon: Icon(Icons.radar, color: AppColors.primary),
                      label: 'ROI Radar',
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _PracticeHubView extends ConsumerWidget {
  final VoidCallback onOpenAnalytics;
  final VoidCallback onOpenRoi;

  const _PracticeHubView({
    required this.onOpenAnalytics,
    required this.onOpenRoi,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setsAsync = ref.watch(examSetsProvider);
    final insightsAsync = ref.watch(conceptInsightsProvider);
    final roiAsync = ref.watch(roiRadarProvider);

    final overdueCount = insightsAsync.valueOrNull?.where((c) => c.isOverdue).length ?? 0;
    final attemptedTotal = roiAsync.valueOrNull
            ?.fold<int>(0, (sum, item) => sum + item.attemptedCount) ??
        0;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        // Hero CTA Card — Single clear primary action (Hick's Law)
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F766E), Color(0xFF115E59)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'MEC CEE • 200 MCQs • -0.25 Negative Marking',
                  style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Study What Actually Appears Next',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Practice memory-based past papers & AI-predicted high-yield sets, then let your Personal ROI Radar rank your highest-impact weak spots.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                    ),
                    onPressed: () => context.push('/exam/1'),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Start 15-Min Diagnostic'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
                    ),
                    onPressed: onOpenAnalytics,
                    icon: const Icon(Icons.trending_up_rounded, size: 18),
                    label: const Text('View Overdue Topics'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Quick KPI Strip (Immediate feedback & orientation)
        LayoutBuilder(
          builder: (context, c) {
            final isRow = c.maxWidth >= 600;
            final cards = [
              _KpiTile(
                icon: Icons.check_circle_outline,
                label: 'Questions Practiced',
                value: '$attemptedTotal',
                hint: attemptedTotal == 0 ? 'Take a drill to start' : 'ROI Radar active',
                onTap: onOpenRoi,
              ),
              _KpiTile(
                icon: Icons.warning_amber_rounded,
                label: 'Overdue High-Yield',
                value: '$overdueCount',
                hint: 'Skipped in last CEE cycle',
                accent: AppColors.warning,
                onTap: onOpenAnalytics,
              ),
              _KpiTile(
                icon: Icons.verified_outlined,
                label: 'Transparent Sources',
                value: '100%',
                hint: 'Tagged Memory-Based / Predicted',
                accent: AppColors.primary,
                onTap: null,
              ),
            ];

            if (isRow) {
              return Row(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    Expanded(child: cards[i]),
                    if (i < cards.length - 1) const SizedBox(width: 12),
                  ],
                ],
              );
            }
            return Column(
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  cards[i],
                  if (i < cards.length - 1) const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 24),

        Row(
          children: [
            Text('Practice & Mock Sets', style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            Text('Real -0.25 scoring', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 12),
        setsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Could not load exam sets: $e'),
            ),
          ),
          data: (sets) => Column(
            children: sets
                .map((s) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ExamSetCard(examSet: s),
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String hint;
  final Color accent;
  final VoidCallback? onTap;

  const _KpiTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.hint,
    this.accent = AppColors.primary,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      hint,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExamSetCard extends StatelessWidget {
  final ExamSet examSet;

  const _ExamSetCard({required this.examSet});

  @override
  Widget build(BuildContext context) {
    final (badgeLabel, badgeBg, badgeFg) = switch (examSet.setType) {
      'past_paper' => ('Memory-Based Past Paper', const Color(0xFFE0F2FE), const Color(0xFF0369A1)),
      'predicted_mock' => ('AI-Predicted Mock', AppColors.warningSoft, AppColors.warning),
      _ => ('High-Yield Drill', AppColors.primarySoft, AppColors.primary),
    };

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push('/exam/${examSet.id}'),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeLabel,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: badgeFg),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${examSet.questionCount} Qs • ${examSet.durationMinutes} min',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(examSet.title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(examSet.description, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    'Negative mark: -${examSet.negativeMark}',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () => context.push('/exam/${examSet.id}'),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Start Test'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
