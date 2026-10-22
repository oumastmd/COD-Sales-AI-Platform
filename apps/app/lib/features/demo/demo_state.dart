import 'package:flutter/foundation.dart';

import '../../core/value_controller.dart';

/// Where the guided demo is (`demo` of the prototype): the step, the chapter lit in the bar, the caption.
@immutable
class DemoState {
  const DemoState({required this.caption, this.step = -1, this.chapter = 0, this.paused = false, this.ended = false});

  /// Index of the last step played; -1 before the first one.
  final int step;

  /// 0 to 4: « La cliente arrive »… « Sous contrôle ».
  final int chapter;
  final String caption;
  final bool paused;

  /// The last step played: the closing card is shown instead of the bar.
  final bool ended;

  static const chapterCount = 5;

  DemoState copyWith({int? step, int? chapter, String? caption, bool? paused, bool? ended}) => DemoState(
    step: step ?? this.step,
    chapter: chapter ?? this.chapter,
    caption: caption ?? this.caption,
    paused: paused ?? this.paused,
    ended: ended ?? this.ended,
  );
}

/// The demo running, or null when the seller explores freely.
final demoProvider = valueProvider<DemoState?>(null);
