import 'dart:async';

import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/config.dart';
import 'package:cod_sales_app/data/models/settings.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/ui/components/cod_list_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _live = AppConfig(dataSource: DataSource.live, supabaseUrl: 'http://x', supabasePublishableKey: 'k', apiUrl: 'http://y');

void main() {
  // The providers are overridden one by one with a stream the test controls.
  ProviderContainer containerWith(List<StreamController<List<Object?>>> feeds, {void Function()? onSubscribe}) {
    Stream<List<T>> stream<T>(int i) {
      onSubscribe?.call();
      return feeds[i].stream.map((items) => items.cast<T>());
    }

    return ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(_live),
        conversationsProvider.overrideWith((ref) => stream(0)),
        ordersProvider.overrideWith((ref) => stream(1)),
        productsProvider.overrideWith((ref) => stream(2)),
        escalationsProvider.overrideWith((ref) => stream(3)),
        humanRequestsProvider.overrideWith((ref) => stream(4)),
        citiesProvider.overrideWith((ref) => stream(5)),
        couriersProvider.overrideWith((ref) => stream(6)),
        learnedProvider.overrideWith((ref) => stream(7)),
        settingsProvider.overrideWith((ref) => feeds[8].stream.map((items) => items.first! as AiSettings)),
        customersProvider.overrideWith((ref) => stream(9)),
      ],
    );
  }

  test('live: skeletons while loading, lists once something arrived, the error state when nothing could be read', () async {
    final feeds = [for (var i = 0; i < 10; i++) StreamController<List<Object?>>.broadcast()];
    addTearDown(() => [for (final f in feeds) f.close()]);
    final container = containerWith(feeds);
    addTearDown(container.dispose);
    container.listen(listDisplayProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    expect(container.read(listDisplayProvider), ListDisplay.loading);

    for (final i in [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]) {
      feeds[i].addError(Exception('offline'));
    }
    await Future<void>.delayed(Duration.zero);
    expect(container.read(dataStateProvider).failing, isTrue);
    expect(container.read(listDisplayProvider), ListDisplay.error, reason: 'nothing could be read');

    // One collection comes back: the lists show again, and the offline banner stays while others still fail.
    feeds[1].add(<Object?>[]);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(listDisplayProvider), ListDisplay.normal);
    expect(container.read(dataStateProvider).failing, isTrue);
  });

  test('live: « Réessayer » reads everything again; demo: the forced state is kept', () async {
    var subscribed = 0;
    final feeds = [for (var i = 0; i < 10; i++) StreamController<List<Object?>>.broadcast()];
    addTearDown(() => [for (final f in feeds) f.close()]);
    final container = containerWith(feeds, onSubscribe: () => subscribed++);
    addTearDown(container.dispose);
    container.listen(listDisplayProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    final before = subscribed;
    container.read(listDisplayProvider.notifier).set(ListDisplay.normal);
    await Future<void>.delayed(Duration.zero);
    expect(subscribed, greaterThan(before));

    final demo = ProviderContainer();
    addTearDown(demo.dispose);
    expect(demo.read(listDisplayProvider), ListDisplay.normal);
    demo.read(listDisplayProvider.notifier).set(ListDisplay.error);
    expect(demo.read(listDisplayProvider), ListDisplay.error);
    expect(demo.read(dataStateProvider).failing, isFalse);
  });
}
