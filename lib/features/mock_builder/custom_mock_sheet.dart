import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app.dart';
import '../../core/models.dart';
import '../../core/repository.dart';
import '../../core/widgets/studio_ui.dart';

Future<void> showCustomMockBuilder(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _CustomMockBuilderSheet(),
  );
}

class _CustomMockBuilderSheet extends ConsumerStatefulWidget {
  const _CustomMockBuilderSheet();

  @override
  ConsumerState<_CustomMockBuilderSheet> createState() => _CustomMockBuilderSheetState();
}

class _CustomMockBuilderSheetState extends ConsumerState<_CustomMockBuilderSheet> {
  static const _allSubjects = ['Physics', 'Chemistry', 'Botany', 'Zoology', 'MAT'];
  static const _boardLabels = <String, String>{
    'MEC_CEE': 'MEC CEE',
    'IOM': 'IOM',
    'BPKIHS': 'BPKIHS',
    'MOE': 'MOE',
    'KU': 'KU',
  };

  final Set<String> _selectedSubjects = {};
  final Set<String> _selectedChapters = {};
  final Set<String> _selectedConcepts = {};
  final Set<String> _selectedBoards = {};
  final Set<int> _selectedYears = {};
  MockSourceFilter _sourceFilter = MockSourceFilter.all;
  int _questionCount = 20;
  bool _mecWeighted = true;
  bool _enableNegativeMark = true;
  bool _studyMode = false;

  void _applyPreset({
    required int count,
    required bool weighted,
    Set<String> subjects = const {},
    MockSourceFilter source = MockSourceFilter.all,
  }) {
    setState(() {
      _selectedSubjects
        ..clear()
        ..addAll(subjects);
      _selectedChapters.clear();
      _selectedConcepts.clear();
      _selectedBoards.clear();
      _selectedYears.clear();
      _sourceFilter = source;
      _questionCount = count;
      _mecWeighted = weighted;
    });
  }

  List<Question> _matchingPool(List<Question> all) {
    return all.where((q) {
      final subOk = _selectedSubjects.isEmpty || _selectedSubjects.contains(q.subjectName);
      final chOk = _selectedChapters.isEmpty || _selectedChapters.contains(q.chapterName);
      final conOk = _selectedConcepts.isEmpty || _selectedConcepts.contains(q.conceptName);
      final boardOk = _selectedBoards.isEmpty || _selectedBoards.contains(q.examBoard);
      final yearOk = _selectedYears.isEmpty ||
          (q.examYearBs != null && _selectedYears.contains(q.examYearBs));
      final srcOk = switch (_sourceFilter) {
        MockSourceFilter.all => true,
        MockSourceFilter.memoryBased => q.sourceType == QuestionSourceType.memoryBased,
        MockSourceFilter.preMec => q.sourceType == QuestionSourceType.preMec,
        MockSourceFilter.predicted => q.sourceType == QuestionSourceType.predicted,
      };
      return subOk && chOk && conOk && boardOk && yearOk && srcOk;
    }).toList();
  }

  String _buildTitle(int actualCount) {
    if (_selectedConcepts.length == 1) {
      return '${_selectedConcepts.first} ($actualCount Qs)';
    }
    if (_selectedConcepts.isNotEmpty) {
      return 'Topic Focus (${_selectedConcepts.length} topics • $actualCount Qs)';
    }
    if (_selectedChapters.length == 1) {
      return '${_selectedChapters.first} ($actualCount Qs)';
    }
    if (_selectedChapters.isNotEmpty) {
      return 'Chapter Focus (${_selectedChapters.length} chapters • $actualCount Qs)';
    }
    if (_selectedSubjects.length == 1) {
      return '${_selectedSubjects.first} Custom Drill ($actualCount Qs)';
    }
    if (_selectedSubjects.isNotEmpty && _selectedSubjects.length < 5) {
      return '${_selectedSubjects.join(' + ')} Mock ($actualCount Qs)';
    }
    if (_selectedBoards.length == 1 && _selectedYears.length == 1) {
      final bLabel = _boardLabels[_selectedBoards.first] ?? _selectedBoards.first;
      return '$bLabel ${_selectedYears.first} BS Paper ($actualCount Qs)';
    }
    if (_selectedBoards.length == 1) {
      final bLabel = _boardLabels[_selectedBoards.first] ?? _selectedBoards.first;
      return '$bLabel Past Paper Drill ($actualCount Qs)';
    }
    if (_sourceFilter == MockSourceFilter.preMec) {
      return 'IOM/BPKIHS/MOE Archive Mock ($actualCount Qs)';
    }
    if (_sourceFilter == MockSourceFilter.predicted) {
      return 'AI-Predicted Custom Mock ($actualCount Qs)';
    }
    if (_mecWeighted) {
      return 'MEC Weighted Custom Mock ($actualCount Qs)';
    }
    return 'Custom CEE Practice ($actualCount Qs)';
  }

  @override
  Widget build(BuildContext context) {
    final allAsync = ref.watch(allPublishedQuestionsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primary;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Container(
          margin: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.dividerColor),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
            child: allAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Could not load question bank: $e'),
              ),
              data: (allQuestions) {
                final pool = _matchingPool(allQuestions);
                final maxAvail = pool.length;
                final effectiveCount = maxAvail == 0 ? 0 : _questionCount.clamp(1, maxAvail);
                final estMinutes = effectiveCount == 0
                    ? 0
                    : (effectiveCount * 0.9).ceil().clamp(5, 180);

                final countChoices = [10, 20, 50, 100, 200];

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.primaryDark.withValues(alpha: 0.14)
                                : AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.tune_rounded, color: primary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Custom Mock Builder', style: theme.textTheme.titleLarge),
                              Text(
                                '${allQuestions.length} verified MEC CEE questions available',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Quick Presets
                    Text(
                      'Quick Presets',
                      style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _PresetButton(
                          icon: Icons.bolt,
                          color: primary,
                          label: '15-Q Sprint',
                          onTap: () => _applyPreset(count: 15, weighted: false),
                        ),
                        _PresetButton(
                          icon: Icons.balance,
                          color: primary,
                          label: '50-Q MEC Weighted',
                          onTap: () => _applyPreset(count: 50, weighted: true),
                        ),
                        _PresetButton(
                          icon: Icons.workspace_premium,
                          color: AppColors.warning,
                          label: '100-Q Half-Mock',
                          onTap: () => _applyPreset(count: 100, weighted: true),
                        ),
                        _PresetButton(
                          icon: Icons.emoji_events_rounded,
                          color: AppColors.danger,
                          label: '200-Q Full CEE (3 hr)',
                          onTap: () => _applyPreset(count: 200, weighted: true),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Mode Segmented Control
                    Text(
                      'Practice Mode',
                      style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    StudioSegmentedControl<bool>(
                      segments: const [
                        StudioSegment(
                          value: false,
                          label: 'Timed Exam',
                          icon: Icons.timer_outlined,
                        ),
                        StudioSegment(
                          value: true,
                          label: 'Study Mode',
                          icon: Icons.menu_book_rounded,
                        ),
                      ],
                      selected: _studyMode,
                      onChanged: (v) => setState(() {
                        _studyMode = v;
                        if (v) _enableNegativeMark = false;
                      }),
                    ),
                    const SizedBox(height: 18),

                    // Subject Selection
                    Row(
                      children: [
                        Text(
                          'Subjects',
                          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        if (_selectedSubjects.isNotEmpty)
                          TextButton(
                            onPressed: () => setState(() {
                              _selectedSubjects.clear();
                              _selectedChapters.clear();
                              _selectedConcepts.clear();
                            }),
                            child: const Text('All 5 Subjects'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    StudioMultiFilterBar<String>(
                      leading: StudioTogglePill(
                        label: 'All 5 (CEE Mix)',
                        selected: _selectedSubjects.isEmpty,
                        activeColor: primary,
                        onChanged: (_) => setState(() {
                          _selectedSubjects.clear();
                          _selectedChapters.clear();
                          _selectedConcepts.clear();
                        }),
                      ),
                      items: [for (final sub in _allSubjects) (sub, sub)],
                      selectedValues: _selectedSubjects,
                      onToggle: (sub) {
                        setState(() {
                          if (_selectedSubjects.contains(sub)) {
                            _selectedSubjects.remove(sub);
                          } else {
                            _selectedSubjects.add(sub);
                          }
                          final validChapters = allQuestions
                              .where((q) => _selectedSubjects.contains(q.subjectName))
                              .map((q) => q.chapterName)
                              .toSet();
                          _selectedChapters.retainAll(validChapters);
                          final validConcepts = allQuestions
                              .where((q) =>
                                  _selectedSubjects.contains(q.subjectName) &&
                                  (_selectedChapters.isEmpty ||
                                      _selectedChapters.contains(q.chapterName)))
                              .map((q) => q.conceptName)
                              .toSet();
                          _selectedConcepts.retainAll(validConcepts);
                        });
                      },
                    ),

                    // Chapter & Topic Focus (shown when 1+ subject is picked)
                    if (_selectedSubjects.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Builder(
                        builder: (context) {
                          final subQs = allQuestions
                              .where((q) => _selectedSubjects.contains(q.subjectName))
                              .toList();
                          final chapterCounts = <String, int>{};
                          for (final q in subQs) {
                            chapterCounts[q.chapterName] =
                                (chapterCounts[q.chapterName] ?? 0) + 1;
                          }
                          final chapterNames = chapterCounts.keys.toList()..sort();

                          final conceptCounts = <String, int>{};
                          for (final q in subQs) {
                            if (_selectedChapters.isEmpty ||
                                _selectedChapters.contains(q.chapterName)) {
                              conceptCounts[q.conceptName] =
                                  (conceptCounts[q.conceptName] ?? 0) + 1;
                            }
                          }
                          final conceptNames = conceptCounts.keys.toList()..sort();

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Chapters (Optional)',
                                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const Spacer(),
                                  if (_selectedChapters.isNotEmpty)
                                    TextButton(
                                      onPressed: () => setState(() {
                                        _selectedChapters.clear();
                                        _selectedConcepts.clear();
                                      }),
                                      child: const Text('Clear'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              StudioMultiFilterBar<String>(
                                items: [
                                  for (final ch in chapterNames) (ch, '$ch (${chapterCounts[ch]})'),
                                ],
                                selectedValues: _selectedChapters,
                                onToggle: (ch) {
                                  setState(() {
                                    if (_selectedChapters.contains(ch)) {
                                      _selectedChapters.remove(ch);
                                    } else {
                                      _selectedChapters.add(ch);
                                    }
                                    _selectedConcepts.clear();
                                  });
                                },
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Text(
                                    'Topics / Concepts (Optional)',
                                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const Spacer(),
                                  if (_selectedConcepts.isNotEmpty)
                                    TextButton(
                                      onPressed: () => setState(() => _selectedConcepts.clear()),
                                      child: const Text('Clear'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              StudioMultiFilterBar<String>(
                                items: [
                                  for (final co in conceptNames) (co, '$co (${conceptCounts[co]})'),
                                ],
                                selectedValues: _selectedConcepts,
                                onToggle: (co) {
                                  setState(() {
                                    if (_selectedConcepts.contains(co)) {
                                      _selectedConcepts.remove(co);
                                    } else {
                                      _selectedConcepts.add(co);
                                    }
                                  });
                                },
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: 18),

                    // Progressive disclosure for Source / Board / Year filters
                    Theme(
                      data: theme.copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: const EdgeInsets.only(bottom: 8),
                        title: Text(
                          'More Filters (Source, Board, Year)',
                          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        subtitle: (_sourceFilter != MockSourceFilter.all ||
                                _selectedBoards.isNotEmpty ||
                                _selectedYears.isNotEmpty)
                            ? Text(
                                'Active filters applied',
                                style: TextStyle(fontSize: 11.5, color: primary),
                              )
                            : null,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Question Source',
                              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: StudioFilterBar<MockSourceFilter>(
                              items: const [
                                (MockSourceFilter.all, 'All Sources'),
                                (MockSourceFilter.memoryBased, 'MEC CEE Recalled'),
                                (MockSourceFilter.preMec, 'IOM/BPKIHS/MOE Archive'),
                                (MockSourceFilter.predicted, 'AI-Predicted'),
                              ],
                              selected: _sourceFilter,
                              onSelected: (val) => setState(() {
                                _sourceFilter = val;
                                if (val != MockSourceFilter.all) {
                                  _selectedBoards.clear();
                                }
                                if (val == MockSourceFilter.predicted) {
                                  _selectedYears.clear();
                                }
                              }),
                            ),
                          ),
                          if (_sourceFilter != MockSourceFilter.predicted) ...[
                            const SizedBox(height: 14),
                            Builder(
                              builder: (context) {
                                final availableYears = allQuestions
                                    .where((q) =>
                                        q.examYearBs != null &&
                                        (_selectedBoards.isEmpty ||
                                            _selectedBoards.contains(q.examBoard)))
                                    .map((q) => q.examYearBs!)
                                    .toSet()
                                    .toList()
                                  ..sort((a, b) => b.compareTo(a));

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'Exam Board & Year (Past Papers)',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(fontWeight: FontWeight.w700),
                                        ),
                                        const Spacer(),
                                        if (_selectedBoards.isNotEmpty || _selectedYears.isNotEmpty)
                                          TextButton(
                                            onPressed: () => setState(() {
                                              _selectedBoards.clear();
                                              _selectedYears.clear();
                                            }),
                                            child: const Text('All Papers'),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    StudioMultiFilterBar<String>(
                                      items: [
                                        for (final entry in _boardLabels.entries)
                                          (entry.key, entry.value),
                                      ],
                                      selectedValues: _selectedBoards,
                                      onToggle: (key) {
                                        setState(() {
                                          if (_selectedBoards.contains(key)) {
                                            _selectedBoards.remove(key);
                                          } else {
                                            _selectedBoards.add(key);
                                          }
                                          _selectedYears.clear();
                                        });
                                      },
                                    ),
                                    if (availableYears.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      StudioMultiFilterBar<int>(
                                        items: [for (final yr in availableYears) (yr, '$yr BS')],
                                        selectedValues: _selectedYears,
                                        onToggle: (yr) {
                                          setState(() {
                                            if (_selectedYears.contains(yr)) {
                                              _selectedYears.remove(yr);
                                            } else {
                                              _selectedYears.add(yr);
                                            }
                                          });
                                        },
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Question Count
                    Row(
                      children: [
                        Text('Question Count', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        Text(
                          '$maxAvail matching in bank',
                          style: AppColors.mono(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: maxAvail == 0 ? AppColors.danger : primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    StudioFilterBar<int>(
                      items: [for (final count in countChoices) (count, '$count Qs')],
                      selected: _questionCount,
                      onSelected: (count) {
                        if (maxAvail > 0) setState(() => _questionCount = count);
                      },
                    ),
                    const SizedBox(height: 14),

                    // Toggles
                    if ((_selectedSubjects.isEmpty || _selectedSubjects.length == 5) &&
                        _selectedChapters.isEmpty &&
                        _selectedConcepts.isEmpty)
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: const Text(
                          'Official MEC CEE Subject Weightage',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text('25% Phy • 25% Chem • 20% Bot • 20% Zoo • 10% MAT'),
                        value: _mecWeighted,
                        onChanged: (v) => setState(() => _mecWeighted = v),
                      ),
                    if (!_studyMode)
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: const Text(
                          'MEC Negative Marking (−0.25)',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text('Turn off for stress-free timed practice'),
                        value: _enableNegativeMark,
                        onChanged: (v) => setState(() => _enableNegativeMark = v),
                      ),
                    const SizedBox(height: 16),

                    // Launch CTA
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: effectiveCount == 0
                            ? null
                            : () {
                                final inferredPaperKey =
                                    _selectedBoards.length == 1 &&
                                            _selectedYears.length == 1 &&
                                            _selectedSubjects.isEmpty
                                        ? CeeRepository.makePaperKey(
                                            _selectedBoards.first,
                                            _selectedYears.first,
                                          )
                                        : null;
                                final config = CustomMockConfig(
                                  title: _buildTitle(effectiveCount),
                                  subjects: Set<String>.from(_selectedSubjects),
                                  chapters: Set<String>.from(_selectedChapters),
                                  concepts: Set<String>.from(_selectedConcepts),
                                  examBoards: Set<String>.from(_selectedBoards),
                                  examYears: Set<int>.from(_selectedYears),
                                  questionCount: effectiveCount,
                                  sourceFilter: _sourceFilter,
                                  mecWeighted: _mecWeighted,
                                  durationMinutes: estMinutes,
                                  negativeMark: _studyMode ? 0.0 : (_enableNegativeMark ? 0.25 : 0.0),
                                  studyMode: _studyMode,
                                  paperKey: inferredPaperKey,
                                );
                                final router = GoRouter.of(context);
                                ref.read(activeCustomMockProvider.notifier).state = config;
                                Navigator.of(context).pop();
                                router.push('/exam/custom', extra: config);
                              },
                        icon: Icon(_studyMode ? Icons.menu_book_rounded : Icons.play_arrow_rounded),
                        label: Text(
                          effectiveCount == 0
                              ? 'No matching questions'
                              : _studyMode
                                  ? 'Study $effectiveCount Qs (Instant Explanations)'
                                  : 'Launch $effectiveCount Qs • $estMinutes min',
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PresetButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _PresetButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.canvasOf(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14.5, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
