import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';

@immutable
class CodPressState {
  const CodPressState({required this.hovered, required this.pressed, required this.focused, required this.enabled});

  final bool hovered;
  final bool pressed;
  final bool focused;
  final bool enabled;
}

/// Hover, press (scale 0.98) and keyboard focus ring shared by every tappable component.
/// The ring only shows for keyboard focus, like `:focus-visible`.
class CodPressable extends StatefulWidget {
  const CodPressable({
    super.key,
    required this.onTap,
    required this.builder,
    this.borderRadius = BorderRadius.zero,
    this.semanticLabel,
    this.isButton = true,
    this.selected,
    this.toggled,
    this.scaleOnPress = true,
  });

  final VoidCallback? onTap;
  final Widget Function(BuildContext context, CodPressState state) builder;
  final BorderRadius borderRadius;
  final String? semanticLabel;
  final bool isButton;
  final bool? selected;
  final bool? toggled;
  final bool scaleOnPress;

  @override
  State<CodPressable> createState() => _CodPressableState();
}

class _CodPressableState extends State<CodPressable> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onTap != null;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final state = CodPressState(hovered: _hovered && _enabled, pressed: _pressed, focused: _focused, enabled: _enabled);
    Widget child = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: widget.borderRadius,
        boxShadow: _focused ? CodShadows.focusRing(context.cod, context.brightness) : null,
      ),
      child: widget.builder(context, state),
    );
    if (widget.scaleOnPress) {
      child = AnimatedScale(
        scale: _pressed ? 0.98 : 1,
        duration: CodMotion.of(context, CodMotion.durationInstant),
        child: child,
      );
    }
    return Semantics(
      container: true,
      button: widget.isButton,
      enabled: _enabled,
      selected: widget.selected,
      toggled: widget.toggled,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            widget.onTap?.call();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: _enabled ? (_) => _setPressed(true) : null,
          onTapUp: _enabled ? (_) => _setPressed(false) : null,
          onTapCancel: _enabled ? () => _setPressed(false) : null,
          child: child,
        ),
      ),
    );
  }
}
