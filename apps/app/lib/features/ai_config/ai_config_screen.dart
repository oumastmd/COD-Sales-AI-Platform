import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/debouncer.dart';
import '../../data/models/settings.dart';
import '../../data/providers.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_list.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/components/cod_segmented.dart';
import '../../ui/components/cod_states.dart';
import '../../ui/components/cod_switch_row.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';
import '../settings/settings_widgets.dart';
import 'ai_config_state.dart';

/// Limits of the database columns (`shop_settings`).
const storeKindMax = 80;
const storeProfileMax = 2000;
const aiInstructionsMax = 4000;

/// « Configuration de l’IA »: what the shop is and sells, the seller's own instructions, tone and emojis, how far the AI haggles —
/// all of it written by the seller — and, read only, the fixed rules of the platform that no instruction can override.
/// What is typed is saved once the seller pauses; the AI uses it from the next message.
class AiConfigScreen extends ConsumerStatefulWidget {
  const AiConfigScreen({super.key});

  @override
  ConsumerState<AiConfigScreen> createState() => _AiConfigScreenState();
}

class _AiConfigScreenState extends ConsumerState<AiConfigScreen> {
  final _kind = TextEditingController();
  final _profile = TextEditingController();
  final _instructions = TextEditingController();
  final _freeDelivery = TextEditingController();
  final _typing = Debouncer();
  bool _loaded = false;
  bool _closing = false;

  /// The settings as this screen last wrote them (or, when the database changed since, as it reads them): every change, typed
  /// or chosen, applies on top of it, so a tone chosen while a field waits for its pause is not written back to the old one.
  AiSettings? _current;
  AiSettings? _seen;

  /// The changes not written yet: applied again on top of the settings when the database sends a newer version meanwhile.
  final _pending = <AiSettings Function(AiSettings settings)>[];
  SettingsRepository? _repository;
  AppLocalizations? _l;

  @override
  void dispose() {
    // What was typed just before leaving is written too; no toast, the screen is gone (and `ref` with it).
    _closing = true;
    _typing.dispose();
    _kind.dispose();
    _profile.dispose();
    _instructions.dispose();
    _freeDelivery.dispose();
    super.dispose();
  }

  void _write() {
    final changes = [..._pending];
    _pending.clear();
    if (changes.isEmpty) return;
    // Applied by the repository to the settings as the database holds them: what another screen or device changed meanwhile stays.
    _repository?.updateSettings((fresh) => changes.fold<AiSettings>(fresh, (settings, apply) => apply(settings)));
    if (!_closing && mounted && _l != null) ref.read(codToastProvider.notifier).show(CodToastData(_l!.aiConfigSaved));
  }

  /// A choice (tone, switch): saved at once, with whatever was typed and not written yet.
  void _save(AppLocalizations l, AiSettings Function(AiSettings settings) change) {
    final settings = _current;
    if (settings == null) return;
    _pending.add(change);
    setState(() => _current = change(settings));
    _typing.run(_write);
    _typing.flush();
  }

  /// Typed text: written once the seller pauses. Every field typed in meanwhile goes into the same write (a pause of 600 ms
  /// between two fields must not lose the first).
  void _saveTyped(AppLocalizations l, AiSettings Function(AiSettings settings) change) {
    final settings = _current;
    if (settings == null) return;
    _pending.add(change);
    _current = change(settings);
    _typing.run(_write);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final read = ref.watch(settingsProvider).value;
    _repository = ref.watch(settingsRepositoryProvider);
    _l = l;
    if (read == null) return const SizedBox.shrink();
    if (read != _seen) {
      _seen = read;
      _current = _pending.fold<AiSettings>(read, (current, apply) => apply(current));
    }
    final settings = _current!;
    if (!_loaded) {
      _kind.text = settings.storeKind;
      _profile.text = settings.storeProfile;
      _instructions.text = settings.aiInstructions;
      _freeDelivery.text = settings.freeDeliveryFromDh == null ? '' : '${settings.freeDeliveryFromDh}';
      _loaded = true;
    }

    final body = <Widget>[
      Text(l.aiConfigIntro, style: CodText.bodySm.copyWith(color: c.textMuted)),
      CodSectionHeader(title: l.aiConfigSectionShop),
      SettingsCard(
        children: [
          CodTextField(
            label: l.aiConfigKind,
            placeholder: l.aiConfigKindPlaceholder,
            controller: _kind,
            maxLength: storeKindMax,
            onChanged: (text) => _saveTyped(l, (s) => s.copyWith(storeKind: text)),
          ),
          CodTextField(
            label: l.aiConfigProfile,
            help: l.aiConfigProfileHint,
            controller: _profile,
            multiline: true,
            maxLength: storeProfileMax,
            onChanged: (text) => _saveTyped(l, (s) => s.copyWith(storeProfile: text)),
          ),
        ],
      ),
      CodSectionHeader(title: l.aiConfigSectionInstructions),
      SettingsCard(
        children: [
          CodTextField(
            label: l.aiConfigInstructions,
            help: l.aiConfigInstructionsHint,
            placeholder: l.aiConfigInstructionsExample,
            controller: _instructions,
            multiline: true,
            height: 168,
            maxLength: aiInstructionsMax,
            onChanged: (text) => _saveTyped(l, (s) => s.copyWith(aiInstructions: text)),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: CodButton(
              label: l.aiConfigInstructionsReset,
              variant: CodButtonVariant.outline,
              size: CodButtonSize.small,
              icon: CodIcons.reset,
              onPressed: () {
                _instructions.text = l.aiConfigInstructionsDefault;
                _saveTyped(l, (s) => s.copyWith(aiInstructions: l.aiConfigInstructionsDefault));
                _typing.flush();
              },
            ),
          ),
        ],
      ),
      CodSectionHeader(title: l.aiConfigSectionTone),
      SettingsCard(
        children: [
          SettingsField(
            label: l.settingsTone,
            hint: _toneHint(l, settings.tone),
            child: CodSegmented<AiTone>(
              selected: settings.tone,
              onChanged: (tone) => _save(l, (s) => s.copyWith(tone: tone)),
              segments: [for (final tone in AiTone.values) CodSegment(value: tone, label: _toneLabel(l, tone))],
            ),
          ),
          CodSwitchRow(
            padded: false,
            title: l.settingsEmojis,
            subtitle: l.settingsEmojisSub,
            value: settings.emojis,
            onChanged: (value) => _save(l, (s) => s.copyWith(emojis: value)),
          ),
          CodSwitchRow(
            padded: false,
            title: l.aiConfigQuickReplies,
            subtitle: l.aiConfigQuickRepliesHelp,
            value: settings.quickReplies,
            onChanged: (value) => _save(l, (s) => s.copyWith(quickReplies: value)),
          ),
        ],
      ),
      CodSectionHeader(title: l.settingsSectionNegotiation),
      SettingsCard(
        children: [
          SettingsField(
            label: l.settingsNegotiationMax,
            hint: l.settingsNegotiationMaxSub,
            child: CodSegmented<int>(
              selected: settings.negotiationMaxPercent,
              onChanged: (percent) => _save(l, (s) => s.copyWith(negotiationMaxPercent: percent)),
              segments: [
                for (final percent in const [0, 5, 10, 15, 20]) CodSegment(value: percent, label: percent == 0 ? l.settingsNegotiationNone : '$percent %'),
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
                _saveTyped(l, (s) => s.copyWith(freeDeliveryFromDh: () => null));
              } else if (amount != null && amount > 0) {
                _saveTyped(l, (s) => s.copyWith(freeDeliveryFromDh: () => amount));
              }
            },
          ),
        ],
      ),
      CodSectionHeader(title: l.aiConfigSectionRules),
      const _FixedRules(),
      CodSectionHeader(title: l.aiConfigSectionTry),
      CodList(
        children: [
          CodListRow(
            semanticLabel: l.aiConfigTry,
            onTap: () => context.openScreen(AppScreen.sandbox),
            leading: CodIcon(AppScreen.sandbox.icon, color: c.text),
            trailing: CodIcon(CodIcons.chevronRight, size: CodSize.iconSm, color: c.textMuted),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.aiConfigTry, style: CodText.label.copyWith(color: c.text)),
                Text(l.aiConfigTrySub, style: CodText.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
        ],
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(title: l.navAiConfig),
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

/// The fixed rules of the platform, read only: they protect the shop's prices and customers and no instruction overrides them.
class _FixedRules extends ConsumerWidget {
  const _FixedRules();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final rules = ref.watch(aiRulesProvider);
    return SettingsCard(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CodSpace.space3,
          children: [
            CodIcon(CodIcons.shield, color: c.ai),
            Expanded(child: Text(l.aiConfigRulesExplain, style: CodText.bodySm.copyWith(color: c.text))),
          ],
        ),
        rules.when(
          loading: () => const CodSkeleton(height: 120),
          error: (_, _) => Text(l.aiConfigRulesError, style: CodText.bodySm.copyWith(color: c.danger)),
          data: (rules) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CodSpace.space2,
            children: [
              if (rules.language != Localizations.localeOf(context).languageCode) Text(l.aiConfigRulesLanguage, style: CodText.caption.copyWith(color: c.textMuted)),
              Container(
                constraints: const BoxConstraints(maxHeight: 320),
                padding: const EdgeInsets.all(CodSpace.space3),
                decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(CodSpace.radiusMd)),
                child: Scrollbar(
                  child: SingleChildScrollView(
                    child: Semantics(label: l.aiConfigRulesLabel, readOnly: true, child: SelectableText(rules.text, style: CodText.bodySm.copyWith(color: c.text))),
                  ),
                ),
              ),
              Text(l.aiConfigRulesVersion(rules.version), style: CodText.caption.copyWith(color: c.textMuted)),
            ],
          ),
        ),
      ],
    );
  }
}
