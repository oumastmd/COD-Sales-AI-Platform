import 'dart:async';

/// A value that can be watched: each listener gets the current value, then every change.
/// Stands in for the realtime subscriptions of the future backend.
class ValueStore<T> {
  ValueStore(this._value);

  T _value;
  final _changes = StreamController<T>.broadcast(sync: true);

  T get value => _value;

  set value(T next) {
    _value = next;
    _changes.add(next);
  }

  void update(T Function(T current) change) => value = change(_value);

  Stream<T> watch() => Stream<T>.multi((listener) {
    // Subscribe and register the cancellation before the first value: a listener that cancels while
    // receiving it (`first`) must not leave the subscription behind.
    final subscription = _changes.stream.listen(listener.add, onDone: listener.close);
    listener.onCancel = subscription.cancel;
    listener.add(_value);
  });

  Future<void> close() => _changes.close();
}
