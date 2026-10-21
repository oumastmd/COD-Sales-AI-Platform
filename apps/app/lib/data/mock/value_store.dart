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
    listener.add(_value);
    final subscription = _changes.stream.listen(listener.add, onDone: listener.close);
    listener.onCancel = subscription.cancel;
  });

  Future<void> close() => _changes.close();
}
