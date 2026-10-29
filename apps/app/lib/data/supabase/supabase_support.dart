import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/clock.dart';

/// What every Supabase repository needs: the client and the shop it reads (the seller's shop, from `currentShopProvider`).
class ShopScope {
  const ShopScope({required this.client, required this.shopId});

  final SupabaseClient client;
  final String shopId;
}

/// A row as PostgREST sends it.
typedef Row = Map<String, dynamic>;

/// `snake_case` (SQL enum value) → the Dart enum value, whose name is the camelCase form (`to_validate` → `toValidate`).
/// The few values whose name differs from that rule are given in [special] (`new` → `newOrder`).
T parseEnum<T extends Enum>(List<T> values, String sql, {Map<String, T> special = const {}}) {
  final named = special[sql];
  if (named != null) return named;
  final camel = sql.replaceAllMapped(RegExp(r'_([a-z])'), (m) => m[1]!.toUpperCase());
  return values.byName(camel);
}

/// `numeric` columns arrive as int or double depending on their value.
int asInt(Object? value) => (value as num).round();
double asDouble(Object? value) => (value as num).toDouble();
int? asIntOrNull(Object? value) => value == null ? null : asInt(value);

/// A `timestamptz` column: an instant, as the seller's wall clock shows it (see [wallClockOffset]).
DateTime asTime(Object? value) => toWallClock(DateTime.parse(value as String));
DateTime? asTimeOrNull(Object? value) => value == null ? null : asTime(value);

/// A `date` column (`2026-10-21`) as midnight UTC.
DateTime asDate(Object? value) => DateTime.parse('${value as String}T00:00:00Z');

List<String> asStrings(Object? value) => [for (final item in (value as List?) ?? const []) item as String];

/// A `time` column (`23:00:00`) as its hour.
int hourOf(Object? time) => int.parse((time as String).substring(0, 2));

/// Rows of the last [days] hours count as new in the lists that mark what was just added.
bool isRecent(DateTime createdAt, DateTime now, {Duration within = const Duration(days: 1)}) => now.difference(createdAt) < within;

int _channelCounter = 0;

/// A value read from the database that follows it live: [fetch] runs once at once, then again whenever a row of
/// one of [tables] changes in the shop, or a row is deleted from one of them (and when the connection comes back after a break). The list is read again
/// instead of patching the rows received: simple, and always what the database holds.
///
/// A failed read is sent as an error and tried again by itself — after [retryAfter], then twice as long each time, up to
/// [maxRetry] — and also at the next change or reconnection. So the screens recover alone when the network comes back.
Stream<T> watchQuery<T>(
  ShopScope scope,
  List<String> tables,
  Future<T> Function() fetch, {
  Duration debounce = const Duration(milliseconds: 120),
  Duration retryAfter = const Duration(seconds: 3),
  Duration maxRetry = const Duration(seconds: 30),
}) {
  late final StreamController<T> controller;
  RealtimeChannel? channel;
  Timer? timer;
  Timer? retryTimer;
  var delay = retryAfter;
  var running = false;
  var again = false;
  var firstSubscription = true;

  Future<void> read() async {
    if (running) {
      again = true;
      return;
    }
    running = true;
    try {
      do {
        again = false;
        try {
          final value = await fetch();
          delay = retryAfter;
          if (!controller.isClosed) controller.add(value);
        } on Object catch (error, stack) {
          if (controller.isClosed) continue;
          controller.addError(error, stack);
          retryTimer?.cancel();
          retryTimer = Timer(delay, read);
          delay = delay * 2 > maxRetry ? maxRetry : delay * 2;
        }
      } while (again && !controller.isClosed);
    } finally {
      running = false;
    }
  }

  void changed() {
    timer?.cancel();
    timer = Timer(debounce, read);
  }

  controller = StreamController<T>(
    onListen: () {
      read();
      final created = scope.client.channel('shop-${scope.shopId}-${_channelCounter++}');
      for (final table in tables) {
        created.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'shop_id', value: scope.shopId),
          callback: (_) => changed(),
        );
        // A deletion cannot be filtered: the old row only holds its key, so Supabase never sends it to the subscription above.
        // This one hears every deletion of the table and only triggers a read, which the database policies keep to the shop.
        created.onPostgresChanges(event: PostgresChangeEvent.delete, schema: 'public', table: table, callback: (_) => changed());
      }
      created.subscribe((status, error) {
        // A subscription that cannot be made (a table missing from the publication, the connection lost) is an error the
        // screens show; the read is tried again by its own timer in the meantime.
        if (status == RealtimeSubscribeStatus.channelError || status == RealtimeSubscribeStatus.timedOut) {
          if (!controller.isClosed) controller.addError(error ?? StateError('realtime: ${status.name}'));
          return;
        }
        if (status != RealtimeSubscribeStatus.subscribed) return;
        // The first subscription follows the read just started; a later one is a reconnection: read what was missed.
        if (firstSubscription) {
          firstSubscription = false;
        } else {
          changed();
        }
      });
      channel = created;
    },
    onCancel: () async {
      timer?.cancel();
      retryTimer?.cancel();
      final open = channel;
      if (open != null) await scope.client.removeChannel(open);
    },
  );
  return controller.stream;
}

/// The label of a variant read through `variant:variants(option1, option2)`: its option values joined (`Doré · 54`).
String variantLabelOf(Row? variant) => variant == null ? '' : [variant['option1'], variant['option2']].whereType<String>().join(' · ');
