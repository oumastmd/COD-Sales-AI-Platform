import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../app/shell/ai_pause.dart';
import '../../core/formats.dart';
import '../../data/models/settings.dart';
import '../../data/providers.dart';
import '../../data/repositories/settings_repository.dart';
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
import '../../ui/components/cod_toast.dart';
import 'settings_widgets.dart';

/// « Réglages de l’IA »: the global switch, the shop's name, quiet hours, budget, push notifications. (Tone, instructions and negotiation
/// are in « Configuration de l’IA ».) Every change counts at once.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _shop = TextEditingController();
  final _budget = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _flush();
    _shop.dispose();
    _budget.dispose();
    super.dispose();
  }

  /// The change is applied by the repository to the settings as the database holds them, so a change made right after another
  /// does not undo it.
  void _save(AiSettings Function(AiSettings settings) change) => _update(ref.read(settingsRepositoryProvider), change);

  void _update(SettingsRepository repository, AiSettings Function(AiSettings settings) change) {
    final toast = ref.read(codToastProvider.notifier);
    final failed = AppLocalizations.of(context).saveFailed;
    repository.updateSettings(change).catchError((Object _) => toast.show(CodToastData(failed)));
  }

  Timer? _typing;
  Future<void> Function()? _pendingWrite;

  /// Text typed in a field is written once the seller pauses: a write per key could land out of order (« 90 » after « 900 »).
  void _saveTyped(AiSettings Function(AiSettings settings) change) {
    final repository = ref.read(settingsRepositoryProvider);
    _typing?.cancel();
    _pendingWrite = () => repository.updateSettings(change);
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
      _loaded = true;
    }
    final paused = settings.paused;

    final body = <Widget>[
      _PauseCard(paused: paused),
      CodSectionHeader(title: l.settingsSectionShop),
      SettingsCard(
        children: [
          CodTextField(
            label: l.settingsShopName,
            controller: _shop,
            help: l.settingsShopHint,
            onChanged: (text) => _saveTyped((s) => s.copyWith(shopName: text)),
          ),
        ],
      ),
      const SizedBox(height: CodSpace.space3),
      CodList(
        children: [
          CodSwitchRow(
            title: l.settingsParcel,
            subtitle: l.settingsParcelSub,
            value: settings.parcelOpeningAllowed,
            onChanged: (value) => _save((s) => s.copyWith(parcelOpeningAllowed: value)),
          ),
        ],
      ),
      CodSectionHeader(title: l.settingsSectionQuiet),
      SettingsCard(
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
          SettingsField(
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
      SettingsCard(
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
          SettingsField(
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
          for (final screen in const [AppScreen.aiConfig, AppScreen.rules, AppScreen.learned, AppScreen.sandbox])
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
