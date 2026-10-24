import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../app/shell/ai_pause.dart';
import '../../core/formats.dart';
import '../../data/models/settings.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_icon_avatar.dart';
import '../../ui/components/cod_list.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/components/cod_segmented.dart';
import '../../ui/components/cod_select.dart';
import '../../ui/components/cod_switch.dart';
import '../../ui/components/cod_switch_row.dart';
import '../../ui/components/cod_text_field.dart';

/// « Réglages de l’IA »: the global switch, the tone, quiet hours, push notifications. Every change counts at once.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _shop = TextEditingController();
  final _budget = TextEditingController();
  final _freeDelivery = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _flush();
    _shop.dispose();
    _budget.dispose();
    _freeDelivery.dispose();
    super.dispose();
  }

  void _save(AiSettings Function(AiSettings settings) change) {
    final settings = ref.read(settingsProvider).value;
    if (settings != null) ref.read(settingsRepositoryProvider).saveSettings(change(settings));
  }

  Timer? _typing;
  Future<void> Function()? _pendingWrite;

  /// Text typed in a field is written once the seller pauses: a write per key could land out of order (« 90 » after « 900 »).
  void _saveTyped(AiSettings Function(AiSettings settings) change) {
    final settings = ref.read(settingsProvider).value;
    if (settings == null) return;
    final repository = ref.read(settingsRepositoryProvider);
    _typing?.cancel();
    _pendingWrite = () => repository.saveSettings(change(settings));
    _typing = Timer(const Duration(milliseconds: 600), _flush);
  }

  void _flush() {
    _typing?.cancel();
    final write = _pendingWrite;
    _pendingWrite = null;
    write?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final settings = ref.watch(settingsProvider).value;
    if (settings == null) return const SizedBox.shrink();
    if (!_loaded) {
      _shop.text = settings.shopName;
      _budget.text = '${settings.monthlyBudget}';
      _freeDelivery.text = settings.freeDeliveryFromDh == null ? '' : '${settings.freeDeliveryFromDh}';
      _loaded = true;
    }
    final paused = settings.paused;

    final body = <Widget>[
      _PauseCard(paused: paused),
      CodSectionHeader(title: l.settingsSectionShop),
      _Card(
        children: [
          CodTextField(
            label: l.settingsShopName,
            controller: _shop,
            help: l.settingsShopHint,
            onChanged: (text) => _saveTyped((s) => s.copyWith(shopName: text)),
          ),
          _Field(
            label: l.settingsTone,
            hint: _toneHint(l, settings.tone),
            child: CodSegmented<AiTone>(
              selected: settings.tone,
              onChanged: (tone) => _save((s) => s.copyWith(tone: tone)),
              segments: [for (final tone in AiTone.values) CodSegment(value: tone, label: _toneLabel(l, tone))],
            ),
          ),
        ],
      ),
      const SizedBox(height: CodSpace.space3),
      CodList(
        children: [
          CodSwitchRow(
            title: l.settingsEmojis,
            subtitle: l.settingsEmojisSub,
            value: settings.emojis,
            onChanged: (value) => _save((s) => s.copyWith(emojis: value)),
          ),
          CodSwitchRow(
            title: l.settingsParcel,
            subtitle: l.settingsParcelSub,
            value: settings.parcelOpeningAllowed,
            onChanged: (value) => _save((s) => s.copyWith(parcelOpeningAllowed: value)),
          ),
        ],
      ),
      CodSectionHeader(title: l.settingsSectionQuiet),
      _Card(
        children: [
          CodSwitchRow(
            padded: false,
            title: l.settingsQuiet,
            subtitle: l.settingsQuietSub,
            value: settings.quietHoursOn,
            onChanged: (value) => _save((s) => s.copyWith(quietHoursOn: value)),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CodSpace.space3,
            children: [
              Expanded(
                child: CodSelect<int>(
                  label: l.settingsFrom,
                  value: settings.quietStartHour,
                  options: [for (var hour = 0; hour < 24; hour++) hour],
                  optionLabel: (hour) => '${pad2(hour)}:00',
                  onChanged: (hour) => _save((s) => s.copyWith(quietStartHour: hour)),
                ),
              ),
              Expanded(
                child: CodSelect<int>(
                  label: l.settingsTo,
                  value: settings.quietEndHour,
                  options: [for (var hour = 0; hour < 24; hour++) hour],
                  optionLabel: (hour) => '${pad2(hour)}:00',
                  onChanged: (hour) => _save((s) => s.copyWith(quietEndHour: hour)),
                ),
              ),
            ],
          ),
          _Field(
            label: l.settingsFallback,
            hint: l.settingsFallbackSub,
            hintFirst: true,
            child: CodSegmented<int>(
              selected: settings.fallbackMinutes,
              onChanged: (minutes) => _save((s) => s.copyWith(fallbackMinutes: minutes)),
              segments: [
                for (final minutes in const [5, 15, 30, 60])
                  CodSegment(value: minutes, label: minutes == 60 ? l.durationHours(1) : l.durationMinutes(minutes)),
              ],
            ),
          ),
        ],
      ),
      CodSectionHeader(title: l.settingsSectionBudget),
      _Card(
        children: [
          CodTextField(
            label: l.settingsBudget,
            controller: _budget,
            help: l.settingsBudgetHint,
            keyboardType: TextInputType.number,
            suffix: l.unitDh,
            onChanged: (text) {
              final budget = int.tryParse(text.trim());
              if (budget != null && budget >= 0) _saveTyped((s) => s.copyWith(monthlyBudget: budget));
            },
          ),
          _Field(
            label: l.settingsBudgetAlert,
            hint: l.settingsBudgetAlertSub,
            child: CodSegmented<int>(
              selected: settings.budgetAlertPercent,
              onChanged: (percent) => _save((s) => s.copyWith(budgetAlertPercent: percent)),
              segments: [for (final percent in const [50, 70, 80, 90]) CodSegment(value: percent, label: '$percent\u00a0%')],
            ),
          ),
        ],
      ),
      CodSectionHeader(title: l.settingsSectionNegotiation),
      _Card(
        children: [
          _Field(
            label: l.settingsNegotiationMax,
            hint: l.settingsNegotiationMaxSub,
            child: CodSegmented<int>(
              selected: settings.negotiationMaxPercent,
              onChanged: (percent) => _save((s) => s.copyWith(negotiationMaxPercent: percent)),
              segments: [
                for (final percent in const [0, 5, 10, 15, 20]) CodSegment(value: percent, label: percent == 0 ? l.settingsNegotiationNone : '$percent\u00a0%'),
              ],
            ),
          ),
          CodTextField(
            label: l.settingsFreeDelivery,
            controller: _freeDelivery,
            help: l.settingsFreeDeliveryHint,
            keyboardType: TextInputType.number,
            suffix: l.unitDh,
            onChanged: (text) {
              final amount = int.tryParse(text.trim());
              if (text.trim().isEmpty) {
                _saveTyped((s) => s.copyWith(freeDeliveryFromDh: () => null));
              } else if (amount != null && amount > 0) {
                _saveTyped((s) => s.copyWith(freeDeliveryFromDh: () => amount));
              }
            },
          ),
        ],
      ),
      CodSectionHeader(title: l.settingsSectionPush),
      CodList(
        children: [
          CodSwitchRow(
            title: l.settingsNotifQuestions,
            subtitle: l.settingsNotifQuestionsSub,
            value: settings.notifyQuestions,
            onChanged: (value) => _save((s) => s.copyWith(notifyQuestions: value)),
          ),
          CodSwitchRow(
            title: l.settingsNotifOrders,
            subtitle: l.settingsNotifOrdersSub,
            value: settings.notifyOrders,
            onChanged: (value) => _save((s) => s.copyWith(notifyOrders: value)),
          ),
          CodSwitchRow(
            title: l.settingsNotifBudget,
            subtitle: l.settingsNotifBudgetSub,
            value: settings.notifyBudget,
            onChanged: (value) => _save((s) => s.copyWith(notifyBudget: value)),
          ),
          CodSwitchRow(
            title: l.settingsNotifRecap,
            subtitle: l.settingsNotifRecapSub,
            value: settings.notifyEveningRecap,
            onChanged: (value) => _save((s) => s.copyWith(notifyEveningRecap: value)),
          ),
        ],
      ),
      CodSectionHeader(title: l.settingsSectionMore),
      CodList(
        children: [
          for (final screen in const [AppScreen.rules, AppScreen.learned, AppScreen.sandbox])
            CodListRow(
              semanticLabel: screen.label(l),
              onTap: () => context.openScreen(screen),
              leading: CodIcon(screen.icon, color: c.text),
              trailing: CodIcon(CodIcons.chevronRight, size: CodSize.iconSm, color: c.textMuted),
              child: Text(screen.label(l), style: CodText.label.copyWith(color: c.text)),
            ),
        ],
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(title: l.navSettings),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: context.isDesktop ? 880 : double.infinity),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body),
            ),
          ),
        ),
      ],
    );
  }

  static String _toneLabel(AppLocalizations l, AiTone tone) => switch (tone) {
    AiTone.mirror => l.settingsToneMirror,
    AiTone.warm => l.settingsToneWarm,
    AiTone.sober => l.settingsToneSober,
  };

  static String _toneHint(AppLocalizations l, AiTone tone) => switch (tone) {
    AiTone.mirror => l.settingsToneMirrorHint,
    AiTone.warm => l.settingsToneWarmHint,
    AiTone.sober => l.settingsToneSoberHint,
  };
}

/// The global switch (`card` with the pause state): red outline and icon while the AI is paused.
class _PauseCard extends ConsumerWidget {
  const _PauseCard({required this.paused});

  final bool paused;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return Container(
      padding: const EdgeInsets.all(CodSpace.space4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(CodSpace.radiusLg),
        border: Border.all(color: paused ? c.danger : c.border),
        boxShadow: CodShadows.level1(context.brightness),
      ),
      child: Row(
        spacing: CodSpace.space3,
        children: [
          CodIconAvatar(
            icon: paused ? CodIcons.pause : CodIcons.ai,
            fg: paused ? c.danger : c.ai,
            bg: paused ? c.dangerSoft : c.aiSoft,
            size: 40,
            iconSize: CodSize.iconMd,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(paused ? l.settingsPausedTitle : l.settingsPauseOnTitle, style: CodText.label.copyWith(color: c.text)),
                Text(paused ? l.settingsPausedSub : l.settingsPauseOnSub, style: CodText.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
          CodSwitch(value: !paused, semanticLabel: l.settingsAiSwitch, onChanged: (_) => toggleAiPause(context, ref)),
        ],
      ),
    );
  }
}

/// A card holding fields 16 px apart (`card pad col g16`).
class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Container(
      padding: const EdgeInsets.all(CodSpace.space4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(CodSpace.radiusLg),
        border: Border.all(color: c.border),
        boxShadow: CodShadows.level1(context.brightness),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: CodSpace.space4, children: children),
    );
  }
}

/// A label, a control and a line of help (`field`).
class _Field extends StatelessWidget {
  const _Field({required this.label, required this.hint, required this.child, this.hintFirst = false});

  final String label;
  final String hint;
  final Widget child;

  /// The help sits between the label and the control.
  final bool hintFirst;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final help = Text(hint, style: CodText.caption.copyWith(color: c.textMuted));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(label, style: CodText.label.copyWith(color: c.text)),
        if (hintFirst) help,
        child,
        if (!hintFirst) help,
      ],
    );
  }
}
