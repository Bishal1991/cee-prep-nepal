import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app.dart';
import '../../core/config.dart';
import '../../core/models.dart';
import '../../core/repository.dart';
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 840;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final accent = isDark ? AppColors.primaryDark : AppColors.primary;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '+',
                    style: TextStyle(
                      color: isDark ? AppColors.darkCanvas : Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      height: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'CEE Prep Nepal',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
            actions: [
              if (isDesktop)
                TextButton.icon(
                  onPressed: () => showFeedbackDialog(context),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  label: const Text('Feedback'),
                )
              else
                IconButton(
                  tooltip: 'Send feedback',
                  onPressed: () => showFeedbackDialog(context),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
                ),
              IconButton(
                tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
                onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
                icon: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  size: 20,
                ),
              ),
              if (AppConfig.isSupabaseConfigured)
                Builder(
                  builder: (context) {
                    final authAsync = ref.watch(authStateProvider);
                    final user = authAsync.valueOrNull ??
                        Supabase.instance.client.auth.currentUser;
                    final profile = ref.watch(studentProfileProvider);
                    final metaName =
                        (user?.userMetadata?['full_name'] as String?)?.trim();
                    final label = profile.displayName.isNotEmpty
                        ? profile.displayName
                        : (metaName != null && metaName.isNotEmpty)
                            ? metaName.split(' ').first
                            : (user?.email ?? 'Profile').split('@').first;
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: user != null
                          ? ActionChip(
                              avatar: Icon(
                                Icons.cloud_done_outlined,
                                size: 15,
                                color: accent,
                              ),
                              label: Text(
                                label,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                              onPressed: () => context.push('/profile'),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Profile & goals',
                                  onPressed: () => context.push('/profile'),
                                  icon: const Icon(Icons.account_circle_outlined, size: 21),
                                ),
                                TextButton(
                                  onPressed: () => showAuthDialog(context),
                                  child: const Text('Sign in'),
                                ),
                              ],
                            ),
                    );
                  },
                ),
              if (!AppConfig.isSupabaseConfigured)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Profile & goals',
                        onPressed: () => context.push('/profile'),
                        icon: const Icon(Icons.account_circle_outlined, size: 21),
                      ),
                      const SizedBox(width: 4),
                      Tooltip(
                        message: 'Local sample MEC CEE data active.',
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.primaryDark.withValues(alpha: 0.14)
                                : AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.primaryDark.withValues(alpha: 0.35)
                                  : AppColors.primaryBorder,
                            ),
                          ),
                          child: Text(
                            'Demo',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: accent,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          body: Row(
            children: [
              if (isDesktop)
                NavigationRail(
                  selectedIndex: currentIndex,
                  onDestinationSelected: _goToTab,
                  extended: constraints.maxWidth >= 1140,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  indicatorColor: isDark
                      ? AppColors.primaryDark.withValues(alpha: 0.16)
                      : AppColors.primarySoft,
                  destinations: [
                    NavigationRailDestination(
                      icon: const Icon(Icons.play_circle_outline_rounded, size: 20),
                      selectedIcon: Icon(Icons.play_circle_rounded, size: 20, color: accent),
                      label: const Text('Practice'),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.radar_outlined, size: 20),
                      selectedIcon: Icon(Icons.radar_rounded, size: 20, color: accent),
                      label: const Text('Focus Topics'),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.menu_book_outlined, size: 20),
                      selectedIcon: Icon(Icons.menu_book_rounded, size: 20, color: accent),
                      label: const Text('Past Papers'),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.history_edu_outlined, size: 20),
                      selectedIcon: Icon(Icons.history_edu_rounded, size: 20, color: accent),
                      label: const Text('Review'),
                    ),
                  ],
                ),
              if (isDesktop) VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1020),
                    child: navigationShell,
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: isDesktop
              ? null
              : NavigationBar(
                  selectedIndex: currentIndex,
                  onDestinationSelected: _goToTab,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  indicatorColor: isDark
                      ? AppColors.primaryDark.withValues(alpha: 0.16)
                      : AppColors.primarySoft,
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.play_circle_outline_rounded),
                      selectedIcon: Icon(Icons.play_circle_rounded, color: accent),
                      label: 'Practice',
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.radar_outlined),
                      selectedIcon: Icon(Icons.radar_rounded, color: accent),
                      label: 'Topics',
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.menu_book_outlined),
                      selectedIcon: Icon(Icons.menu_book_rounded, color: accent),
                      label: 'Papers',
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.history_edu_outlined),
                      selectedIcon: Icon(Icons.history_edu_rounded, color: accent),
                      label: 'Review',
                    ),
                  ],
                ),
        );
      },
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

  @override
  Widget build(BuildContext context) {
    final setsAsync = ref.watch(examSetsProvider);
    final insightsAsync = ref.watch(conceptInsightsProvider);
    final roiAsync = ref.watch(roiRadarProvider);
    final allQsAsync = ref.watch(allPublishedQuestionsProvider);
    final mistakesAsync = ref.watch(mistakeQuestionsProvider);
    final attempts = ref.watch(attemptHistoryProvider);

    final overdueCount = insightsAsync.valueOrNull?.where((c) => c.isOverdue).length ?? 0;
    final attemptedTotal = roiAsync.valueOrNull
            ?.fold<int>(0, (sum, item) => sum + item.attemptedCount) ??
        0;
    final mistakeCount = mistakesAsync.valueOrNull?.length ?? 0;
    final totalBankCount = allQsAsync.valueOrNull?.length ?? 680;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 48),
      children: [
        // 1. Focused Header
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 700;
            final headingBlock = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Practice',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontSize: wide ? 28 : 24,
                  ),
                ),
                const SizedBox(height: 6),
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
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: Text(attempts.isEmpty ? 'Start 15-min diagnostic' : 'Quick 15-min drill'),
                ),
                OutlinedButton.icon(
                  onPressed: () => showCustomMockBuilder(context),
                  icon: const Icon(Icons.tune_rounded, size: 17),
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
        const SizedBox(height: 22),

        // 2. Live Progress Strip (Purely real student metrics)
        _InlineMetricRail(
          items: [
            _MetricCellData(
              label: 'Questions practiced',
              value: '$attemptedTotal / $totalBankCount',
              actionHint: 'See focus topics',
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
              actionHint: 'Past papers & logs',
              onTap: attempts.isEmpty ? widget.onOpenPastPapers : widget.onOpenHistory,
            ),
          ],
        ),
        const SizedBox(height: 32),

        // 3. Practice & Mock Sets with Single Mode Toggle
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 660;
            final title = Text('Mock & Past Paper Sets', style: theme.textTheme.titleLarge);
            final modeToggle = SegmentedButton<bool>(
              style: ButtonStyle(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.timer_outlined, size: 15),
                  label: Text('Timed Exam'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.menu_book_rounded, size: 15),
                  label: Text('Study Mode'),
                ),
              ],
              selected: {_studyMode},
              onSelectionChanged: (s) => setState(() => _studyMode = s.first),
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
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final item in const [
              ('all', 'All'),
              ('past_paper', 'Past papers'),
              ('predicted_mock', 'Predicted'),
              ('high_yield_drill', 'Drills'),
            ])
              ChoiceChip(
                label: Text(item.$2),
                selected: _setFilter == item.$1,
                onSelected: (_) => setState(() => _setFilter = item.$1),
              ),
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
        const SizedBox(height: 32),

        // 4. Subject Practice Matrix
        Row(
          children: [
            Expanded(
              child: Text('Practice by Subject', style: theme.textTheme.titleLarge),
            ),
            TextButton.icon(
              onPressed: () => showCustomMockBuilder(context),
              icon: const Icon(Icons.tune_rounded, size: 16),
              label: const Text('Multi-subject mix'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _SubjectMatrixCard(studyMode: _studyMode),
        const SizedBox(height: 32),

        // 5. Quiet Hairline Footer Strip
        Divider(height: 1, color: theme.dividerColor),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 10,
          children: [
            Text(
              'MEC CEE 200-mark blueprint: Physics 50 · Chemistry 50 · Botany 40 · Zoology 40 · MAT 20',
              style: theme.textTheme.bodySmall,
            ),
            TextButton.icon(
              onPressed: () => showFeedbackDialog(context),
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
              label: const Text('Send feedback'),
            ),
          ],
        ),
      ],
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

    Widget buildCell(_MetricCellData item) {
      return InkWell(
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.label,
                      style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: isDark ? AppColors.darkMuted : AppColors.muted,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item.value,
                style: AppColors.mono(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: item.highlight
                      ? AppColors.warning
                      : theme.colorScheme.onSurface,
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
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 680) {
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
    final tagBg = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final tagFg = examSet.setType == 'predicted_mock'
        ? AppColors.warning
        : (isDark ? AppColors.darkMuted : AppColors.inkSecondary);
    final route = studyMode ? '/exam/${examSet.id}?mode=study' : '/exam/${examSet.id}';

    return InkWell(
      onTap: () => context.push(route),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: LayoutBuilder(
          builder: (context, c) {
            final compact = c.maxWidth < 600;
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
                      style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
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
                const SizedBox(height: 3),
                Text(
                  examSet.description,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            );

            final actionButton = FilledButton.tonal(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => context.push(route),
              child: Text(studyMode ? 'Study' : 'Start'),
            );

            final controls = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  studyMode
                      ? '${examSet.questionCount} Qs · Untimed'
                      : '${examSet.questionCount} Qs · ${examSet.durationMinutes}m',
                  style: AppColors.mono(
                    fontSize: 12,
                    color: isDark ? AppColors.darkMuted : AppColors.muted,
                  ),
                ),
                const SizedBox(width: 14),
                actionButton,
              ],
            );

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  meta,
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        studyMode
                            ? '${examSet.questionCount} Qs · Untimed'
                            : '${examSet.questionCount} Qs · ${examSet.durationMinutes}m',
                        style: AppColors.mono(
                          fontSize: 12,
                          color: isDark ? AppColors.darkMuted : AppColors.muted,
                        ),
                      ),
                      actionButton,
                    ],
                  ),
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: meta),
                const SizedBox(width: 16),
                controls,
              ],
            );
          },
        ),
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
                      Icon(subject.icon, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${subject.name} topics (${entries.length})',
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
                  Expanded(
                    child: ListView.separated(
                      controller: controller,
                      itemCount: entries.length,
                      separatorBuilder: (_, __) => Divider(height: 1, color: theme.dividerColor),
                      itemBuilder: (_, idx) {
                        final entry = entries[idx];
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
                                      '${qs.first.chapterName}  •  ${qs.length} Q${qs.length == 1 ? '' : 's'}',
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
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () => launchFromSheet(
                                  sheetCtx,
                                  '${entry.key} (Timed Drill)',
                                  qs,
                                  studyMode: false,
                                ),
                                child: const Text('Timed drill'),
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

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final compact = c.maxWidth < 600;
                          final left = Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: isDark ? AppColors.darkCanvas : AppColors.canvas,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: theme.dividerColor),
                                ),
                                child: Icon(
                                  sub.icon,
                                  size: 18,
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
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              TextButton(
                                onPressed: subQs.isEmpty
                                    ? null
                                    : () => _openTopicSheet(context, ref, sub, subQs),
                                child: const Text('Topics'),
                              ),
                              FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
