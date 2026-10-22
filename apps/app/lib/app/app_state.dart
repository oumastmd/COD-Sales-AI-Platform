import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/value_controller.dart';
import '../data/streams.dart';
import '../ui/components/cod_list_state.dart';

/// Display preferences the seller switches from the sidebar or « Plus » (theme, language, simulated night).
final themeModeProvider = valueProvider(ThemeMode.light);

/// French by default; Arabic switches the whole interface to right-to-left.
final localeProvider = valueProvider(const Locale('fr'));

/// « Simuler la nuit (01:12) »: shows what happens during quiet hours.
final simulatedNightProvider = valueProvider(false);

/// How lists are shown, to review the loading, empty and error states (`etat` in the prototype).
final listDisplayProvider = valueProvider(ListDisplay.normal);

/// The guided demo bar is on screen: the tab bar leaves, toasts rise and screens leave room for it (`demo-on`).
final demoBarVisibleProvider = valueProvider(false);

/// Quiet hours are on: night is simulated and the setting is enabled.
final quietHoursActiveProvider = Provider<bool>((ref) {
  final night = ref.watch(simulatedNightProvider);
  final quietOn = ref.watch(settingsProvider).value?.quietHoursOn ?? true;
  return night && quietOn;
});
