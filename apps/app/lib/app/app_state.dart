import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/value_controller.dart';
import '../core/clock.dart';
import 'config.dart';
import '../data/streams.dart';
import '../ui/components/cod_list_state.dart';

/// Starting display, read from the address like the prototype's properties (`?theme=sombre&langue=arabe&heure=nuit&etat=vide`):
/// lets a reviewer open the app in a given state, and the parity tests compare it with the prototype. Nothing is sent anywhere.
final _start = Uri.base.queryParameters;

/// Display preferences the seller switches from the sidebar or « Plus » (theme, language, simulated night).
final themeModeProvider = valueProvider(_start['theme'] == 'sombre' ? ThemeMode.dark : ThemeMode.light);

/// French by default; Arabic switches the whole interface to right-to-left.
final localeProvider = valueProvider(Locale(_start['langue'] == 'arabe' ? 'ar' : 'fr'));

/// « Simuler la nuit (01:12) »: shows what happens during quiet hours.
final simulatedNightProvider = valueProvider(_start['heure'] == 'nuit');

/// The collections whose state says whether the app can reach its data.
final _watched = <StreamProvider<Object?>>[
  conversationsProvider,
  ordersProvider,
  productsProvider,
  escalationsProvider,
  humanRequestsProvider,
  citiesProvider,
  couriersProvider,
  learnedProvider,
  settingsProvider,
  customersProvider,
];

/// Whether the data is reachable (live mode): still loading for the first time, failing right now, or already shown once.
final dataStateProvider = Provider<({bool loading, bool failing, bool anyShown})>((ref) {
  if (!ref.watch(appConfigProvider).isLive) return (loading: false, failing: false, anyShown: true);
  final states = [for (final provider in _watched) ref.watch(provider)];
  return (
    loading: states.any((s) => !s.hasValue && !s.hasError),
    failing: states.any((s) => s.hasError),
    anyShown: states.any((s) => s.hasValue),
  );
});

/// How lists are shown. Demo: the state forced from the address, to review loading, empty and error (`etat` in the prototype).
/// Live: what the network says — skeletons until the data arrives, the error state with « Réessayer » when nothing could be
/// read, the lists as usual otherwise. « Réessayer » reads everything again.
class ListDisplayController extends Notifier<ListDisplay> {
  @override
  ListDisplay build() {
    if (!ref.watch(appConfigProvider).isLive) return _forced;
    final data = ref.watch(dataStateProvider);
    if (data.failing && !data.anyShown) return ListDisplay.error;
    if (data.loading && !data.anyShown) return ListDisplay.loading;
    return ListDisplay.normal;
  }

  static final _forced = switch (_start['etat']) {
    'chargement' => ListDisplay.loading,
    'vide' => ListDisplay.empty,
    'erreur' => ListDisplay.error,
    _ => ListDisplay.normal,
  };

  void set(ListDisplay value) {
    if (ref.read(appConfigProvider).isLive) {
      for (final provider in _watched) {
        ref.invalidate(provider);
      }
    } else {
      state = value;
    }
  }
}

final listDisplayProvider = NotifierProvider<ListDisplayController, ListDisplay>(ListDisplayController.new);

/// The guided demo bar is on screen: the tab bar leaves, toasts rise and screens leave room for it (`demo-on`).
final demoBarVisibleProvider = valueProvider(false);

/// Quiet hours are on: night is simulated and the setting is enabled.
/// Demo mode: the night is simulated. Live mode: the clock is inside the range of the settings (which may cross midnight).
final quietHoursActiveProvider = Provider<bool>((ref) {
  final settings = ref.watch(settingsProvider).value;
  final quietOn = settings?.quietHoursOn ?? true;
  if (!ref.watch(appConfigProvider).isLive) return ref.watch(simulatedNightProvider) && quietOn;
  if (settings == null || !quietOn) return false;
  final hour = ref.watch(clockProvider).hour;
  final (start, end) = (settings.quietStartHour, settings.quietEndHour);
  if (start == end) return false;
  return start < end ? hour >= start && hour < end : hour >= start || hour < end;
});
