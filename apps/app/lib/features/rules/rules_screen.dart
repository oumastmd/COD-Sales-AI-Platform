import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/debouncer.dart';
import '../../data/models/knowledge.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_auto_text.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_icon_avatar.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/components/cod_text_field.dart';
import 'rules_actions.dart';
import 'rules_state.dart';

/// « Qualité et règles »: the sheet the AI answers about quality from, the phrases it must never say, and the way
/// exchanges and returns are handled. Everything is kept as it is typed; « Enregistrer » confirms.
class RulesScreen extends ConsumerStatefulWidget {
  const RulesScreen({super.key});

  @override
  ConsumerState<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends ConsumerState<RulesScreen> {
  final _quality = TextEditingController();
  final _policy = TextEditingController();
  final _newBanned = TextEditingController();
  bool _loaded = false;

  /// Typed text is written once the seller pauses (a write per key would be a request per letter); what is waiting is written as
  /// the screen closes.
  final _qualityTyping = Debouncer();
  final _policyTyping = Debouncer();

  @override
  void dispose() {
    _qualityTyping.dispose();
    _policyTyping.dispose();
    _quality.dispose();
    _policy.dispose();
    _newBanned.dispose();
    super.dispose();
  }

  void _addBanned() {
    if (addBannedPhrase(context, ref, _newBanned.text)) _newBanned.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rules = ref.watch(rulesProvider).value;
    if (rules == null) return const SizedBox.shrink();
    if (!_loaded) {
      _quality.text = rules.quality;
      _policy.text = rules.returnPolicy;
      _loaded = true;
    }
    final desktop = context.isDesktop;

    final left = <Widget>[
      _QualityField(controller: _quality, onChanged: (text) => _qualityTyping.run(rulesEdit(context, ref, (r) => r.copyWith(quality: text)))),
      const SizedBox(height: CodSpace.space3),
      _Preview(quality: rules.quality),
    ];
    final right = <Widget>[
      _BannedPhrases(rules: rules, controller: _newBanned, onAdd: _addBanned),
      const SizedBox(height: CodSpace.space3),
      _PolicyCard(controller: _policy, onChanged: (text) => _policyTyping.run(rulesEdit(context, ref, (r) => r.copyWith(returnPolicy: text)))),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: l.navRules,
          actions: [CodButton(label: l.rulesSave, size: CodButtonSize.small, onPressed: () => confirmRules(context, ref))],
        ),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: desktop ? 880 : double.infinity),
              // `hgrid`: two columns at 1.5 to 1 on a wide window; on a narrow one they follow each other with no space between.
              child: desktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 28,
                      children: [
                        Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: left)),
                        Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: right)),
                      ],
                    )
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...left, ...right]),
            ),
          ),
        ),
      ],
    );
  }
}

/// The « Informations produits et garanties » sheet: 168 px of text, counted against its 1 000 characters.
class _QualityField extends StatelessWidget {
  const _QualityField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(l.rulesQualityLabel, style: CodText.label.copyWith(color: c.text)),
        Text(l.rulesQualityHelp, style: CodText.caption.copyWith(color: c.textMuted)),
        CodTextField(
          semanticLabel: l.rulesQualityField,
          controller: controller,
          multiline: true,
          height: 168,
          maxLength: qualityMaxLength,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// What the AI would answer a customer asking if the jewel keeps its colour, from the sheet above.
class _Preview extends StatelessWidget {
  const _Preview({required this.quality});

  final String quality;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return Container(
      padding: const EdgeInsets.all(CodSpace.space3),
      decoration: BoxDecoration(color: c.aiSoft, borderRadius: BorderRadius.circular(CodSpace.radiusMd + 2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CodOverline(l.rulesPreviewTitle, color: c.ai),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CodSpace.space2,
            children: [
              CodIconAvatar(icon: CodIcons.ai, fg: c.onAi, bg: c.ai, size: 24, iconSize: 12),
              Expanded(child: CodAutoText(qualityPreview(l, quality), style: CodText.body.copyWith(color: c.text))),
            ],
          ),
        ],
      ),
    );
  }
}

/// The phrases the check before sending blocks: red chips to remove, a field to add one.
class _BannedPhrases extends ConsumerWidget {
  const _BannedPhrases({required this.rules, required this.controller, required this.onAdd});

  final ShopRules rules;
  final TextEditingController controller;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final highlighted = ref.watch(highlightedBannedPhraseProvider);
    final stats = ref.watch(shopStatsProvider).value;
    final seen = <String, int>{};
    final chips = [
      for (final phrase in rules.banned)
        CodChip(
          // The same phrase may be there twice: each copy keeps its own animation.
          key: ValueKey('$phrase#${seen.update(phrase, (n) => n + 1, ifAbsent: () => 0)}'),
          label: phrase,
          danger: true,
          highlighted: phrase == highlighted,
          onTap: null,
          onRemove: () => removeBannedPhrase(context, ref, phrase),
          removeLabel: l.rulesBannedRemove(phrase),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.rulesBannedLabel, style: CodText.label.copyWith(color: c.text)),
        const SizedBox(height: 6),
        Text(l.rulesBannedHelp, style: CodText.caption.copyWith(color: c.textMuted)),
        // 6 px on each side of the chips, of which 4 px are the touch area of the first and the last row.
        SizedBox(height: chips.isEmpty ? 12 : 2),
        CodChipWrap(children: chips),
        SizedBox(height: chips.isEmpty ? 0 : 2),
        Row(
          spacing: CodSpace.space2,
          children: [
            Expanded(
              child: CodTextField(
                semanticLabel: l.rulesBannedField,
                placeholder: l.rulesBannedPlaceholder,
                controller: controller,
                onSubmitted: (_) => onAdd(),
              ),
            ),
            CodButton(label: l.rulesBannedAdd, variant: CodButtonVariant.outline, onPressed: onAdd),
          ],
        ),
        const SizedBox(height: 6),
        if (stats != null)
          Text(
            stats.blockedThisWeek == 0 || stats.blockedTopWord.isEmpty
                ? l.rulesBlockedNone
                : l.rulesBlockedStat(stats.blockedThisWeek, stats.blockedTopWordCount, stats.blockedTopWord),
            style: CodText.caption.copyWith(color: c.textMuted),
          ),
      ],
    );
  }
}

/// Exchanges, returns and complaints: the AI promises nothing and hands over; the seller writes the policy here.
class _PolicyCard extends StatelessWidget {
  const _PolicyCard({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CodSpace.space2,
        children: [
          Row(
            spacing: CodSpace.space2,
            children: [
              const CodIcon(CodIcons.lock, size: CodSize.iconSm),
              Expanded(child: Text(l.rulesPolicyTitle, style: CodText.label.copyWith(color: c.text))),
            ],
          ),
          Text(l.rulesPolicyText, style: CodText.bodySm.copyWith(color: c.text)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              ExcludeSemantics(child: Text(l.rulesPolicyLabel, style: CodText.caption.copyWith(color: c.text))),
              CodTextField(semanticLabel: l.rulesPolicyLabel, controller: controller, multiline: true, onChanged: onChanged),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: CodButton(
              label: l.rulesGoHuman,
              variant: CodButtonVariant.ghost,
              size: CodButtonSize.small,
              horizontalPadding: 0,
              onPressed: () => context.openScreen(AppScreen.human),
            ),
          ),
        ],
      ),
    );
  }
}
