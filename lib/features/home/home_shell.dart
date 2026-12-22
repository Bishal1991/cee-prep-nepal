import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app.dart';
import '../../core/config.dart';
import '../../core/models.dart';
import '../../core/repository.dart';
import '../../core/widgets/studio_ui.dart';
import '../auth/auth_dialog.dart';
import '../feedback/feedback_dialog.dart';
import '../mock_builder/custom_mock_sheet.dart';

class HomeShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const HomeShell({super.key, required this.navigationShell});

  void _goToTab(int idx) {
    navigationShell.goBranch(
      idx,
      initialLocation: idx == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = navigationShell.currentIndex;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.primaryDark : AppColors.primary;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;

    final authAsync = ref.watch(authStateProvider);
    final user = AppConfig.isSupabaseConfigured
        ? (authAsync.valueOrNull ?? Supabase.instance.client.auth.currentUser)
        : null;
    final profile = ref.watch(studentProfileProvider);
    final overdueCount =
        ref.watch(conceptInsightsProvider).valueOrNull?.where((c) => c.isOverdue).length ?? 0;
    final mistakeCount = ref.watch(mistakeQuestionsProvider).valueOrNull?.length ?? 0;

    final metaName = (user?.userMetadata?['full_name'] as String?)?.trim();
    final displayName = profile.displayName.isNotEmpty
        ? profile.displayName
        : (metaName != null && metaName.isNotEmpty)
            ? metaName
            : (user?.email != null ? user!.email!.split('@').first : 'CEE Aspirant');
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'C';

    final navItems = <(String, String, IconData, IconData, int?)>[
      ('Practice', 'Practice', Icons.play_circle_outline_rounded, Icons.play_circle_rounded, null),
      (
        'Focus Topics',
        'Topics',
        Icons.radar_outlined,
        Icons.radar_rounded,
        overdueCount > 0 ? overdueCount : null,
      ),
      ('Past Papers', 'Papers', Icons.menu_book_outlined, Icons.menu_book_rounded, null),
      (
        'Review',
        'Review',
        Icons.history_edu_outlined,
        Icons.history_edu_rounded,
        mistakeCount > 0 ? mistakeCount : null,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 880;

        if (isDesktop) {
          final sidebarBg = isDark ? AppColors.darkSidebar : AppColors.sidebar;
          return Scaffold(
            body: Row(
              children: [
                // Linear-style frameless left sidebar
                Container(
                  width: 242,
                  color: sidebarBg,
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Brand header
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
                          child: Row(
                            children: [
                              const CeeBrandMark(size: 28),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  'CEE Prep',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: isDark ? 'Light mode' : 'Dark mode',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
                                icon: Icon(
                                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                                  size: 17,
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Quick Custom Mock trigger
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                          child: _SidebarQuickAction(
                            label: 'Build custom mock',
                            icon: Icons.tune_rounded,
                            onTap: () => showCustomMockBuilder(context),
                          ),
                        ),

                        // Navigation items
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 4, 16, 6),
                          child: Text(
                            'Workspace',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                        ),
                        for (var i = 0; i < navItems.length; i++)
                          _SidebarNavItem(
                            label: navItems[i].$1,
                            icon: currentIndex == i ? navItems[i].$4 : navItems[i].$3,
                            active: currentIndex == i,
                            badgeCount: navItems[i].$5,
                            onTap: () => _goToTab(i),
                          ),

                        const Spacer(),

                        // Quiet secondary actions
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: _SidebarNavItem(
                            label: 'Send feedback',
                            icon: Icons.chat_bubble_outline_rounded,
                            active: false,
                            compact: true,
                            onTap: () => showFeedbackDialog(context),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Divider(height: 1, color: theme.dividerColor),

                        // Bottom Student Profile / Sign-in Footer
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _SidebarProfileTile(
                                initial: initial,
                                name: displayName,
                                subtitle: user != null
                                    ? 'Target ${profile.targetScore}/200 · Synced'
                                    : 'Target ${profile.targetScore}/200 · Local',
                                isSynced: user != null,
                                onTap: () => context.push('/profile'),
                              ),
                              if (user == null && AppConfig.isSupabaseConfigured) ...[
                                const SizedBox(height: 6),
                                SizedBox(
                                  height: 34,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 10),
                                      textStyle: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    onPressed: () => showAuthDialog(context),
                                    icon: const Icon(Icons.login_rounded, size: 15),
                                    label: const Text('Sign in to sync'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                VerticalDivider(width: 1, thickness: 1, color: theme.dividerColor),

                // Pure workspace canvas
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: navigationShell,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        // Mobile layout: sleek 54px top bar + custom hairline bottom bar
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 54,
            title: Row(
              children: [
                const CeeBrandMark(size: 28),
                const SizedBox(width: 9),
                const Text(
                  'CEE Prep',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    letterSpacing: -0.25,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: isDark ? 'Light mode' : 'Dark mode',
                onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
                icon: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  size: 19,
                ),
              ),
              if (user == null && AppConfig.isSupabaseConfigured)
                TextButton(
                  onPressed: () => showAuthDialog(context),
                  child: const Text('Sign in'),
                ),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => context.push('/profile'),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.primaryDark.withValues(alpha: 0.16)
                          : AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isDark
                            ? AppColors.primaryDark.withValues(alpha: 0.35)
                            : AppColors.primaryBorder,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: navigationShell,
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSidebar : AppColors.surface,
              border: Border(top: BorderSide(color: theme.dividerColor)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 58,
                child: Row(
                  children: [
                    for (var i = 0; i < navItems.length; i++)
                      Expanded(
                        child: InkWell(
                          onTap: () => _goToTab(i),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Icon(
                                    currentIndex == i ? navItems[i].$4 : navItems[i].$3,
                                    size: 21,
                                    color: currentIndex == i ? accent : muted,
                                  ),
                                  if (navItems[i].$5 != null && navItems[i].$5! > 0)
                                    Positioned(
                                      right: -8,
                                      top: -4,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          color: i == 3 ? AppColors.danger : AppColors.warning,
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        constraints: const BoxConstraints(minWidth: 15),
                                        child: Text(
                                          navItems[i].$5! > 99 ? '99+' : '${navItems[i].$5}',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                            height: 1.1,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                navItems[i].$2,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight:
                                      currentIndex == i ? FontWeight.w600 : FontWeight.w500,
                                  color: currentIndex == i ? accent : muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SidebarQuickAction extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _SidebarQuickAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  State<_SidebarQuickAction> createState() => _SidebarQuickActionState();
}

class _SidebarQuickActionState extends State<_SidebarQuickAction> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = _hovered
        ? (isDark ? AppColors.darkHover : AppColors.hover)
        : (isDark ? AppColors.darkSurface : AppColors.surface);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 15,
                color: isDark ? AppColors.primaryDark : AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool active;
  final int? badgeCount;
  final bool compact;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.label,
    required this.icon,
    required this.active,
    this.badgeCount,
    this.compact = false,
    required this.onTap,
  });

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.primaryDark : AppColors.primary;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;

    final activeBg = isDark ? AppColors.darkSurface : AppColors.surface;
    final hoverBg = isDark ? AppColors.darkHover : AppColors.hover;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.compact ? 0 : 10, vertical: 1.5),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: widget.active
                  ? activeBg
                  : (_hovered ? hoverBg : Colors.transparent),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: widget.active ? theme.dividerColor : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  widget.icon,
                  size: 17,
                  color: widget.active
                      ? accent
                      : (_hovered ? theme.colorScheme.onSurface : muted),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: widget.active ? FontWeight.w600 : FontWeight.w500,
                      color: widget.active
                          ? theme.colorScheme.onSurface
                          : (_hovered ? theme.colorScheme.onSurface : muted),
                    ),
                  ),
                ),
                if (widget.badgeCount != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCanvas : AppColors.canvas,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Text(
                      '${widget.badgeCount}',
                      style: AppColors.mono(fontSize: 10.5, color: muted),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarProfileTile extends StatefulWidget {
  final String initial;
  final String name;
  final String subtitle;
  final bool isSynced;
  final VoidCallback onTap;

  const _SidebarProfileTile({
    required this.initial,
    required this.name,
    required this.subtitle,
    required this.isSynced,
    required this.onTap,
  });

  @override
  State<_SidebarProfileTile> createState() => _SidebarProfileTileState();
}

class _SidebarProfileTileState extends State<_SidebarProfileTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.primaryDark : AppColors.primary;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            color: _hovered
                ? (isDark ? AppColors.darkHover : AppColors.hover)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.primaryDark.withValues(alpha: 0.16)
                      : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDark
                        ? AppColors.primaryDark.withValues(alpha: 0.35)
                        : AppColors.primaryBorder,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  widget.initial,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: accent),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      widget.subtitle,
                      style: TextStyle(fontSize: 11, color: muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 16, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}

class PracticeHubView extends ConsumerStatefulWidget {
  final VoidCallback onOpenTopics;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenPastPapers;

  const PracticeHubView({
    super.key,
    required this.onOpenTopics,
    required this.onOpenHistory,
    required this.onOpenPastPapers,
  });

  @override
  ConsumerState<PracticeHubView> createState() => _PracticeHubViewState();
}

class _PracticeHubViewState extends ConsumerState<PracticeHubView> {
  String _setFilter = 'all';
  bool _studyMode = false;
  bool _buildingSmartDrill = false;

  int _questionsAnsweredToday(List<AttemptRecord> attempts) {
    final now = DateTime.now();
    var total = 0;
    for (final a in attempts) {
      if (a.completedAt.year == now.year &&
          a.completedAt.month == now.month &&
          a.completedAt.day == now.day) {
        total += a.correct + a.wrong;
      }
    }
    return total;
  }

  int _computeStreakDays(List<AttemptRecord> attempts) {
    if (attempts.isEmpty) return 0;
    final days = attempts
        .map((a) => DateTime(a.completedAt.year, a.completedAt.month, a.completedAt.day))
        .toSet();
    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    if (!days.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!days.contains(cursor)) return 0;
    }
    var streak = 0;
    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Future<void> _launchSmartDailyDrill() async {
    if (_buildingSmartDrill) return;
    setState(() => _buildingSmartDrill = true);
    try {
      final config = await ref
          .read(ceeRepositoryProvider)
          .buildSmartDailyDrill(count: 15, studyMode: _studyMode);
      if (!mounted) return;
      if (config == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Question bank is still loading. Try again in a moment.')),
        );
        return;
      }
      ref.read(activeCustomMockProvider.notifier).state = config;
      context.push('/exam/custom', extra: config);
    } finally {
      if (mounted) setState(() => _buildingSmartDrill = false);
    }
  }

  Future<void> _discardDraft() async {
    await ref.read(ceeRepositoryProvider).clearExamDraft();
    ref.read(roiRefreshTickProvider.notifier).state++;
  }

  @override
  Widget build(BuildContext context) {
    final setsAsync = ref.watch(examSetsProvider);
    final insightsAsync = ref.watch(conceptInsightsProvider);
    final roiAsync = ref.watch(roiRadarProvider);
    final allQsAsync = ref.watch(allPublishedQuestionsProvider);
    final mistakesAsync = ref.watch(mistakeQuestionsProvider);
    final attempts = ref.watch(attemptHistoryProvider);
    final profile = ref.watch(studentProfileProvider);
    final activeDraft = ref.watch(activeExamDraftProvider);

    final overdueCount = insightsAsync.valueOrNull?.where((c) => c.isOverdue).length ?? 0;
    final attemptedTotal = roiAsync.valueOrNull
            ?.fold<int>(0, (sum, item) => sum + item.attemptedCount) ??
        0;
    final mistakeCount = mistakesAsync.valueOrNull?.length ?? 0;
    final totalBankCount = allQsAsync.valueOrNull?.length ?? 1028;
    final todayQs = _questionsAnsweredToday(attempts);
    final streakDays = _computeStreakDays(attempts);
    final theme = Theme.of(context);
    final muted = AppColors.mutedOf(context);

    return ListView(
      padding: StudioLayout.pagePaddingOf(context),
      children: [
        // 0. Resume Unfinished Exam Banner (if any auto-saved draft exists)
        if (activeDraft != null) ...[
          _ResumeDraftBanner(
            draft: activeDraft,
            onResume: () => context.push('/exam/resume', extra: activeDraft),
            onDiscard: _discardDraft,
          ),
          const SizedBox(height: 18),
        ],

        // 1. Clean Studio Header
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 660;
            final headingBlock = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Practice',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontSize: wide ? 27 : 23,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$totalBankCount verified MEC CEE MCQs (2073–2082 BS) · +1 / -0.25 marking',
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ],
            );

            final actions = Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: () => context.push('/exam/1'),
                  icon: const Icon(Icons.play_arrow_rounded, size: 17),
                  label: Text(attempts.isEmpty ? 'Start 15-min diagnostic' : 'Quick 15-min drill'),
                ),
                OutlinedButton.icon(
                  onPressed: () => showCustomMockBuilder(context),
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: const Text('Custom mock'),
                ),
              ],
            );

            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: headingBlock),
                  const SizedBox(width: 24),
                  actions,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                headingBlock,
                const SizedBox(height: 16),
                actions,
              ],
            );
          },
        ),
        const SizedBox(height: 20),

        // 1b. Today's Study Plan & Smart Daily Drill Card
        _DailyFocusCard(
          todayQs: todayQs,
          dailyGoal: profile.dailyGoalQuestions,
          streakDays: streakDays,
          mistakeCount: mistakeCount,
          overdueCount: overdueCount,
          busy: _buildingSmartDrill,
          onStartSmartDrill: _launchSmartDailyDrill,
          onOpenProfile: () => context.push('/profile'),
        ),
        const SizedBox(height: 16),

        // 2. Live Progress Strip
        _InlineMetricRail(
          items: [
            _MetricCellData(
              label: 'Questions practiced',
              value: '$attemptedTotal / $totalBankCount',
              actionHint: 'Focus topics',
              onTap: widget.onOpenTopics,
            ),
            _MetricCellData(
              label: 'Overdue topics',
              value: '$overdueCount',
              actionHint: overdueCount > 0 ? 'Due for review' : 'On track',
              highlight: overdueCount > 0,
              onTap: widget.onOpenTopics,
            ),
            _MetricCellData(
              label: 'Mistakes to clear',
              value: '$mistakeCount',
              actionHint: mistakeCount > 0 ? 'Practice mistakes' : 'All clear',
              highlight: mistakeCount > 0,
              onTap: widget.onOpenHistory,
            ),
            _MetricCellData(
              label: 'Completed mocks',
              value: '${attempts.length}',
              actionHint: attempts.isEmpty ? 'Browse papers' : 'View history',
              onTap: attempts.isEmpty ? widget.onOpenPastPapers : widget.onOpenHistory,
            ),
          ],
        ),
        const SizedBox(height: 34),

        // 3. Practice & Mock Sets with Studio Segmented Control + Quiet Filter Pills
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 600;
            final title = Text('Mock & Past Paper Sets', style: theme.textTheme.titleLarge);
            final modeToggle = StudioSegmentedControl<bool>(
              segments: const [
                StudioSegment(value: false, label: 'Timed Exam', icon: Icons.timer_outlined),
                StudioSegment(value: true, label: 'Study Mode', icon: Icons.menu_book_rounded),
              ],
              selected: _studyMode,
              onChanged: (v) => setState(() => _studyMode = v),
            );

            if (wide) {
              return Row(
                children: [
                  Expanded(child: title),
                  modeToggle,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                const SizedBox(height: 10),
                modeToggle,
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        StudioFilterBar<String>(
          items: const [
            ('all', 'All sets'),
            ('past_paper', 'Past papers'),
            ('predicted_mock', 'Predicted'),
            ('high_yield_drill', 'Drills'),
          ],
          selected: _setFilter,
          onSelected: (v) => setState(() => _setFilter = v),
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
                  child: Text('No exam sets in this category yet.', style: theme.textTheme.bodySmall),
                ),
              );
            }
            return Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < filtered.length; i++) ...[
                    _ExamSetRow(examSet: filtered[i], studyMode: _studyMode),
                    if (i < filtered.length - 1)
                      Divider(height: 1, thickness: 1, color: theme.dividerColor),
                  ],
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 34),

        // 4. Subject Practice Matrix
        Row(
          children: [
            Expanded(
              child: Text('Practice by Subject', style: theme.textTheme.titleLarge),
            ),
            TextButton.icon(
              onPressed: () => showCustomMockBuilder(context),
              icon: const Icon(Icons.tune_rounded, size: 15),
              label: const Text('Multi-subject mix'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _SubjectMatrixCard(studyMode: _studyMode),
        const SizedBox(height: 32),

        // 5. Quiet Hairline Footer Strip
        Divider(height: 1, color: theme.dividerColor),
        const SizedBox(height: 14),
        Text(
          'MEC CEE 200-mark blueprint · Physics 50 · Chemistry 50 · Botany 40 · Zoology 40 · MAT 20',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _ResumeDraftBanner extends StatelessWidget {
  final ExamDraft draft;
  final VoidCallback onResume;
  final VoidCallback onDiscard;

  const _ResumeDraftBanner({
    required this.draft,
    required this.onResume,
    required this.onDiscard,
  });

  String _formatRemaining(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppColors.accentOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.softBgOf(context, accent),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.softBorderOf(context, accent)),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 560;
          final info = Row(
            children: [
              Icon(Icons.play_circle_outline_rounded, size: 22, color: accent),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Resume: ${draft.examTitle}',
                      style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      draft.studyMode
                          ? '${draft.selectedAnswers.length}/${draft.questionIds.length} answered · Study Mode'
                          : '${draft.selectedAnswers.length}/${draft.questionIds.length} answered · ${_formatRemaining(draft.secondsLeft)} left',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          );

          final buttons = Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(onPressed: onDiscard, child: const Text('Discard')),
              FilledButton.icon(
                onPressed: onResume,
                icon: const Icon(Icons.play_arrow_rounded, size: 16),
                label: const Text('Resume'),
              ),
            ],
          );

          if (wide) {
            return Row(
              children: [
                Expanded(child: info),
                const SizedBox(width: 12),
                buttons,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              info,
              const SizedBox(height: 10),
              buttons,
            ],
          );
        },
      ),
    );
  }
}

class _DailyFocusCard extends StatelessWidget {
  final int todayQs;
  final int dailyGoal;
  final int streakDays;
  final int mistakeCount;
  final int overdueCount;
  final bool busy;
  final VoidCallback onStartSmartDrill;
  final VoidCallback onOpenProfile;

  const _DailyFocusCard({
    required this.todayQs,
    required this.dailyGoal,
    required this.streakDays,
    required this.mistakeCount,
    required this.overdueCount,
    required this.busy,
    required this.onStartSmartDrill,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppColors.accentOf(context);
    final muted = AppColors.mutedOf(context);
    final progress = dailyGoal == 0 ? 0.0 : (todayQs / dailyGoal).clamp(0.0, 1.0);
    final reached = todayQs >= dailyGoal;

    final blendSummary = mistakeCount > 0 && overdueCount > 0
        ? 'Blends your $mistakeCount mistakes + $overdueCount overdue high-yield topics'
        : overdueCount > 0
            ? 'Targets your $overdueCount overdue high-yield CEE topics + unseen MCQs'
            : 'Balanced 15-Q mix across all 5 MEC CEE subjects';

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 600;
            final left = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      "Today's Study Plan",
                      style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
                    ),
                    StudioTagPill(
                      icon: Icons.local_fire_department_outlined,
                      label: '$streakDays-day streak',
                      tone: streakDays > 0 ? StudioTagTone.warning : StudioTagTone.neutral,
                      mono: true,
                    ),
                    GestureDetector(
                      onTap: onOpenProfile,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: StudioTagPill(
                          label: '$todayQs / $dailyGoal Qs today',
                          tone: reached ? StudioTagTone.success : StudioTagTone.primary,
                          mono: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(3),
                  backgroundColor: AppColors.canvasOf(context),
                  color: reached ? AppColors.success : accent,
                ),
                const SizedBox(height: 6),
                Text(
                  blendSummary,
                  style: TextStyle(fontSize: 12.5, color: muted),
                ),
              ],
            );

            final cta = OutlinedButton.icon(
              onPressed: busy ? null : onStartSmartDrill,
              icon: busy
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: accent),
                    )
                  : Icon(Icons.auto_awesome_outlined, size: 16, color: accent),
              label: const Text('Smart Daily Drill'),
            );

            if (wide) {
              return Row(
                children: [
                  Expanded(child: left),
                  const SizedBox(width: 18),
                  cta,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                left,
                const SizedBox(height: 12),
                cta,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MetricCellData {
  final String label;
  final String value;
  final String actionHint;
  final bool highlight;
  final VoidCallback onTap;

  const _MetricCellData({
    required this.label,
    required this.value,
    required this.actionHint,
    this.highlight = false,
    required this.onTap,
  });
}

class _InlineMetricRail extends StatelessWidget {
  final List<_MetricCellData> items;

  const _InlineMetricRail({required this.items});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.primaryDark : AppColors.primary;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;

    Widget buildCell(_MetricCellData item) {
      return StudioHoverRow(
        onTap: item.onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.label,
                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(Icons.arrow_forward_rounded, size: 13, color: muted),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              item.value,
              style: AppColors.mono(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: item.highlight ? AppColors.warning : theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.actionHint,
              style: TextStyle(fontSize: 11.5, color: accent, fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 660) {
            return IntrinsicHeight(
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    Expanded(child: buildCell(items[i])),
                    if (i < items.length - 1)
                      VerticalDivider(width: 1, thickness: 1, color: theme.dividerColor),
                  ],
                ],
              ),
            );
          }

          return Column(
            children: [
              IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(child: buildCell(items[0])),
                    VerticalDivider(width: 1, thickness: 1, color: theme.dividerColor),
                    Expanded(child: buildCell(items[1])),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: theme.dividerColor),
              IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(child: buildCell(items[2])),
                    VerticalDivider(width: 1, thickness: 1, color: theme.dividerColor),
                    Expanded(child: buildCell(items[3])),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ExamSetRow extends StatelessWidget {
  final ExamSet examSet;
  final bool studyMode;

  const _ExamSetRow({required this.examSet, required this.studyMode});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tagLabel = switch (examSet.setType) {
      'past_paper' => 'Past paper',
      'predicted_mock' => 'Predicted',
      _ => 'Drill',
    };
    final tagBg = isDark ? AppColors.darkSidebar : AppColors.sidebar;
    final tagFg = examSet.setType == 'predicted_mock'
        ? AppColors.warning
        : (isDark ? AppColors.darkMuted : AppColors.inkSecondary);
    final route = studyMode ? '/exam/${examSet.id}?mode=study' : '/exam/${examSet.id}';

    return StudioHoverRow(
      onTap: () => context.push(route),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      child: LayoutBuilder(
        builder: (context, c) {
          final compact = c.maxWidth < 580;
          final meta = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    examSet.title,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: tagBg,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Text(
                      tagLabel,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: tagFg),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                examSet.description,
                style: theme.textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          );

          final actionButton = OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () => context.push(route),
            child: Text(studyMode ? 'Study' : 'Start'),
          );

          final countText = Text(
            studyMode
                ? '${examSet.questionCount} Qs · Untimed'
                : '${examSet.questionCount} Qs · ${examSet.durationMinutes}m',
            style: AppColors.mono(
              fontSize: 12,
              color: isDark ? AppColors.darkMuted : AppColors.muted,
            ),
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                meta,
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [countText, actionButton],
                ),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: meta),
              const SizedBox(width: 16),
              countText,
              const SizedBox(width: 14),
              actionButton,
            ],
          );
        },
      ),
    );
  }
}

class _SubjectInfo {
  final String name;
  final int ceeMarks;
  final IconData icon;

  const _SubjectInfo(this.name, this.ceeMarks, this.icon);
}

class _SubjectMatrixCard extends ConsumerWidget {
  final bool studyMode;

  const _SubjectMatrixCard({required this.studyMode});

  static const _subjects = [
    _SubjectInfo('Physics', 50, Icons.bolt_outlined),
    _SubjectInfo('Chemistry', 50, Icons.science_outlined),
    _SubjectInfo('Botany', 40, Icons.eco_outlined),
    _SubjectInfo('Zoology', 40, Icons.biotech_outlined),
    _SubjectInfo('MAT', 20, Icons.psychology_outlined),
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
        final searchCtrl = TextEditingController();
        var query = '';
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final theme = Theme.of(sheetCtx);
            final filteredEntries = query.isEmpty
                ? entries
                : entries.where((e) {
                    final q = query.toLowerCase();
                    return e.key.toLowerCase().contains(q) ||
                        e.value.first.chapterName.toLowerCase().contains(q);
                  }).toList();

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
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
                          Icon(subject.icon, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${subject.name} topics (${filteredEntries.length})',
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
                            child: const Text('Study all'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      StudioSearchField(
                        controller: searchCtrl,
                        hintText: 'Search ${subject.name} topics or chapters...',
                        onChanged: (v) => setSheetState(() => query = v.trim()),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: filteredEntries.isEmpty
                            ? Center(
                                child: Text(
                                  'No topics match "$query".',
                                  style: theme.textTheme.bodySmall,
                                ),
                              )
                            : ListView.separated(
                                controller: controller,
                                itemCount: filteredEntries.length,
                                separatorBuilder: (_, __) =>
                                    Divider(height: 1, color: theme.dividerColor),
                                itemBuilder: (_, idx) {
                                  final entry = filteredEntries[idx];
                                  final qs = entry.value;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 10),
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
                                                  fontSize: 14,
                                                ),
                                              ),
                                              Text(
                                                '${qs.first.chapterName} · ${qs.length} Q${qs.length == 1 ? '' : 's'}',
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
                                        const SizedBox(width: 4),
                                        OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 7,
                                            ),
                                            visualDensity: VisualDensity.compact,
                                          ),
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
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allAsync = ref.watch(allPublishedQuestionsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;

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
        return Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < _subjects.length; i++) ...[
                Builder(
                  builder: (context) {
                    final sub = _subjects[i];
                    final subQs = all.where((q) => q.subjectName == sub.name).toList();
                    final topicCount = subQs.map((q) => q.conceptName).toSet().length;

                    return StudioHoverRow(
                      onTap: subQs.isEmpty
                          ? null
                          : () => _launchQuestions(
                                context,
                                ref,
                                studyMode
                                    ? '${sub.name} Untimed Study (${subQs.length} Qs)'
                                    : '${sub.name} 20-Q Timed Drill',
                                subQs,
                                studyMode: studyMode,
                                maxCount: studyMode ? null : 20,
                              ),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final compact = c.maxWidth < 580;
                          final left = Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: isDark ? AppColors.darkSidebar : AppColors.sidebar,
                                  borderRadius: BorderRadius.circular(7.5),
                                  border: Border.all(color: theme.dividerColor),
                                ),
                                child: Icon(
                                  sub.icon,
                                  size: 16,
                                  color: isDark ? AppColors.darkInk : AppColors.inkSecondary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(sub.name, style: theme.textTheme.titleMedium),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${sub.ceeMarks} marks',
                                          style: AppColors.mono(fontSize: 11.5, color: muted),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '${subQs.length} MCQs across $topicCount topics',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );

                          final buttons = Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              TextButton(
                                onPressed: subQs.isEmpty
                                    ? null
                                    : () => _openTopicSheet(context, ref, sub, subQs),
                                child: const Text('Topics'),
                              ),
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: subQs.isEmpty
                                    ? null
                                    : () => _launchQuestions(
                                          context,
                                          ref,
                                          studyMode
                                              ? '${sub.name} Untimed Study (${subQs.length} Qs)'
                                              : '${sub.name} 20-Q Timed Drill',
                                          subQs,
                                          studyMode: studyMode,
                                          maxCount: studyMode ? null : 20,
                                        ),
                                child: Text(studyMode ? 'Study all' : '20-Q drill'),
                              ),
                            ],
                          );

                          if (compact) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                left,
                                const SizedBox(height: 10),
                                buttons,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: left),
                              const SizedBox(width: 12),
                              buttons,
                            ],
                          );
                        },
                      ),
                    );
                  },
                ),
                if (i < _subjects.length - 1)
                  Divider(height: 1, thickness: 1, color: theme.dividerColor),
              ],
            ],
          ),
        );
      },
    );
  }
}
