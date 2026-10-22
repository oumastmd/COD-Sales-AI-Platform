import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A single piece of UI state with a setter (filter, search text, selected id, switches).
class ValueController<T> extends Notifier<T> {
  ValueController(this._initial);

  final T _initial;

  @override
  T build() => _initial;

  void set(T value) => state = value;

  void update(T Function(T current) change) => state = change(state);
}

/// `NotifierProvider` for a [ValueController] starting at [initial].
NotifierProvider<ValueController<T>, T> valueProvider<T>(T initial) =>
    NotifierProvider<ValueController<T>, T>(() => ValueController(initial));
