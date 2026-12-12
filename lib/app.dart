import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/local_store.dart';
import 'core/models.dart';
import 'features/analytics/analytics_screen.dart';
import 'features/exam_simulator/exam_simulator_screen.dart';
import 'features/history/history_screen.dart';
import 'features/home/home_shell.dart';
import 'features/past_papers/past_papers_screen.dart';
import 'features/roi_radar/roi_radar_screen.dart';

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier({ThemeMode initial = ThemeMode.light, ProgressStore? store})
      : _store = store ?? SharedPrefsProgressStore(),
        super(initial);

  final ProgressStore _store;

  Future<void> toggle() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    await _store.saveDarkMode(next == ThemeMode.dark);
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

final activeCustomMockProvider = StateProvider<CustomMockConfig?>((ref) => null);

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          HomeShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => PracticeHubView(
                onOpenAnalytics: () => context.go('/analytics'),
                onOpenRoi: () => context.go('/roi-radar'),
                onOpenHistory: () => context.go('/review'),
                onOpenPastPapers: () => context.go('/past-papers'),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/analytics',
              builder: (context, state) => const AnalyticsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/roi-radar',
              builder: (context, state) => RoiRadarScreen(
                onStartDiagnostic: () => context.push('/exam/1'),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/review',
              builder: (context, state) => HistoryScreen(
                onStartDiagnostic: () => context.push('/exam/1'),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/past-papers',
              builder: (context, state) => const PastPapersScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/exam/custom',
      builder: (context, state) {
        return Consumer(
          builder: (context, ref, _) {
            final config = state.extra as CustomMockConfig? ??
                ref.read(activeCustomMockProvider) ??
                const CustomMockConfig(title: 'Custom CEE Mock', questionCount: 20);
            return ExamSimulatorScreen(
              key: ValueKey('${config.title}-${config.studyMode}-${config.questionCount}'),
              customConfig: config,
            );
          },
        );
      },
    ),
    GoRoute(
      path: '/exam/:setId',
      builder: (context, state) {
        final setId = int.tryParse(state.pathParameters['setId'] ?? '1') ?? 1;
        final studyMode = state.uri.queryParameters['mode'] == 'study';
        return ExamSimulatorScreen(examSetId: setId, studyMode: studyMode);
      },
    ),
  ],
);

class AppColors {
  // Taste Skill Clinical Precision Palette (zero violet, restrained single accent)
  static const primary = Color(0xFF0F766E); // Medical Teal
  static const primaryHover = Color(0xFF115E59);
  static const primaryDark = Color(0xFF14B8A6);
  static const primarySoft = Color(0xFFF0FDFA);
  static const primaryBorder = Color(0xFF99F6E4);

  // Light Mode: Warm neutral paper + crisp hairlines
  static const canvas = Color(0xFFF8F9F8);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE5E7EB);
  static const ink = Color(0xFF0F172A);
  static const inkSecondary = Color(0xFF475569);
  static const muted = Color(0xFF64748B);

  // Dark Mode: Deep clinical slate
  static const darkCanvas = Color(0xFF0B0F14);
  static const darkSurface = Color(0xFF111820);
  static const darkBorder = Color(0xFF1E293B);
  static const darkInk = Color(0xFFF1F5F9);
  static const darkMuted = Color(0xFF94A3B8);

  // Semantic accents only
  static const warning = Color(0xFFD97706);
  static const warningSoft = Color(0xFFFEF3C7);
  static const danger = Color(0xFFDC2626);
  static const dangerSoft = Color(0xFFFEE2E2);
  static const success = Color(0xFF059669);
  static const successSoft = Color(0xFFD1FAE5);

  static const String sansFont = 'Plus Jakarta Sans';
  static const String monoFont = 'JetBrains Mono';

  static TextStyle mono({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: monoFont,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}

class CeePrepApp extends ConsumerWidget {
  const CeePrepApp({super.key});

  ThemeData _buildLightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      surface: AppColors.surface,
      primary: AppColors.primary,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppColors.sansFont,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.canvas,
      dividerColor: AppColors.border,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
          letterSpacing: -0.7,
          height: 1.18,
        ),
        headlineSmall: TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 21,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          letterSpacing: -0.4,
        ),
        titleLarge: TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 14,
          color: AppColors.ink,
          height: 1.55,
        ),
        bodySmall: TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 12.5,
          color: AppColors.muted,
          height: 1.45,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primarySoft,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        labelStyle: const TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontFamily: AppColors.sansFont,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontFamily: AppColors.sansFont,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }

  ThemeData _buildDarkTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primaryDark,
      brightness: Brightness.dark,
      surface: AppColors.darkSurface,
      primary: AppColors.primaryDark,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppColors.sansFont,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkCanvas,
      dividerColor: AppColors.darkBorder,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkSurface,
        foregroundColor: AppColors.darkInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: Border(bottom: BorderSide(color: AppColors.darkBorder)),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: AppColors.darkInk,
          letterSpacing: -0.7,
          height: 1.18,
        ),
        headlineSmall: TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 21,
          fontWeight: FontWeight.w700,
          color: AppColors.darkInk,
          letterSpacing: -0.4,
        ),
        titleLarge: TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.darkInk,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          color: AppColors.darkInk,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 14,
          color: AppColors.darkInk,
          height: 1.55,
        ),
        bodySmall: TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 12.5,
          color: AppColors.darkMuted,
          height: 1.45,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.darkSurface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.darkBorder),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.darkSurface,
        selectedColor: AppColors.primaryDark.withValues(alpha: 0.18),
        side: const BorderSide(color: AppColors.darkBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        labelStyle: const TextStyle(
          fontFamily: AppColors.sansFont,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryDark,
          foregroundColor: AppColors.darkCanvas,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontFamily: AppColors.sansFont,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkInk,
          backgroundColor: AppColors.darkSurface,
          side: const BorderSide(color: AppColors.darkBorder),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontFamily: AppColors.sansFont,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'CEE Prep Nepal',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: _buildLightTheme(),
      darkTheme: _buildDarkTheme(),
      routerConfig: _router,
    );
  }
}
