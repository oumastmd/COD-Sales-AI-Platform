import 'dart:async';

/// Runs the last action asked, once the user paused for [delay]. Typing in a field must not write once per key: the writes
/// could land out of order (« 90 » after « 900 ») and the in-between values (« 3 » on the way to « 30 ») would be real data.
class Debouncer {
  Debouncer([this.delay = const Duration(milliseconds: 600)]);

  final Duration delay;
  Timer? _timer;
  void Function()? _pending;

  void run(void Function() action) {
    _timer?.cancel();
    _pending = action;
    _timer = Timer(delay, flush);
  }

  /// Runs what is waiting now (when the screen closes, so that nothing typed is lost).
  void flush() {
    _timer?.cancel();
    final action = _pending;
    _pending = null;
    action?.call();
  }

  void dispose() => flush();
}
