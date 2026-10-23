import 'package:flutter/widgets.dart';

/// A part of a [CodWrapRow]: its widget, the width it asks for when the line is filled, and whether it takes the room left.
class CodWrapPart {
  const CodWrapPart({required this.child, required this.width, this.grows = false});

  final Widget child;

  /// Hypothetical size of the part (`flex-basis` clamped by `min-width`) used to decide where the line breaks.
  final double width;

  /// Takes the room left on its line (`flex: 1`); its content then wraps inside it.
  final bool grows;
}

/// A row that breaks into lines like a wrapping flex row (`display: flex; flex-wrap: wrap; gap`): parts are put on a
/// line while they fit, the next one starts a new line, and the part that grows takes what is left of its own line.
/// Flutter's `Wrap` cannot grow a child.
class CodWrapRow extends StatelessWidget {
  const CodWrapRow({super.key, required this.parts, this.gap = 10});

  final List<CodWrapPart> parts;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final lines = <List<CodWrapPart>>[[]];
      var used = 0.0;
      for (final part in parts) {
        final needed = lines.last.isEmpty ? part.width : used + gap + part.width;
        if (lines.last.isNotEmpty && needed > constraints.maxWidth) {
          lines.add([part]);
          used = part.width;
        } else {
          lines.last.add(part);
          used = needed;
        }
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: gap,
        children: [
          for (final line in lines)
            Row(
              spacing: gap,
              children: [for (final part in line) part.grows ? Expanded(child: part.child) : part.child],
            ),
        ],
      );
    },
  );
}
