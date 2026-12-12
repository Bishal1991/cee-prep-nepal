import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app.dart';
import '../../core/config.dart';
import '../../core/models.dart';
import '../../core/repository.dart';
import '../analytics/analytics_screen.dart';
import '../auth/auth_dialog.dart';
import '../feedback/feedback_dialog.dart';
import '../history/history_screen.dart';
import '../mock_builder/custom_mock_sheet.dart';
import '../past_papers/past_papers_screen.dart';
import '../roi_radar/roi_radar_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tabIndex = 0;

  void _goToTab(int idx) => setState(() => _tabIndex = idx);

  @override
  Widget build(BuildContext context) {
    final pages = [
      _PracticeHubView(
        onOpenAnalytics: () => _goToTab(1),
        onOpenRoi: () => _goToTab(2),
        onOpenHistory: () => _goToTab(3),
        onOpenPastPapers: () => _goToTab(4),
      ),
      const AnalyticsScreen(),
      RoiRadarScreen(onStartDiagnostic: () => context.push('/exam/1')),
      HistoryScreen(onStartDiagnostic: () => context.push('/exam/1')),
      const PastPapersScreen(),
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
              if (isDesktop)
                TextButton.icon(
                  onPressed: () => showFeedbackDialog(context),
                  icon: const Icon(Icons.feedback_outlined, size: 18),
                  label: const Text('Feedback'),
                )
              else
                IconButton(
                  tooltip: 'Send Feedback',
                  onPressed: () => showFeedbackDialog(context),
                  icon: const Icon(Icons.feedback_outlined),
                ),
              IconButton(
                tooltip: ref.watch(themeModeProvider) == ThemeMode.dark
                    ? 'Switch to Light Mode'
                    : 'Switch to Dark Mode',
                onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
                icon: Icon(
                  ref.watch(themeModeProvider) == ThemeMode.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
              ),
              if (AppConfig.isSupabaseConfigured)
                Builder(
                  builder: (context) {
                    final authAsync = ref.watch(authStateProvider);
                    final user = authAsync.valueOrNull ??
                        Supabase.instance.client.auth.currentUser;
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: user != null
                          ? ActionChip(
                              avatar: const Icon(
                                Icons.cloud_done_outlined,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              label: Text(
                                (user.email ?? 'Account').split('@').first,
                                style: const TextStyle(fontSize: 12),
                              ),
                              onPressed: () => showAuthDialog(context),
                            )
                          : TextButton.icon(
                              onPressed: () => showAuthDialog(context),
                              icon: const Icon(Icons.person_outline_rounded, size: 18),
                              label: const Text('Sign In'),
                            ),
                    );
                  },
                ),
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
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  indicatorColor: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.primaryDark.withValues(alpha: 0.22)
                      : AppColors.primarySoft,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
                      label: Text('Home & Mocks'),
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
                    NavigationRailDestination(
                      icon: Icon(Icons.history_edu_outlined),
                      selectedIcon: Icon(Icons.history_edu, color: AppColors.primary),
                      label: Text('Review & History'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.menu_book_outlined),
                      selectedIcon: Icon(Icons.menu_book, color: AppColors.primary),
                      label: Text('Past Year Questions'),
                    ),
                  ],
                ),
              if (isDesktop) VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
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
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  indicatorColor: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.primaryDark.withValues(alpha: 0.22)
                      : AppColors.primarySoft,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
                      label: 'Home',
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
                    NavigationDestination(
                      icon: Icon(Icons.history_edu_outlined),
                      selectedIcon: Icon(Icons.history_edu, color: AppColors.primary),
                      label: 'Review',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.menu_book_outlined),
                      selectedIcon: Icon(Icons.menu_book, color: AppColors.primary),
                      label: 'Past Qs',
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _PracticeHubView extends ConsumerStatefulWidget {
  final VoidCallback onOpenAnalytics;
  final VoidCallback onOpenRoi;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenPastPapers;

  const _PracticeHubView({
    required this.onOpenAnalytics,
    required this.onOpenRoi,
    required this.onOpenHistory,
    required this.onOpenPastPapers,
  });

  @override
  ConsumerState<_PracticeHubView> createState() => _PracticeHubViewState();
}

class _PracticeHubViewState extends ConsumerState<_PracticeHubView> {
  String _setFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final setsAsync = ref.watch(examSetsProvider);
    final insightsAsync = ref.watch(conceptInsightsProvider);
    final roiAsync = ref.watch(roiRadarProvider);
    final allQsAsync = ref.watch(allPublishedQuestionsProvider);

    final overdueCount = insightsAsync.valueOrNull?.where((c) => c.isOverdue).length ?? 0;
    final attemptedTotal = roiAsync.valueOrNull
            ?.fold<int>(0, (sum, item) => sum + item.attemptedCount) ??
        0;
    final totalBankCount = allQsAsync.valueOrNull?.length ?? 680;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      children: [
        // 1. Clean, Modern Hero Command Card
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 720;
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [const Color(0xFF0F766E), const Color(0xFF0D4F4A)]
                      : [const Color(0xFF0F766E), const Color(0xFF134E4A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              padding: EdgeInsets.all(wide ? 28 : 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'MEC CEE • $totalBankCount+ Verified MCQs • -0.25 Negative Marking',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Crack MEC CEE with Data, Not Guesswork',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Timed exam mocks, 15 past papers (2073–2082 BS), and a Personal ROI Radar that pinpoints your highest-impact weak chapters.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                              ),
                              onPressed: () => context.push('/exam/1'),
                              icon: const Icon(Icons.play_arrow_rounded, size: 20),
                              label: const Text('Start 15-Min Diagnostic'),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                              ),
                              onPressed: () => showCustomMockBuilder(context),
                              icon: const Icon(Icons.tune_rounded, size: 18),
                              label: const Text('Build Custom Mock'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (wide) ...[
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'MEC CEE Exam Blueprint',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const _BlueprintRow(label: 'Physics', marks: '50 Qs'),
                            const _BlueprintRow(label: 'Chemistry', marks: '50 Qs'),
                            const _BlueprintRow(label: 'Botany', marks: '40 Qs'),
                            const _BlueprintRow(label: 'Zoology', marks: '40 Qs'),
                            const _BlueprintRow(label: 'MAT (Mental Agility)', marks: '20 Qs'),
                            Divider(color: Colors.white.withValues(alpha: 0.2), height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '3 Hours • +1 / -0.25',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 12,
                                  ),
                                ),
                                const Text(
                                  '200 Marks',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 18),

        // 2. Quick Access & Progress Strip (4 tiles on desktop, 2x2 on mobile)
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 760 ? 4 : 2;
            final tiles = [
              _QuickStatTile(
                icon: Icons.radar_rounded,
                label: 'Questions Practiced',
                value: '$attemptedTotal',
                subtitle: attemptedTotal == 0 ? 'Take a drill to calibrate' : 'Open ROI Radar',
                accent: AppColors.primary,
                onTap: widget.onOpenRoi,
              ),
              _QuickStatTile(
                icon: Icons.local_fire_department_rounded,
                label: 'Overdue High-Yield',
                value: '$overdueCount',
                subtitle: 'Due in next CEE cycle',
                accent: AppColors.warning,
                onTap: widget.onOpenAnalytics,
              ),
              _QuickStatTile(
                icon: Icons.menu_book_rounded,
                label: 'Past Year Papers',
                value: '15 Papers',
                subtitle: '2073–2082 BS archive',
                accent: const Color(0xFF0284C7),
                onTap: widget.onOpenPastPapers,
              ),
              _QuickStatTile(
                icon: Icons.history_edu_rounded,
                label: 'Mistake Bank',
                value: 'Review',
                subtitle: 'Bookmarks & past scores',
                accent: const Color(0xFF7C3AED),
                onTap: widget.onOpenHistory,
              ),
            ];

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tiles.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 102,
              ),
              itemBuilder: (_, i) => tiles[i],
            );
          },
        ),
        const SizedBox(height: 28),

        // 3. Practice & Mock Sets (Above the fold, filterable, 2-col on desktop)
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Practice & Mock Sets', style: theme.textTheme.titleLarge),
                Text(
                  'Timed simulation with -0.25 marking or untimed Study Mode with instant solutions',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final item in const [
                  ('all', 'All'),
                  ('past_paper', 'Past Papers'),
                  ('predicted_mock', 'AI-Predicted'),
                  ('high_yield_drill', 'Drills'),
                ])
                  ChoiceChip(
                    label: Text(item.$2),
                    selected: _setFilter == item.$1,
                    onSelected: (_) => setState(() => _setFilter = item.$1),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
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
          data: (sets) {
            final filtered = _setFilter == 'all'
                ? sets
                : sets.where((s) => s.setType == _setFilter).toList();
            if (filtered.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text('No mock sets match this filter yet.', style: theme.textTheme.bodySmall),
                ),
              );
            }
            return LayoutBuilder(
              builder: (context, c) {
                final twoCol = c.maxWidth >= 720;
                if (!twoCol) {
                  return Column(
                    children: filtered
                        .map((s) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _ExamSetCard(examSet: s),
                            ))
                        .toList(),
                  );
                }
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: filtered
                      .map((s) => SizedBox(
                            width: (c.maxWidth - 12) / 2,
                            child: _ExamSetCard(examSet: s),
                          ))
                      .toList(),
                );
              },
            );
          },
        ),
        const SizedBox(height: 28),

        // 4. Compact Subject Mastery Grid (Topics open in a clean modal sheet!)
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Master by Subject', style: theme.textTheme.titleLarge),
                  Text(
                    'Jump straight into a subject drill or open chapter-wise topics',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () => showCustomMockBuilder(context),
              icon: const Icon(Icons.tune_rounded, size: 16),
              label: const Text('Multi-Subject Mix'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const _SubjectMasteryGrid(),
        const SizedBox(height: 28),

        // 5. Community & Feedback Banner (Web3Forms)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: LayoutBuilder(
              builder: (context, c) {
                final row = c.maxWidth >= 600;
                final info = Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Help Make CEE Prep Nepal Better',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Spotted a wrong answer key, missing past paper, or have a feature idea? Send feedback directly to the creator.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
                final btn = FilledButton.icon(
                  onPressed: () => showFeedbackDialog(context),
                  icon: const Icon(Icons.feedback_outlined, size: 18),
                  label: const Text('Send Feedback'),
                );

                if (row) {
                  return Row(
                    children: [
                      Expanded(child: info),
                      const SizedBox(width: 16),
                      btn,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    info,
                    const SizedBox(height: 14),
                    btn,
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _BlueprintRow extends StatelessWidget {
  final String label;
  final String marks;

  const _BlueprintRow({required this.label, required this.marks});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12.5),
          ),
          Text(
            marks,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickStatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _QuickStatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: accent, size: 17),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11, color: AppColors.muted),
                      overflow: TextOverflow.ellipsis,
                    ),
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

class _ExamSetCard extends StatelessWidget {
  final ExamSet examSet;

  const _ExamSetCard({required this.examSet});

  @override
  Widget build(BuildContext context) {
    final (badgeLabel, badgeBg, badgeFg) = switch (examSet.setType) {
      'past_paper' => ('Past Paper', const Color(0xFFE0F2FE), const Color(0xFF0369A1)),
      'predicted_mock' => ('AI-Predicted', AppColors.warningSoft, AppColors.warning),
      _ => ('High-Yield Drill', AppColors.primarySoft, AppColors.primary),
    };

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push('/exam/${examSet.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeLabel,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: badgeFg),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${examSet.questionCount} Qs • ${examSet.durationMinutes} min',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                examSet.title,
                style: Theme.of(context).textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                examSet.description,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    '-${examSet.negativeMark} neg',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                  ),
                  const Spacer(),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => context.push('/exam/${examSet.id}?mode=study'),
                    child: const Text('Study'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => context.push('/exam/${examSet.id}'),
                    icon: const Icon(Icons.play_arrow_rounded, size: 16),
                    label: const Text('Start'),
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

class _SubjectInfo {
  final String name;
  final int ceeMarks;
  final IconData icon;
  final Color color;

  const _SubjectInfo(this.name, this.ceeMarks, this.icon, this.color);
}

class _SubjectMasteryGrid extends ConsumerWidget {
  const _SubjectMasteryGrid();

  static const _subjects = [
    _SubjectInfo('Physics', 50, Icons.bolt_rounded, Color(0xFF0284C7)),
    _SubjectInfo('Chemistry', 50, Icons.science_rounded, Color(0xFF7C3AED)),
    _SubjectInfo('Botany', 40, Icons.eco_rounded, Color(0xFF059669)),
    _SubjectInfo('Zoology', 40, Icons.favorite_outline_rounded, Color(0xFFDC2626)),
    _SubjectInfo('MAT', 20, Icons.psychology_rounded, Color(0xFFD97706)),
  ];

  void _launchQuestions(
    BuildContext context,
    WidgetRef ref,
    String title,
    List<Question> questions, {
    required bool studyMode,
    int? maxCount,
  }) {
    if (questions.isEmpty) return;
    final pool = List<Question>.from(questions);
    if (!studyMode) {
      pool.shuffle();
    }
    final picked = maxCount != null ? pool.take(maxCount).toList() : pool;
    final config = CustomMockConfig(
      title: title,
      questionCount: picked.length,
      durationMinutes: (picked.length * 1.0).ceil().clamp(5, 60),
      negativeMark: studyMode ? 0.0 : 0.25,
      shuffle: !studyMode,
      studyMode: studyMode,
      explicitQuestions: picked,
    );
    ref.read(activeCustomMockProvider.notifier).state = config;
    GoRouter.of(context).push('/exam/custom', extra: config);
  }

  void _openTopicSheet(
    BuildContext context,
    WidgetRef ref,
    _SubjectInfo subject,
    List<Question> subQs,
  ) {
    final router = GoRouter.of(context);
    final byConcept = <String, List<Question>>{};
    for (final q in subQs) {
      byConcept.putIfAbsent(q.conceptName, () => []).add(q);
    }
    final entries = byConcept.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    void launchFromSheet(
      BuildContext sheetCtx,
      String title,
      List<Question> qs, {
      required bool studyMode,
    }) {
      if (qs.isEmpty) return;
      final pool = List<Question>.from(qs);
      if (!studyMode) pool.shuffle();
      final config = CustomMockConfig(
        title: title,
        questionCount: pool.length,
        durationMinutes: (pool.length * 1.2).ceil().clamp(5, 60),
        negativeMark: studyMode ? 0.0 : 0.25,
        shuffle: !studyMode,
        studyMode: studyMode,
        explicitQuestions: pool,
      );
      ref.read(activeCustomMockProvider.notifier).state = config;
      Navigator.pop(sheetCtx);
      router.push('/exam/custom', extra: config);
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.92,
          minChildSize: 0.45,
          builder: (_, controller) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(subject.icon, color: subject.color, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${subject.name} Topics (${entries.length})',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      TextButton(
                        onPressed: subQs.isEmpty
                            ? null
                            : () => launchFromSheet(
                                  sheetCtx,
                                  '${subject.name} Untimed Study (${subQs.length} Qs)',
                                  subQs,
                                  studyMode: true,
                                ),
                        child: const Text('Study All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.separated(
                      controller: controller,
                      itemCount: entries.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final entry = entries[idx];
                        final qs = entry.value;
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: theme.scaffoldBackgroundColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: theme.dividerColor),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.key,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    Text(
                                      '${qs.first.chapterName} • ${qs.length} Q${qs.length == 1 ? '' : 's'}',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () => launchFromSheet(
                                  sheetCtx,
                                  '${entry.key} (Study)',
                                  qs,
                                  studyMode: true,
                                ),
                                child: const Text('Study'),
                              ),
                              FilledButton.tonal(
                                onPressed: () => launchFromSheet(
                                  sheetCtx,
                                  '${entry.key} (Timed Drill)',
                                  qs,
                                  studyMode: false,
                                ),
                                child: const Text('Drill'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allAsync = ref.watch(allPublishedQuestionsProvider);
    final theme = Theme.of(context);

    return allAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text('Could not load subjects: $e'),
        ),
      ),
      data: (all) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 900
                ? 3
                : constraints.maxWidth >= 560
                    ? 2
                    : 1;
            final cardWidth = cols == 1
                ? constraints.maxWidth
                : (constraints.maxWidth - (12 * (cols - 1))) / cols;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _subjects.map((sub) {
                final subQs = all.where((q) => q.subjectName == sub.name).toList();
                final topicCount = subQs.map((q) => q.conceptName).toSet().length;

                return SizedBox(
                  width: cardWidth,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: sub.color.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(sub.icon, color: sub.color, size: 20),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(sub.name, style: theme.textTheme.titleMedium),
                                    Text(
                                      '${subQs.length} MCQs • $topicCount topics',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: theme.scaffoldBackgroundColor,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: theme.dividerColor),
                                ),
                                child: Text(
                                  '${sub.ceeMarks} Qs',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: subQs.isEmpty
                                      ? null
                                      : () => _openTopicSheet(context, ref, sub, subQs),
                                  child: const Text('Topics'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: subQs.isEmpty
                                      ? null
                                      : () => _launchQuestions(
                                            context,
                                            ref,
                                            '${sub.name} Untimed Study (${subQs.length} Qs)',
                                            subQs,
                                            studyMode: true,
                                          ),
                                  child: const Text('Study'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: subQs.isEmpty
                                      ? null
                                      : () => _launchQuestions(
                                            context,
                                            ref,
                                            '${sub.name} 20-Q Timed Drill',
                                            subQs,
                                            studyMode: false,
                                            maxCount: 20,
                                          ),
                                  child: const Text('Drill'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        );
      },
    );
  }
}
