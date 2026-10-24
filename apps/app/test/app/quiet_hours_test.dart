import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/config.dart';
import 'package:cod_sales_app/core/clock.dart';
import 'package:cod_sales_app/data/models/settings.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedClock extends ClockController {
  _FixedClock(this._at);

  final DateTime _at;

  @override
  DateTime build() => _at;
}

/// In live mode the quiet-hours banner follows the real clock and the range of the settings (demo mode: the simulated night).
void main() {
  const live = AppConfig(dataSource: DataSource.live, supabaseUrl: '', supabasePublishableKey: '', apiUrl: '');

  Future<bool> quietAt(int hour, {required int start, required int end, bool enabled = true}) async {
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(live),
        clockProvider.overrideWith(() => _FixedClock(DateTime.utc(2026, 10, 24, hour, 30))),
        settingsProvider.overrideWith((ref) => Stream.value(AiSettings(shopName: 'ToyFlow', quietHoursOn: enabled, quietStartHour: start, quietEndHour: end))),
      ],
    );
    addTearDown(container.dispose);
    container.listen(settingsProvider, (_, _) {});
    await container.read(settingsProvider.future);
    return container.read(quietHoursActiveProvider);
  }

  test('a range that crosses midnight is quiet at night and not by day', () async {
    expect(await quietAt(23, start: 23, end: 8), isTrue);
    expect(await quietAt(2, start: 23, end: 8), isTrue);
    expect(await quietAt(8, start: 23, end: 8), isFalse);
    expect(await quietAt(16, start: 23, end: 8), isFalse);
  });

  test('a range inside the day, an empty range, and quiet hours switched off', () async {
    expect(await quietAt(16, start: 15, end: 17), isTrue);
    expect(await quietAt(17, start: 15, end: 17), isFalse);
    expect(await quietAt(16, start: 9, end: 9), isFalse);
    expect(await quietAt(2, start: 23, end: 8, enabled: false), isFalse);
  });
}
