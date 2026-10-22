import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/display_text.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_avatar.dart';
import '../../ui/components/cod_badge.dart';
import '../../ui/components/cod_banner.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_illustration.dart';
import '../../ui/components/cod_list.dart';
import '../../ui/components/cod_logo.dart';
import '../../ui/components/cod_segmented.dart';
import '../../ui/components/cod_sheet.dart';
import '../../ui/components/cod_states.dart';
import '../../ui/components/cod_switch.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';

/// Internal page: every base component in all its states, light and dark (side by side on desktop).
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  Brightness _mobileTheme = Brightness.light;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (context.isDesktop) {
      return const Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _ThemedPane(brightness: Brightness.light)),
          Expanded(child: _ThemedPane(brightness: Brightness.dark)),
        ],
      );
    }
    return _ThemedPane(
      brightness: _mobileTheme,
      header: CodSegmented<Brightness>(
        segments: [
          CodSegment(value: Brightness.light, label: l.galleryThemeLight),
          CodSegment(value: Brightness.dark, label: l.galleryThemeDark),
        ],
        selected: _mobileTheme,
        onChanged: (b) => setState(() => _mobileTheme = b),
      ),
    );
  }
}

class _ThemedPane extends StatelessWidget {
  const _ThemedPane({required this.brightness, this.header});

  final Brightness brightness;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final theme = brightness == Brightness.light ? CodTheme.light() : CodTheme.dark();
    return Theme(
      data: theme,
      child: Builder(
        builder: (context) {
          final c = context.cod;
          final l = AppLocalizations.of(context);
          return Material(
            color: c.bg,
            child: DefaultTextStyle(
              style: CodText.body.copyWith(color: c.text),
              child: ListView(
                padding: const EdgeInsets.all(CodSpace.space6),
                children: [
                  Text(
                    '${l.galleryTitle} · ${brightness == Brightness.light ? l.galleryThemeLight : l.galleryThemeDark}',
                    style: context.display(CodText.titleLg).copyWith(color: c.text),
                  ),
                  if (header != null) ...[const SizedBox(height: CodSpace.space4), header!],
                  ..._sections(context, l),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _sections(BuildContext context, AppLocalizations l) {
    void noop() {}
    return [
      _Section(l.gallerySectionButtons, [
        _Wrap([
          CodButton(label: l.sampleValidateOrder, onPressed: noop, icon: CodIcons.check),
          CodButton(label: l.sampleEdit, onPressed: noop, variant: CodButtonVariant.secondary, icon: CodIcons.pencil),
          CodButton(label: l.sampleTakeOver, onPressed: noop, variant: CodButtonVariant.outline, icon: CodIcons.hand),
          CodButton(label: l.sampleSeeConversation, onPressed: noop, variant: CodButtonVariant.ghost),
          CodButton(label: l.sampleDeleteCity, onPressed: noop, variant: CodButtonVariant.danger, icon: CodIcons.trash),
          CodButton(label: l.sampleCancelOrder, onPressed: noop, variant: CodButtonVariant.dangerGhost),
        ]),
        _Wrap([
          CodButton(label: l.sampleExport, onPressed: noop, size: CodButtonSize.small, variant: CodButtonVariant.outline, icon: CodIcons.download),
          CodButton(label: l.galleryStateDisabled, onPressed: null),
          CodButton(label: l.galleryStateDisabled, onPressed: null, variant: CodButtonVariant.outline),
          CodButton(label: l.galleryStateLoading, onPressed: noop, loading: true),
          CodButton(label: l.galleryStateLoading, onPressed: noop, loading: true, variant: CodButtonVariant.outline),
        ]),
        CodButton(label: l.sampleSendToCustomer, onPressed: noop, size: CodButtonSize.large, icon: CodIcons.send),
        CodButton(label: l.samplePauseAi, onPressed: noop, size: CodButtonSize.large, variant: CodButtonVariant.danger, icon: CodIcons.pause),
        _Wrap([
          CodIconButton(icon: CodIcons.bell, semanticLabel: l.sampleNotifications, onPressed: noop, badge: 7),
          CodIconButton(icon: CodIcons.chevronLeft, semanticLabel: l.sampleBack, onPressed: noop),
          CodIconButton(icon: CodIcons.search, semanticLabel: l.sampleSearch, onPressed: null),
        ]),
      ]),
      _Section(l.gallerySectionFields, [
        CodTextField(label: l.sampleEmail, initialValue: l.sampleEmailValue),
        CodTextField(label: l.samplePhone, prefix: l.phonePrefix, help: l.samplePhoneHelp, keyboardType: TextInputType.phone),
        CodTextField(label: l.samplePhone, prefix: l.phonePrefix, error: l.samplePhoneError, initialValue: '5 61'),
        CodTextField(label: l.sampleFee, suffix: l.unitDh, initialValue: '19', keyboardType: TextInputType.number),
        CodTextField(label: l.sampleShopName, enabled: false, initialValue: l.appTitle),
        CodTextField(label: l.sampleQuality, placeholder: l.sampleQualityPlaceholder, multiline: true, maxLength: 600),
        CodTextField(semanticLabel: l.sampleComposePlaceholder, placeholder: l.sampleComposePlaceholder),
      ]),
      _Section(l.gallerySectionChips, [
        _Wrap([
          CodChip(label: l.sampleChipAll, count: 24, selected: true, onTap: noop),
          CodChip(label: l.sampleChipUnread, count: 3, onTap: noop),
          CodChip(label: l.sampleChipQuestions, icon: CodIcons.bell, onTap: noop),
          CodChip(label: l.sampleChipWithOrder, onTap: null),
          CodChip(label: l.sampleChipCasa, onTap: noop, onRemove: noop, removeLabel: l.sampleChipRemoveCasa),
        ]),
        _Wrap([
          CodTag(label: l.sampleTagYou, icon: CodIcons.hand),
          CodTag(label: l.sampleTagAi, tone: CodTagTone.ai, icon: CodIcons.ai),
          CodTag(label: l.sampleTagFree, tone: CodTagTone.whatsapp),
          CodTag(label: l.sampleTagWaiting, tone: CodTagTone.warning, icon: CodIcons.bell),
          CodTag(label: l.sampleTagOutOfStock, tone: CodTagTone.danger),
          CodTag(label: l.sampleTagReady, tone: CodTagTone.success),
          CodTag(label: l.sampleTagUnknown, tone: CodTagTone.info),
          CodTag(label: l.sampleTagBestSeller, tone: CodTagTone.accent),
          CodTag(label: l.sampleTagNew, tone: CodTagTone.primary),
        ]),
      ]),
      _Section(l.gallerySectionBadges, [
        const _Wrap([
          CodBadge(count: 3),
          CodBadge(count: 12, variant: CodBadgeVariant.neutral),
          CodBadge(count: 3, variant: CodBadgeVariant.warning),
          CodBadge(count: 7, variant: CodBadgeVariant.brand),
          CodBadge(count: 120),
          CodBadge(count: 4, small: true),
          CodDot(),
        ]),
      ]),
      _Section(l.gallerySectionCards, [
        CodCard(child: _CardText(title: l.sampleCardTitle, text: l.sampleCardText)),
        CodCard(onTap: noop, child: _CardText(title: l.sampleCardInteractive, text: l.sampleCardInteractiveText)),
        CodCard(selected: true, child: _CardText(title: l.sampleCardSelected, text: l.sampleCardText)),
      ]),
      _Section(l.gallerySectionLists, [
        CodList(children: [
          CodListItem(
            leading: const CodAvatar(initials: 'NA', tone: CodAvatarTone.postponed, whatsapp: true),
            title: l.sampleRowNora,
            subtitle: l.sampleRowNoraText,
            trailing: const _Meta('21:33'),
            onTap: noop,
          ),
          CodListItem(
            leading: const CodAvatar(initials: 'HM', tone: CodAvatarTone.duplicate, whatsapp: true),
            title: l.sampleRowHajar,
            subtitle: l.sampleRowHajarText,
            unread: true,
            trailing: const CodBadge(count: 1, variant: CodBadgeVariant.brand),
            onTap: noop,
          ),
          CodListItem(
            leading: const CodAvatar(initials: 'KE', tone: CodAvatarTone.shipped, whatsapp: true),
            title: l.sampleRowKhadija,
            subtitle: l.sampleRowKhadijaText,
            selected: true,
            trailing: const _Meta('21:19'),
            onTap: noop,
          ),
        ]),
      ]),
      _Section(l.gallerySectionAvatars, [
        _Wrap([
          for (final (i, t) in CodAvatarTone.values.indexed) CodAvatar(initials: _initials[i], tone: t),
          const CodAvatar.ai(),
          const CodAvatar.seller(initials: 'S'),
          const CodAvatar(initials: 'SB', tone: CodAvatarTone.confirmed, size: CodAvatarSize.small),
          const CodAvatar(initials: 'SB', tone: CodAvatarTone.confirmed, size: CodAvatarSize.large, whatsapp: true),
        ]),
      ]),
      _Section(l.gallerySectionChoices, [
        const _SegmentedDemo(),
        _Wrap([
          CodSwitch(value: true, onChanged: (_) {}, semanticLabel: l.sampleQuietHours),
          CodSwitch(value: false, onChanged: (_) {}, semanticLabel: l.sampleAgadirServed),
          CodSwitch(value: true, onChanged: null, semanticLabel: l.sampleEveningRecap),
        ]),
      ]),
      _Section(l.gallerySectionSheet, [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: CodButton(
            label: l.sampleAddCity,
            icon: CodIcons.plus,
            variant: CodButtonVariant.outline,
            onPressed: () => showCodSheet<void>(context, title: l.sampleAddCity, builder: (context) => _CitySheet(l)),
          ),
        ),
        CodSheet(title: l.sampleAddCity, child: _CitySheet(l)),
      ]),
      _Section(l.gallerySectionToasts, [
        CodToast(data: CodToastData(l.sampleToastSent)),
        CodToast(data: CodToastData(l.sampleToastValidated, actionLabel: l.sampleUndo, countdown: true), onAction: noop),
        Consumer(
          builder: (context, ref, _) => Align(
            alignment: AlignmentDirectional.centerStart,
            child: CodButton(
              label: l.sampleShowToast,
              variant: CodButtonVariant.outline,
              onPressed: () => ref.read(codToastProvider.notifier).show(CodToastData(l.sampleToastPhoto)),
            ),
          ),
        ),
      ]),
      _Section(l.gallerySectionBanners, [
        CodBanner(text: l.sampleBannerQuiet, tone: CodBannerTone.quiet, icon: CodIcons.moon),
        CodBanner(
          text: l.sampleBannerPaused,
          tone: CodBannerTone.paused,
          icon: CodIcons.pause,
          action: CodButton(label: l.sampleResume, onPressed: noop, size: CodButtonSize.small, variant: CodButtonVariant.outline),
        ),
        CodBanner(text: l.sampleBannerOffline, tone: CodBannerTone.warning, icon: CodIcons.alert),
      ]),
      _Section(l.gallerySectionStates, [
        const _SkeletonRows(),
        CodCard(child: CodEmptyState(icon: CodIcons.conversation, title: l.sampleEmptyTitle, message: l.sampleEmptyText)),
        CodCard(
          child: CodEmptyState(illustration: CodIllustrations.escalationsEmpty, title: l.sampleEmptyEscTitle, message: l.sampleEmptyEscText),
        ),
        CodCard(
          child: CodEmptyState(
            icon: CodIcons.alert,
            error: true,
            title: l.sampleErrorTitle,
            message: l.sampleErrorText,
            action: CodButton(label: l.sampleRetry, onPressed: noop, variant: CodButtonVariant.outline, icon: CodIcons.undo),
          ),
        ),
      ]),
      _Section(l.gallerySectionIcons, [
        _Wrap([
          for (final icon in CodIcons.values)
            Tooltip(message: icon.file, child: CodIcon(icon, size: CodSize.iconLg, semanticLabel: icon.file)),
        ]),
      ]),
      _Section(l.gallerySectionLogo, [
        _Wrap([
          CodLogo(height: 40, semanticLabel: l.appTitle),
          CodLogo(variant: CodLogoVariant.vertical, height: 96, semanticLabel: l.appTitle),
          CodLogo(variant: CodLogoVariant.symbol, height: 48, semanticLabel: l.appTitle),
        ]),
      ]),
      _Section(l.gallerySectionIllustrations, [
        _Wrap([for (final i in CodIllustrations.values) CodIllustration(i)]),
      ]),
    ];
  }
}

const _initials = ['SB', 'IR', 'HM', 'NA', 'KE', 'GB', 'FL', 'ZA'];

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: CodSpace.space8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text(title, style: CodText.heading.copyWith(color: context.cod.text))),
            for (final child in children) ...[const SizedBox(height: CodSpace.space3), child],
          ],
        ),
      );
}

class _Wrap extends StatelessWidget {
  const _Wrap(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: CodSpace.space3,
        runSpacing: CodSpace.space3,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      );
}

class _CardText extends StatelessWidget {
  const _CardText({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: CodText.subheading.copyWith(color: context.cod.text)),
          Text(text, style: CodText.bodySm.copyWith(color: context.cod.textMuted)),
        ],
      );
}

class _Meta extends StatelessWidget {
  const _Meta(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: CodText.caption.copyWith(color: context.cod.textMuted, fontFeatures: const [FontFeature.tabularFigures()]),
      );
}

class _SegmentedDemo extends StatefulWidget {
  const _SegmentedDemo();

  @override
  State<_SegmentedDemo> createState() => _SegmentedDemoState();
}

class _SegmentedDemoState extends State<_SegmentedDemo> {
  bool _general = true;
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      children: [
        CodSegmented<bool>(
          segments: [CodSegment(value: true, label: l.sampleRemember), CodSegment(value: false, label: l.sampleParticular)],
          selected: _general,
          onChanged: (v) => setState(() => _general = v),
        ),
        const SizedBox(height: CodSpace.space3),
        CodSegmented<int>(
          segments: [CodSegment(value: 7, label: l.sample7Days), CodSegment(value: 30, label: l.sample30Days)],
          selected: _days,
          onChanged: (v) => setState(() => _days = v),
        ),
      ],
    );
  }
}

class _SkeletonRows extends StatelessWidget {
  const _SkeletonRows();

  @override
  Widget build(BuildContext context) => CodCard(
        child: Column(
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: CodSpace.space2),
                child: Row(
                  children: [
                    const CodSkeleton(width: CodSize.avatarMd, height: CodSize.avatarMd, circle: true),
                    const SizedBox(width: CodSpace.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FractionallySizedBox(widthFactor: 0.5 + i * 0.1, child: const CodSkeleton(height: 14)),
                          const SizedBox(height: CodSpace.space2),
                          const CodSkeleton(height: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
}

class _CitySheet extends StatelessWidget {
  const _CitySheet(this.l);

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CodTextField(label: l.sampleCity),
          const SizedBox(height: CodSpace.space4),
          CodTextField(label: l.sampleFee, suffix: l.unitDh, keyboardType: TextInputType.number),
          const SizedBox(height: CodSpace.space6),
          CodButton(label: l.sampleAddCityConfirm, onPressed: () => Navigator.maybePop(context), block: true),
        ],
      );
}
