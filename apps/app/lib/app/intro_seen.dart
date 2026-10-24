import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'intro_seen';

/// Whether the three introduction screens were already gone through on this device. Live mode only: a seller who has not seen
/// them lands on them before the sign-in; the demo mode never reads it.
class IntroSeen extends Notifier<bool> {
  IntroSeen([this._initial = true]);

  final bool _initial;

  @override
  bool build() => _initial;

  Future<void> markSeen() async {
    if (state) return;
    state = true;
    await (await SharedPreferences.getInstance()).setBool(_key, true);
  }
}

final introSeenProvider = NotifierProvider<IntroSeen, bool>(IntroSeen.new);

Future<bool> readIntroSeen() async => (await SharedPreferences.getInstance()).getBool(_key) ?? false;
