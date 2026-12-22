import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/local_store.dart';
import 'core/models.dart';
import 'core/repository.dart';
import 'features/analytics/analytics_screen.dart';
import 'features/exam_simulator/exam_simulator_screen.dart';
import 'features/history/history_screen.dart';
import 'features/home/home_shell.dart';
import 'features/past_papers/past_papers_screen.dart';
import 'features/profile/profile_screen.dart';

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
                onOpenTopics: () => context.go('/topics'),
                onOpenHistory: () => context.go('/review'),
                onOpenPastPapers: () => context.go('/past-papers'),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/topics',
              builder: (context, state) => AnalyticsScreen(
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
      ],
    ),
    GoRoute(
      path: '/analytics',
      redirect: (_, __) => '/topics',
    ),
    GoRoute(
      path: '/roi-radar',
      redirect: (_, __) => '/topics',
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/exam/resume',
      builder: (context, state) {
        return Consumer(
          builder: (context, ref, _) {
            final draft = state.extra as ExamDraft? ?? ref.read(activeExamDraftProvider);
            if (draft == null) {
              return const ExamSimulatorScreen(examSetId: 1);
            }
            return ExamSimulatorScreen(
              key: ValueKey('resume-${draft.key}-${draft.updatedAt.millisecondsSinceEpoch}'),
              resumeDraft: draft,
            );
          },
        );
      },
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
              key: ValueKey('${config.title}-${config.studyMode}-${config.questionCount}-${config.paperKey ?? ''}'),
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
  // Linear / Notion Clean Studio Palette (Clinical Precision, zero violet)
  static const primary = Color(0xFF0F766E); // Medical Teal
  static const primaryHover = Color(0xFF115E59);
  static const primaryDark = Color(0xFF14B8A6);
  static const primarySoft = Color(0xFFF0FDFA);
  static const primaryBorder = Color(0xFF99F6E4);

  // Light Mode: Crisp pure white workspace + subtle warm-grey sidebar
  static const sidebar = Color(0xFFF6F7F6);
  static const canvas = Color(0xFFF9FAFA);
  static const surface = Color(0xFFFFFFFF);
  static const hover = Color(0xFFF3F4F5);
  static const border = Color(0xFFEAECEF);
  static const ink = Color(0xFF0B1220);
  static const inkSecondary = Color(0xFF475569);
  static const muted = Color(0xFF64748B);

  // Dark Mode: Deep Linear charcoal studio
  static const darkSidebar = Color(0xFF0E1319);
  static const darkCanvas = Color(0xFF090D12);
  static const darkSurface = Color(0xFF111720);
  static const darkHover = Color(0xFF17202B);
  static const darkBorder = Color(0xFF1E2733);
  static const darkInk = Color(0xFFF1F5F9);
  static const darkMuted = Color(0xFF8B99AC);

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
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color accentOf(BuildContext context) =>
      isDark(context) ? primaryDark : primary;

  static Color mutedOf(BuildContext context) =>
      isDark(context) ? darkMuted : muted;

  static Color canvasOf(BuildContext context) =>
      isDark(context) ? darkCanvas : canvas;

  static Color surfaceOf(BuildContext context) =>
      isDark(context) ? darkSurface : surface;

  static Color sidebarOf(BuildContext context) =>
      isDark(context) ? darkSidebar : sidebar;

  static Color hoverOf(BuildContext context) =>
      isDark(context) ? darkHover : hover;

  static Color softBgOf(BuildContext context, Color semantic) {
    if (isDark(context)) {
      return semantic.withValues(alpha: 0.16);
    }
    if (semantic == primary || semantic == primaryDark) return primarySoft;
    if (semantic == success) return successSoft;
    if (semantic == warning) return warningSoft;
    if (semantic == danger) return dangerSoft;
    return semantic.withValues(alpha: 0.10);
  }

  static Color softBorderOf(BuildContext context, Color semantic) {
    if (isDark(context)) {
      return semantic.withValues(alpha: 0.36);
    }
    if (semantic == primary || semantic == primaryDark) return primaryBorder;
    return semantic.withValues(alpha: 0.28);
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

    final baseText = GoogleFonts.plusJakartaSansTextTheme(
      const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 27,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          letterSpacing: -0.75,
          height: 1.18,
        ),
        headlineSmall: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          letterSpacing: -0.45,
        ),
        titleLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
          letterSpacing: -0.25,
        ),
        titleMedium: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: AppColors.ink,
          height: 1.55,
        ),
        bodySmall: TextStyle(
          fontSize: 12.5,
          color: AppColors.muted,
          height: 1.45,
        ),
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.surface,
      dividerColor: AppColors.border,
      splashFactory: NoSplash.splashFactory,
      hoverColor: AppColors.hover,
      highlightColor: AppColors.hover,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      textTheme: baseText,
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
        labelStyle: GoogleFonts.plusJakartaSans(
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.plusJakartaSans(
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.canvas,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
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

    final baseText = GoogleFonts.plusJakartaSansTextTheme(
      const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 27,
          fontWeight: FontWeight.w700,
          color: AppColors.darkInk,
          letterSpacing: -0.75,
          height: 1.18,
        ),
        headlineSmall: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.darkInk,
          letterSpacing: -0.45,
        ),
        titleLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.darkInk,
          letterSpacing: -0.25,
        ),
        titleMedium: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: AppColors.darkInk,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: AppColors.darkInk,
          height: 1.55,
        ),
        bodySmall: TextStyle(
          fontSize: 12.5,
          color: AppColors.darkMuted,
          height: 1.45,
        ),
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkCanvas,
      dividerColor: AppColors.darkBorder,
      splashFactory: NoSplash.splashFactory,
      hoverColor: AppColors.darkHover,
      highlightColor: AppColors.darkHover,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkCanvas,
        foregroundColor: AppColors.darkInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: Border(bottom: BorderSide(color: AppColors.darkBorder)),
      ),
      textTheme: baseText,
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
        labelStyle: GoogleFonts.plusJakartaSans(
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.plusJakartaSans(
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkCanvas,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primaryDark, width: 1.5),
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
