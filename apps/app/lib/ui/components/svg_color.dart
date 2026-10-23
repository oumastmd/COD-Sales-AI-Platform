import 'dart:ui';

/// A colour as `#rrggbb` for an SVG drawn from a string (the alpha channel is dropped).
String svgColor(Color color) => '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
