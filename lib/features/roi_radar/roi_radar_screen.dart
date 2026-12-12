import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app.dart';
import '../../core/models.dart';
import '../../core/repository.dart';

class RoiRadarScreen extends ConsumerWidget {
  final VoidCallback? onStartDiagnostic;

  const RoiRadarScreen({super.key, this.onStartDiagnostic});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roiAsync = ref.watch(roiRadarProvider);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('Personal ROI Study Radar', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Priority = Exam Probability × (1 − Your Accuracy). Focus on the top items for the fastest CEE score jump.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 18),
        roiAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('Error loading ROI radar: $e'),
          data: (items) {
            final hasAttempts = items.any((i) => i.attemptedCount > 0);
            return Column(
              children: [
                if (!hasAttempts)
                  Card(
                    margin: const EdgeInsets.only(bottom: 18),
                    color: AppColors.primarySoft.withValues(alpha: 0.45),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          const Icon(Icons.radar, size: 28, color: AppColors.primary),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Personalize Your Radar',
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Showing baseline high-yield order. Complete one quick drill to factor in your accuracy.',
                                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          if (onStartDiagnostic != null) ...[
                            const SizedBox(width: 12),
                            FilledButton(
                              onPressed: onStartDiagnostic,
                              child: const Text('Start Drill'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ...items.map((item) {
                  final roiPct = (item.roiScore * 100).round();
                  final accPct = (item.accuracy * 100).round();
                  final isUrgent = roiPct >= 75;
                  final accent = isUrgent ? AppColors.danger : AppColors.primary;
                  final softBg = isUrgent ? AppColors.dangerSoft : AppColors.primarySoft;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.concept.conceptName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: softBg,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'ROI $roiPct',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                      color: accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.concept.subjectName} • ${item.concept.chapterName}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 10),
                            LinearProgressIndicator(
                              value: item.roiScore.clamp(0.0, 1.0),
                              minHeight: 7,
                              borderRadius: BorderRadius.circular(4),
                              backgroundColor: AppColors.canvas,
                              color: accent,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: 12,
                                    runSpacing: 4,
                                    children: [
                                      Text(
                                        'Exam Prob: ${(item.concept.predictionScore * 100).round()}%',
                                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                                      ),
                                      Text(
                                        item.attemptedCount == 0
                                            ? 'Not attempted yet'
                                            : 'Your Accuracy: $accPct% (${item.attemptedCount} Qs)',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () async {
                                    final qs = await ref
                                        .read(ceeRepositoryProvider)
                                        .fetchQuestionsForConcept(item.concept.id);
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
                                      title: '${item.concept.conceptName} Study',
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
                                  icon: const Icon(Icons.play_arrow_rounded, size: 16),
                                  label: const Text('Practice Topic'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ],
    );
  }
}
