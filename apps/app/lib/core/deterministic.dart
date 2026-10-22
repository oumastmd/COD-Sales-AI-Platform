import 'dart:math' as math;

/// Deterministic pseudo-random value in [0, 1) for index [i]: `rnd` of the prototype, ported as is.
/// Feeds the 30 days of costs and the voice-note waveforms.
double rnd(num i) {
  final x = math.sin(i * 12.9898) * 43758.5453;
  return x - x.floorToDouble();
}
