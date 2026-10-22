import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_pressable.dart';

/// Bordered list container (`list`) with separators between rows.
class CodList extends StatelessWidget {
  const CodList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(CodSpace.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// List row (`li`): leading, title, one-line subtitle, trailing meta; selected rows get the start bar.
class CodListItem extends StatelessWidget {
  const CodListItem({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.selected = false,
    this.unread = false,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool selected;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    Widget row(bool hovered) => Container(
          constraints: const BoxConstraints(minHeight: CodProto.listItemMinH),
          padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: CodSpace.space3),
          color: selected ? c.brandPrimarySoft : (hovered ? c.surfaceHover : null),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: CodSpace.space3)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: CodText.label.copyWith(color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: CodText.bodySm.copyWith(
                          color: unread ? c.text : c.textMuted,
                          fontWeight: unread ? FontWeight.w500 : FontWeight.w400,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: CodSpace.space3), trailing!],
            ],
          ),
        );

    Widget content(bool hovered) => Stack(
          children: [
            row(hovered),
            if (selected)
              PositionedDirectional(
                start: 0,
                top: CodSpace.space2,
                bottom: CodSpace.space2,
                child: Container(
                  width: 3,
                  decoration: BoxDecoration(
                    color: c.brandSecondary,
                    borderRadius: const BorderRadiusDirectional.horizontal(end: Radius.circular(3)),
                  ),
                ),
              ),
          ],
        );

    if (onTap == null) return content(false);
    return CodPressable(
      onTap: onTap,
      selected: selected,
      scaleOnPress: false,
      builder: (context, state) => content(state.hovered),
    );
  }
}

/// Free-form list row (`li`): leading, any content, trailing; 56 px minimum, hover and press like [CodListItem].
class CodListRow extends StatelessWidget {
  const CodListRow({super.key, required this.child, this.leading, this.trailing, this.onTap, this.selected = false, this.semanticLabel});

  final Widget child;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool selected;

  /// Replaces the merged text of the row for screen readers.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    Widget row(bool hovered) => Container(
          constraints: const BoxConstraints(minHeight: CodProto.listItemMinH),
          padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: CodSpace.space3),
          color: selected ? c.brandPrimarySoft : (hovered ? c.surfaceHover : null),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: CodSpace.space3)],
              Expanded(child: child),
              if (trailing != null) ...[const SizedBox(width: CodSpace.space3), trailing!],
            ],
          ),
        );
    if (onTap == null) return row(false);
    return CodPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: semanticLabel,
      scaleOnPress: false,
      builder: (context, state) => semanticLabel == null ? row(state.hovered) : ExcludeSemantics(child: row(state.hovered)),
    );
  }
}
