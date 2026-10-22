import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/cod_tokens.dart';

/// Frame of the screens outside the app (welcome, sign-in): the page colour and a column at most 460 px wide, centred
/// (`.auth .ac`). On a phone the column is the whole width.
class AuthPage extends StatelessWidget {
  const AuthPage({super.key, required this.child});

  final Widget child;

  static const columnWidth = 460.0;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.cod.bg,
    child: Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => Padding(
            padding: EdgeInsets.symmetric(horizontal: math.max(0.0, (box.maxWidth - columnWidth) / 2)),
            child: child,
          ),
        ),
      ),
    ),
  );
}
