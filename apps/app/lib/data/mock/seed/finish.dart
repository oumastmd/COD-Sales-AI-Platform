/// The finishes of the demo shop's jewels. Only the demo data knows them: a variant's options are plain text everywhere else.
enum Finish {
  gold('Doré'),
  silver('Argenté'),
  rose('Or rose');

  const Finish(this.label);

  final String label;
}

/// `Doré · 54`, or `Doré` for a jewel without size.
String variantLabelOf(Finish finish, [String? size]) => size == null ? finish.label : '${finish.label} · $size';
