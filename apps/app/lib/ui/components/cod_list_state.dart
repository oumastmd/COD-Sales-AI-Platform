import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import 'cod_button.dart';
import 'cod_icon.dart';
import 'cod_states.dart';

/// How lists are shown, to review the loading, empty and error states (`etat` in the prototype).
enum ListDisplay { normal, loading, empty, error }

/// What a list shows: its [child], a [skeleton] while loading, the empty state (no items, or forced), or the error with « Réessayer ».
class CodListStateView extends StatelessWidget {
  const CodListStateView({
    super.key,
    required this.display,
    required this.isEmpty,
    required this.skeleton,
    required this.emptyIcon,
    required this.emptyTitle,
    this.emptyMessage,
    required this.errorTitle,
    this.errorIcon,
    this.errorMessage,
    this.retryIcon,
    required this.onRetry,
    required this.child,
  });

  final ListDisplay display;

  /// No items to show with the current filters.
  final bool isEmpty;
  final Widget skeleton;
  final CodIcons emptyIcon;
  final String emptyTitle;
  final String? emptyMessage;
  final String errorTitle;

  /// The prototype's error states differ per list: most are a title and « Réessayer »; the conversations add an icon,
  /// a hint and an icon on the button.
  final CodIcons? errorIcon;
  final String? errorMessage;
  final CodIcons? retryIcon;
  final VoidCallback onRetry;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return switch (display) {
      ListDisplay.loading => skeleton,
      ListDisplay.error => SingleChildScrollView(
        child: CodEmptyState(
          icon: errorIcon,
          error: true,
          title: errorTitle,
          message: errorMessage,
          action: CodButton(label: l.actionRetry, icon: retryIcon, variant: CodButtonVariant.outline, onPressed: onRetry),
        ),
      ),
      ListDisplay.empty => SingleChildScrollView(
        child: CodEmptyState(icon: emptyIcon, title: emptyTitle, message: emptyMessage),
      ),
      ListDisplay.normal when isEmpty => SingleChildScrollView(
        child: CodEmptyState(icon: emptyIcon, title: emptyTitle, message: emptyMessage),
      ),
      ListDisplay.normal => child,
    };
  }
}

/// Placeholder rows shaped like a list of avatar + two lines (`skel5`).
class CodAvatarRowsSkeleton extends StatelessWidget {
  const CodAvatarRowsSkeleton({super.key, this.rows = 5});

  final int rows;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(CodSpace.space4),
    child: Column(
      children: [
        for (var i = 0; i < rows; i++) ...[
          if (i > 0) const SizedBox(height: CodSpace.space4),
          const Row(
            children: [
              CodSkeleton(width: 40, height: 40, circle: true),
              SizedBox(width: CodSpace.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FractionallySizedBox(widthFactor: 0.5, child: CodSkeleton(height: 12)),
                    SizedBox(height: CodSpace.space2),
                    FractionallySizedBox(widthFactor: 0.85, child: CodSkeleton(height: 10)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}
