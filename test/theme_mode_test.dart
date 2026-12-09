import 'package:cee_prep/app.dart';
import 'package:cee_prep/core/local_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ThemeModeNotifier toggles and persists dark mode preference', () async {
    final store = InMemoryProgressStore();
    final notifier = ThemeModeNotifier(initial: ThemeMode.light, store: store);

    expect(notifier.state, ThemeMode.light);
    await notifier.toggle();
    expect(notifier.state, ThemeMode.dark);
    expect(await store.loadDarkMode(), isTrue);

    await notifier.toggle();
    expect(notifier.state, ThemeMode.light);
    expect(await store.loadDarkMode(), isFalse);
  });
}
