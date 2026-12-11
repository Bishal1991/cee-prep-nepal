import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
import 'core/config.dart';
import 'core/local_store.dart';
import 'core/repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();

  if (AppConfig.isSupabaseConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
  }

  final store = SharedPrefsProgressStore();
  final repo = CeeRepository(store: store);
  await repo.loadSavedProgress();
  final isDark = await store.loadDarkMode();

  if (AppConfig.isSupabaseConfigured &&
      Supabase.instance.client.auth.currentUser != null) {
    await repo.syncFromSupabase();
  }

  runApp(
    ProviderScope(
      overrides: [
        ceeRepositoryProvider.overrideWithValue(repo),
        themeModeProvider.overrideWith(
          (ref) => ThemeModeNotifier(
            initial: isDark ? ThemeMode.dark : ThemeMode.light,
            store: store,
          ),
        ),
      ],
      child: const CeePrepApp(),
    ),
  );
}
