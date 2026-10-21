import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/streams.dart';

/// Display preferences the seller switches from the sidebar or « Plus » (theme, language, simulated night).
class _ValueNotifier<T> extends Notifier<T> {
  _ValueNotifier(this._initial);

  final T _initial;

  @override
  T build() => _initial;

  void set(T value) => state = value;
}

final themeModeProvider = NotifierProvider<_ValueNotifier<ThemeMode>, ThemeMode>(() => _ValueNotifier(ThemeMode.light));

/// French by default; Arabic switches the whole interface to right-to-left.
final localeProvider = NotifierProvider<_ValueNotifier<Locale>, Locale>(() => _ValueNotifier(const Locale('fr')));

/// « Simuler la nuit (01:12) »: shows what happens during quiet hours.
final simulatedNightProvider = NotifierProvider<_ValueNotifier<bool>, bool>(() => _ValueNotifier(false));

/// How lists are shown, to review the loading, empty and error states (`etat` in the prototype).
enum ListDisplay { normal, loading, empty, error }

final listDisplayProvider = NotifierProvider<_ValueNotifier<ListDisplay>, ListDisplay>(() => _ValueNotifier(ListDisplay.normal));

/// Quiet hours are on: night is simulated and the setting is enabled.
final quietHoursActiveProvider = Provider<bool>((ref) {
  final night = ref.watch(simulatedNightProvider);
  final quietOn = ref.watch(settingsProvider).value?.quietHoursOn ?? true;
  return night && quietOn;
});
