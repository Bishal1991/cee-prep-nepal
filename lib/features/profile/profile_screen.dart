import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _syncing = false;

  static const _programs = <(String, int)>[
    ('MBBS (Scholarship)', 165),
    ('MBBS (Paying)', 135),
    ('BDS', 130),
    ('BSc Nursing', 120),
    ('BPH / Allied', 115),
  ];

  static const _dailyGoals = [20, 40, 60, 100];

  static const _subjects = <(String, int, IconData)>[
    ('Physics', 50, Icons.bolt_outlined),
    ('Chemistry', 50, Icons.science_outlined),
    ('Botany', 40, Icons.eco_outlined),
    ('Zoology', 40, Icons.biotech_outlined),
    ('MAT', 20, Icons.psychology_outlined),
  ];

  Future<void> _saveProfile(StudentProfile next) async {
    await ref.read(ceeRepositoryProvider).updateProfile(next);
    ref.read(roiRefreshTickProvider.notifier).state++;
  }

  Future<void> _syncNow() async {
    setState(() => _syncing = true);
    try {
      await ref.read(ceeRepositoryProvider).syncFromSupabase();
      ref.read(roiRefreshTickProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progress synced with your account.')),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _signOut() async {
    await Supabase.instance.client.auth.signOut();
    ref.read(roiRefreshTickProvider.notifier).state++;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Signed out. Local progress remains saved on this device.')),
    );
  }

  Future<void> _editNameDialog(StudentProfile profile, String fallbackName) async {
    final ctrl = TextEditingController(
      text: profile.displayName.isNotEmpty ? profile.displayName : fallbackName,
    );
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return Dialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: theme.dividerColor),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Edit display name', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    'Shown on your study profile on this device.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
                    decoration: InputDecoration(
                      labelText: 'Your name',
                      hintText: 'e.g. Aarav Shrestha',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    ctrl.dispose();
    if (result != null) {
      await _saveProfile(profile.copyWith(displayName: result));
    }
  }

  Future<void> _openBackupDialog() async {
    final repo = ref.read(ceeRepositoryProvider);
    final exportedJson = repo.exportBackupJson();
    final importCtrl = TextEditingController();
    String? importError;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final theme = Theme.of(ctx);
            return Dialog(
              backgroundColor: theme.colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: theme.dividerColor),
              ),
              insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Backup & Restore Progress',
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Copy your complete study backup (attempts, mistakes, bookmarks, personal notes, and goals) to move across browsers or devices.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: exportedJson));
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('Backup JSON copied to clipboard.'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('Copy Backup JSON to Clipboard'),
                      ),
                      const SizedBox(height: 18),
                      Divider(height: 1, color: theme.dividerColor),
                      const SizedBox(height: 16),
                      Text(
                        'Restore from Backup JSON',
                        style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: importCtrl,
                        maxLines: 5,
                        style: AppColors.mono(fontSize: 11.5),
                        decoration: const InputDecoration(
                          hintText: 'Paste your exported CEE Prep JSON backup here...',
                        ),
                      ),
                      if (importError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          importError!,
                          style: const TextStyle(color: AppColors.danger, fontSize: 12),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Close'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            onPressed: () async {
                              final raw = importCtrl.text.trim();
                              if (raw.isEmpty) {
                                setDialogState(() => importError = 'Paste a backup JSON first.');
                                return;
                              }
                              try {
                                await repo.importBackupJson(raw);
                                ref.read(roiRefreshTickProvider.notifier).state++;
                                if (!ctx.mounted) return;
                                Navigator.of(ctx).pop();
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Study progress restored successfully.'),
                                  ),
                                );
                              } catch (_) {
                                setDialogState(
                                  () => importError = 'Invalid backup JSON. Check that you pasted the full text.',
                                );
                              }
                            },
                            icon: const Icon(Icons.restore_rounded, size: 16),
                            label: const Text('Restore Backup'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
    importCtrl.dispose();
  }

  Future<void> _confirmResetProgress() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset local progress?'),
        content: const Text(
          'This clears your attempt history, mistake bank, and bookmarks stored on this device. Your profile goals stay intact.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset progress'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(ceeRepositoryProvider).resetLocalProgress();
      ref.read(roiRefreshTickProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Local progress reset.')),
      );
    }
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

  Map<String, ({int correct, int total})> _computeSubjectMastery(
    List<AttemptRecord> attempts,
    List<RoiItem> roiItems,
  ) {
    final map = <String, ({int correct, int total})>{};
    for (final a in attempts) {
      for (final entry in a.subjectScores.entries) {
        final prev = map[entry.key] ?? (correct: 0, total: 0);
        map[entry.key] = (
          correct: prev.correct + entry.value.correct,
          total: prev.total + entry.value.total,
        );
      }
    }
    if (map.isEmpty) {
      for (final item in roiItems) {
        if (item.attemptedCount == 0) continue;
        final sub = item.concept.subjectName;
        final prev = map[sub] ?? (correct: 0, total: 0);
        final right = (item.accuracy * item.attemptedCount).round();
        map[sub] = (
          correct: prev.correct + right,
          total: prev.total + item.attemptedCount,
        );
      }
    }
    return map;
  }

  Future<void> _practiceSubject(String subjectName) async {
    final all = await ref.read(ceeRepositoryProvider).fetchAllPublishedQuestions();
    if (!mounted) return;
    final subQs = all.where((q) => q.subjectName == subjectName).toList()..shuffle();
    if (subQs.isEmpty) return;
    final picked = subQs.take(20).toList();
    final config = CustomMockConfig(
      title: '$subjectName Focus Drill (${picked.length} Qs)',
      questionCount: picked.length,
      durationMinutes: picked.length.clamp(10, 30),
      negativeMark: 0.25,
      shuffle: true,
      studyMode: false,
      explicitQuestions: picked,
    );
    ref.read(activeCustomMockProvider.notifier).state = config;
    context.push('/exam/custom', extra: config);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.primaryDark : AppColors.primary;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;

    final authAsync = ref.watch(authStateProvider);
    final user = AppConfig.isSupabaseConfigured
        ? (authAsync.valueOrNull ?? Supabase.instance.client.auth.currentUser)
        : null;

    final profile = ref.watch(studentProfileProvider);
    final attempts = ref.watch(attemptHistoryProvider);
    final roiItems = ref.watch(roiRadarProvider).valueOrNull ?? const <RoiItem>[];
    final mistakes = ref.watch(mistakeQuestionsProvider).valueOrNull ?? const <Question>[];
    final bookmarks = ref.watch(bookmarkedQuestionsProvider).valueOrNull ?? const <Question>[];

    // Derive identity
    final email = user?.email;
    final metaName = (user?.userMetadata?['full_name'] as String?)?.trim();
    final avatarUrl = (user?.userMetadata?['avatar_url'] as String?)?.trim();
    final provider = (user?.appMetadata['provider'] as String?) ?? 'email';

    final fallbackName = (metaName != null && metaName.isNotEmpty)
        ? metaName
        : (email != null && email.contains('@') ? email.split('@').first : 'CEE Aspirant');
    final displayName = profile.displayName.isNotEmpty ? profile.displayName : fallbackName;
    final initials = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();

    // Derive real metrics
    final totalCorrect = attempts.fold<int>(0, (s, a) => s + a.correct);
    final totalAttemptedFromMocks = attempts.fold<int>(0, (s, a) => s + a.totalQuestions);
    final totalFromRoi = roiItems.fold<int>(0, (s, i) => s + i.attemptedCount);
    final totalAnswered = totalAttemptedFromMocks > 0 ? totalAttemptedFromMocks : totalFromRoi;

    double? overallAccuracy;
    if (totalAttemptedFromMocks > 0) {
      overallAccuracy = totalCorrect / totalAttemptedFromMocks;
    } else if (totalFromRoi > 0) {
      final roiCorrect = roiItems.fold<double>(0, (s, i) => s + (i.accuracy * i.attemptedCount));
      overallAccuracy = roiCorrect / totalFromRoi;
    }

    final projectedScore = overallAccuracy != null ? (overallAccuracy * 200).round() : null;
    final streakDays = _computeStreakDays(attempts);
    final todayQs = _questionsAnsweredToday(attempts);
    final subjectMap = _computeSubjectMastery(attempts, roiItems);

    String? strongestSub;
    String? weakestSub;
    double bestAcc = -1;
    double worstAcc = 2;
    for (final entry in subjectMap.entries) {
      if (entry.value.total == 0) continue;
      final acc = entry.value.correct / entry.value.total;
      if (acc > bestAcc) {
        bestAcc = acc;
        strongestSub = entry.key;
      }
      if (acc < worstAcc) {
        worstAcc = acc;
        weakestSub = entry.key;
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded, size: 20),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: const Text(
          'Profile',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 56),
            children: [
              // 1. Editorial Identity & CEE Readiness Hero
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final wide = c.maxWidth >= 640;

                      final identity = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _AvatarBadge(
                                initials: initials.isEmpty ? 'C' : initials,
                                imageUrl: avatarUrl,
                                accent: accent,
                                isDark: isDark,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            displayName,
                                            style: theme.textTheme.headlineSmall?.copyWith(
                                              fontSize: 22,
                                              letterSpacing: -0.5,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        IconButton(
                                          tooltip: 'Edit name',
                                          visualDensity: VisualDensity.compact,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                            minWidth: 28,
                                            minHeight: 28,
                                          ),
                                          onPressed: () => _editNameDialog(profile, fallbackName),
                                          icon: Icon(
                                            Icons.edit_outlined,
                                            size: 16,
                                            color: muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      email ?? 'Studying locally on this device',
                                      style: theme.textTheme.bodySmall,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _StatusChip(
                                icon: user != null
                                    ? Icons.cloud_done_outlined
                                    : Icons.devices_outlined,
                                label: user != null
                                    ? 'Official sets & goals synced (${provider == 'google' ? 'Google' : 'Email'})'
                                    : 'Local storage',
                                color: user != null ? AppColors.success : muted,
                                bg: user != null
                                    ? (isDark
                                        ? AppColors.success.withValues(alpha: 0.14)
                                        : AppColors.successSoft)
                                    : (isDark ? AppColors.darkCanvas : AppColors.canvas),
                                borderColor: user != null
                                    ? AppColors.success.withValues(alpha: 0.3)
                                    : theme.dividerColor,
                              ),
                              _StatusChip(
                                icon: Icons.flag_outlined,
                                label: profile.targetProgram,
                                color: accent,
                                bg: isDark
                                    ? AppColors.primaryDark.withValues(alpha: 0.14)
                                    : AppColors.primarySoft,
                                borderColor: isDark
                                    ? AppColors.primaryDark.withValues(alpha: 0.32)
                                    : AppColors.primaryBorder,
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              if (user == null && AppConfig.isSupabaseConfigured)
                                FilledButton.icon(
                                  onPressed: () => showAuthDialog(context),
                                  icon: const Icon(Icons.login_rounded, size: 17),
                                  label: const Text('Sign in to sync'),
                                )
                              else if (user != null)
                                OutlinedButton.icon(
                                  onPressed: _syncing ? null : _syncNow,
                                  icon: _syncing
                                      ? SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: accent,
                                          ),
                                        )
                                      : const Icon(Icons.sync_rounded, size: 17),
                                  label: const Text('Sync now'),
                                ),
                              if (user != null)
                                TextButton.icon(
                                  onPressed: _signOut,
                                  icon: const Icon(Icons.logout_rounded, size: 16),
                                  label: const Text('Sign out'),
                                ),
                            ],
                          ),
                        ],
                      );

                      final readiness = _ReadinessDial(
                        projectedScore: projectedScore,
                        targetScore: profile.targetScore,
                        accent: accent,
                        isDark: isDark,
                      );

                      if (wide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(child: identity),
                            const SizedBox(width: 24),
                            Container(
                              width: 1,
                              height: 132,
                              color: theme.dividerColor,
                            ),
                            const SizedBox(width: 28),
                            readiness,
                          ],
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          identity,
                          const SizedBox(height: 20),
                          Divider(height: 1, color: theme.dividerColor),
                          const SizedBox(height: 20),
                          Center(child: readiness),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. 4-Cell Monospace Performance Strip
              _ProfileMetricStrip(
                cells: [
                  _ProfileMetricCell(
                    label: 'Overall accuracy',
                    value: overallAccuracy == null
                        ? '—'
                        : '${(overallAccuracy * 100).round()}%',
                    sub: totalAnswered == 0 ? 'No answers yet' : '$totalAnswered Qs attempted',
                  ),
                  _ProfileMetricCell(
                    label: 'Study streak',
                    value: '$streakDays ${streakDays == 1 ? 'day' : 'days'}',
                    sub: streakDays > 0 ? 'Keep momentum' : 'Start a drill today',
                    highlight: streakDays >= 3,
                  ),
                  _ProfileMetricCell(
                    label: "Today's pace",
                    value: '$todayQs / ${profile.dailyGoalQuestions}',
                    sub: todayQs >= profile.dailyGoalQuestions
                        ? 'Daily goal reached'
                        : '${profile.dailyGoalQuestions - todayQs} Qs to go',
                    progress: (todayQs / profile.dailyGoalQuestions).clamp(0.0, 1.0),
                  ),
                  _ProfileMetricCell(
                    label: 'Mistakes · Saved',
                    value: '${mistakes.length} · ${bookmarks.length}',
                    sub: 'Open Review',
                    onTap: () => context.go('/review'),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // 3. Subject Mastery Breakdown
              Row(
                children: [
                  Expanded(
                    child: Text('Subject Mastery', style: theme.textTheme.titleLarge),
                  ),
                  if (weakestSub != null && strongestSub != weakestSub)
                    TextButton.icon(
                      onPressed: () => _practiceSubject(weakestSub!),
                      icon: const Icon(Icons.play_arrow_rounded, size: 16),
                      label: Text('Drill $weakestSub'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < _subjects.length; i++) ...[
                      Builder(
                        builder: (context) {
                          final (name, marks, icon) = _subjects[i];
                          final stat = subjectMap[name];
                          final total = stat?.total ?? 0;
                          final acc = total == 0 ? null : stat!.correct / total;
                          final accPct = acc == null ? null : (acc * 100).round();

                          final (statusLabel, statusColor) = switch (accPct) {
                            null => ('Not started', muted),
                            >= 75 => ('Strong', AppColors.success),
                            >= 50 => ('Steady', accent),
                            _ => ('Needs focus', AppColors.warning),
                          };

                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: isDark ? AppColors.darkCanvas : AppColors.canvas,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: theme.dividerColor),
                                      ),
                                      child: Icon(
                                        icon,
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
                                              Text(
                                                name,
                                                style: theme.textTheme.titleMedium?.copyWith(
                                                  fontSize: 14.5,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                '$marks marks',
                                                style: AppColors.mono(fontSize: 11.5, color: muted),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            total == 0
                                                ? 'No questions attempted yet'
                                                : '${stat!.correct} / $total correct',
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          accPct == null ? '—' : '$accPct%',
                                          style: AppColors.mono(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: accPct == null
                                                ? muted
                                                : theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        Text(
                                          statusLabel,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: statusColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                LinearProgressIndicator(
                                  value: (acc ?? 0.0).clamp(0.0, 1.0),
                                  minHeight: 5,
                                  borderRadius: BorderRadius.circular(3),
                                  backgroundColor:
                                      isDark ? AppColors.darkCanvas : AppColors.canvas,
                                  color: acc == null ? theme.dividerColor : statusColor,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      if (i < _subjects.length - 1)
                        Divider(height: 1, thickness: 1, color: theme.dividerColor),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // 4. CEE Study Goals Card
              Text('Study Goals', style: theme.textTheme.titleLarge),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Target Program',
                        style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      StudioFilterBar<String>(
                        items: [for (final (prog, _) in _programs) (prog, prog)],
                        selected: profile.targetProgram,
                        onSelected: (prog) {
                          final match = _programs.firstWhere((p) => p.$1 == prog);
                          _saveProfile(
                            profile.copyWith(
                              targetProgram: match.$1,
                              targetScore: match.$2,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Text(
                            'Target CEE Score',
                            style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          Text(
                            '${profile.targetScore} / 200',
                            style: AppColors.mono(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: accent,
                          thumbColor: accent,
                          inactiveTrackColor: isDark ? AppColors.darkBorder : AppColors.border,
                        ),
                        child: Slider(
                          min: 100,
                          max: 195,
                          divisions: 19,
                          value: profile.targetScore.clamp(100, 195).toDouble(),
                          onChanged: (val) => _saveProfile(
                            profile.copyWith(targetScore: val.round()),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Daily Practice Goal',
                        style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      StudioFilterBar<int>(
                        items: [for (final goal in _dailyGoals) (goal, '$goal Qs / day')],
                        selected: profile.dailyGoalQuestions,
                        onSelected: (goal) => _saveProfile(
                          profile.copyWith(dailyGoalQuestions: goal),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // 5. Preferences & Data Management
              Text('Preferences & Data', style: theme.textTheme.titleLarge),
              const SizedBox(height: 10),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SwitchListTile.adaptive(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                      secondary: Icon(
                        isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                        size: 20,
                      ),
                      title: const Text(
                        'Dark appearance',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
                      ),
                      subtitle: const Text('Low-glare clinical slate for late-night study'),
                      value: isDark,
                      onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
                    ),
                    Divider(height: 1, thickness: 1, color: theme.dividerColor),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                      leading: const Icon(Icons.download_for_offline_outlined, size: 20),
                      title: const Text(
                        'Backup & restore progress (JSON)',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
                      ),
                      subtitle: const Text('Export or restore attempts, bookmarks, notes, and goals'),
                      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                      onTap: _openBackupDialog,
                    ),
                    Divider(height: 1, thickness: 1, color: theme.dividerColor),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                      leading: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
                      title: const Text(
                        'Send feedback',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
                      ),
                      subtitle: const Text('Suggest past papers, features, or report a bug'),
                      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                      onTap: () => showFeedbackDialog(context),
                    ),
                    Divider(height: 1, thickness: 1, color: theme.dividerColor),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                      leading: const Icon(
                        Icons.restart_alt_rounded,
                        size: 20,
                        color: AppColors.danger,
                      ),
                      title: const Text(
                        'Reset local progress',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14.5,
                          color: AppColors.danger,
                        ),
                      ),
                      subtitle: const Text('Clear attempts, mistakes, and bookmarks on this device'),
                      onTap: _confirmResetProgress,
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

class _AvatarBadge extends StatelessWidget {
  final String initials;
  final String? imageUrl;
  final Color accent;
  final bool isDark;

  const _AvatarBadge({
    required this.initials,
    required this.imageUrl,
    required this.accent,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? AppColors.primaryDark.withValues(alpha: 0.16)
        : AppColors.primarySoft;
    final border = isDark
        ? AppColors.primaryDark.withValues(alpha: 0.35)
        : AppColors.primaryBorder;

    Widget monogram() => Center(
          child: Text(
            initials,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: accent,
              letterSpacing: -0.5,
            ),
          ),
        );

    return Container(
      width: 56,
      height: 56,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: (imageUrl != null && imageUrl!.isNotEmpty)
          ? Image.network(
              imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => monogram(),
            )
          : monogram(),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final Color borderColor;

  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

class _ReadinessDial extends StatelessWidget {
  final int? projectedScore;
  final int targetScore;
  final Color accent;
  final bool isDark;

  const _ReadinessDial({
    required this.projectedScore,
    required this.targetScore,
    required this.accent,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;
    final trackColor = isDark ? AppColors.darkBorder : AppColors.border;
    final ratio = projectedScore == null
        ? 0.0
        : (projectedScore! / targetScore).clamp(0.0, 1.0);
    final gap = projectedScore == null ? null : targetScore - projectedScore!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 124,
          height: 124,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: ratio),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return CustomPaint(
                painter: _RingPainter(
                  progress: value,
                  color: (gap != null && gap <= 0) ? AppColors.success : accent,
                  trackColor: trackColor,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        projectedScore == null ? '—' : '$projectedScore',
                        style: AppColors.mono(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        'of $targetScore',
                        style: AppColors.mono(fontSize: 11.5, color: muted),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Text(
          projectedScore == null
              ? 'Projected CEE score'
              : gap! <= 0
                  ? 'On target for CEE'
                  : '+$gap marks to target',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: (gap != null && gap <= 0) ? AppColors.success : muted,
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final activePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color || old.trackColor != trackColor;
}

class _ProfileMetricCell {
  final String label;
  final String value;
  final String sub;
  final bool highlight;
  final double? progress;
  final VoidCallback? onTap;

  const _ProfileMetricCell({
    required this.label,
    required this.value,
    required this.sub,
    this.highlight = false,
    this.progress,
    this.onTap,
  });
}

class _ProfileMetricStrip extends StatelessWidget {
  final List<_ProfileMetricCell> cells;

  const _ProfileMetricStrip({required this.cells});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.primaryDark : AppColors.primary;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;

    Widget buildCell(_ProfileMetricCell cell) {
      final content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    cell.label,
                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (cell.onTap != null)
                  Icon(Icons.arrow_forward_rounded, size: 14, color: muted),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              cell.value,
              style: AppColors.mono(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: cell.highlight ? accent : theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            if (cell.progress != null) ...[
              LinearProgressIndicator(
                value: cell.progress!,
                minHeight: 4,
                borderRadius: BorderRadius.circular(2),
                backgroundColor: isDark ? AppColors.darkCanvas : AppColors.canvas,
                color: cell.progress! >= 1.0 ? AppColors.success : accent,
              ),
              const SizedBox(height: 4),
            ],
            Text(
              cell.sub,
              style: TextStyle(
                fontSize: 11.5,
                color: cell.onTap != null ? accent : muted,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
      return cell.onTap != null ? InkWell(onTap: cell.onTap, child: content) : content;
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth >= 680) {
            return IntrinsicHeight(
              child: Row(
                children: [
                  for (var i = 0; i < cells.length; i++) ...[
                    Expanded(child: buildCell(cells[i])),
                    if (i < cells.length - 1)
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
                    Expanded(child: buildCell(cells[0])),
                    VerticalDivider(width: 1, thickness: 1, color: theme.dividerColor),
                    Expanded(child: buildCell(cells[1])),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: theme.dividerColor),
              IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(child: buildCell(cells[2])),
                    VerticalDivider(width: 1, thickness: 1, color: theme.dividerColor),
                    Expanded(child: buildCell(cells[3])),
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
