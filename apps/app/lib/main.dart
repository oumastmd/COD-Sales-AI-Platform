import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/api_errors.dart';
import 'app/app.dart';
import 'app/config.dart';
import 'app/intro_seen.dart';
import 'core/clock.dart';
import 'data/api/api_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  // The app shows the seller's clock: the instants of the database are moved by the offset of the device.
  if (config.isLive) wallClockOffset = DateTime.now().timeZoneOffset;
  final introSeen = config.isLive ? await readIntroSeen() : true;
  // Supabase only exists in live mode: the demo mode needs no connection at all.
  if (config.isLive) {
    await Supabase.initialize(url: config.supabaseUrl, publishableKey: config.supabasePublishableKey);
  }
  final container = ProviderContainer(
    overrides: [if (config.isLive) introSeenProvider.overrideWith(() => IntroSeen(introSeen))],
  );
  // An action that fails on the server is never handled by the button that fired it: it surfaces here.
  PlatformDispatcher.instance.onError = (error, stack) {
    if (error is! ApiException) return false;
    reportApiError(container, error);
    return true;
  };
  runApp(UncontrolledProviderScope(container: container, child: const CodApp()));
}
