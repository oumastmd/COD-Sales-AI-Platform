import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/bidi.dart';
import '../../core/formats.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_auto_text.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_icon_avatar.dart';
import '../../ui/components/cod_list.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/labels/event_labels.dart';
import '../../ui/style/status_style.dart';
import 'home_state.dart';

/// « Ce que l’IA vient de faire »: the 5 latest events, each opening what it is about.
class HomeActivitySection extends ConsumerWidget {
  const HomeActivitySection({super.key, required this.home});

  final HomeState home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final customers = ref.watch(customersByIdProvider);
    final products = ref.watch(productsByIdProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodSectionHeader(
          title: l.homeActivityTitle,
          trailing: CodButton(
            label: l.homeSeeAll,
            size: CodButtonSize.small,
            variant: CodButtonVariant.ghost,
            onPressed: () => context.openTab(AppScreen.conversations),
          ),
        ),
        CodList(
          children: [
            for (final activity in home.activity)
              () {
                final style = activityStyle(c, activity.kind);
                final text = activityText(l, activity, customers, products);
                return CodListRow(
                  onTap: () => followTarget(context, activity.target),
                  leading: CodIconAvatar(icon: style.icon, fg: style.tone.fg, bg: style.tone.bg),
                  semanticLabel: '$text, ${hhmm(activity.at)}',
                  trailing: Text(
                    context.ltr(hhmm(activity.at)),
                    style: CodText.caption.copyWith(color: c.textMuted, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                  child: CodAutoText(text, style: CodText.bodySm.copyWith(color: c.text)),
                );
              }(),
          ],
        ),
      ],
    );
  }
}
