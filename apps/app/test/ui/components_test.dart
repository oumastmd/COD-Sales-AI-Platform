import 'package:cod_sales_app/ui/components/cod_badge.dart';
import 'package:cod_sales_app/ui/components/cod_button.dart';
import 'package:cod_sales_app/ui/components/cod_chip.dart';
import 'package:cod_sales_app/ui/components/cod_icon.dart';
import 'package:cod_sales_app/ui/components/cod_segmented.dart';
import 'package:cod_sales_app/ui/components/cod_states.dart';
import 'package:cod_sales_app/ui/components/cod_switch.dart';
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:cod_sales_app/ui/components/cod_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  group('CodButton', () {
    testWidgets('calls onPressed and exposes a labelled button', (tester) async {
      var taps = 0;
      await pumpCod(tester, Center(child: CodButton(label: 'Valider la commande', onPressed: () => taps++)));
      await tester.tap(find.text('Valider la commande'));
      expect(taps, 1);
      expect(
        tester.getSemantics(find.byType(CodButton)),
        matchesSemantics(label: 'Valider la commande', isButton: true, isEnabled: true, hasEnabledState: true, hasTapAction: true, hasFocusAction: true, isFocusable: true),
      );
    });

    testWidgets('is inert while disabled or loading', (tester) async {
      var taps = 0;
      await pumpCod(
        tester,
        Column(children: [
          const CodButton(label: 'Désactivé', onPressed: null),
          CodButton(label: 'Chargement', onPressed: () => taps++, loading: true),
        ]),
      );
      await tester.tap(find.text('Désactivé'), warnIfMissed: false);
      await tester.tap(find.byType(CodSpinner), warnIfMissed: false);
      expect(taps, 0);
      expect(find.byType(CodSpinner), findsOneWidget);
    });

    testWidgets('large buttons take the full width', (tester) async {
      await pumpCod(tester, CodButton(label: 'Envoyer', onPressed: () {}, size: CodButtonSize.large));
      expect(tester.getSize(find.byType(CodButton)).width, 390);
      expect(tester.getSize(find.byType(CodButton)).height, 56);
    });
  });

  testWidgets('CodBadge caps at 99+ and keeps its own width', (tester) async {
    await pumpCod(tester, const Wrap(children: [CodBadge(count: 120), CodBadge(count: 3)]));
    expect(find.text('99+'), findsOneWidget);
    expect(tester.getSize(find.byType(CodBadge).last).width, lessThan(40), reason: 'must not stretch to the row width');
  });

  testWidgets('CodChip shows its count, selection and remove action', (tester) async {
    var removed = false;
    await pumpCod(
      tester,
      Center(
        child: Row(children: [
          CodChip(label: 'Toutes', count: 24, selected: true, onTap: () {}),
          CodChip(label: 'casa', onTap: () {}, onRemove: () => removed = true, removeLabel: 'Retirer casa'),
        ]),
      ),
    );
    expect(find.text('24'), findsOneWidget);
    expect(tester.getSemantics(find.widgetWithText(CodChip, 'Toutes')), matchesSemantics(isSelected: true, hasSelectedState: true, isButton: true, label: 'Toutes\n24', isEnabled: true, hasEnabledState: true, hasTapAction: true, hasFocusAction: true, isFocusable: true));
    await tester.tap(find.bySemanticsLabel('Retirer casa'));
    expect(removed, isTrue);
    expect(tester.getSize(find.byType(CodChip).first).height, 44, reason: 'touch target');
  });

  testWidgets('CodSwitch toggles', (tester) async {
    var value = false;
    await pumpCod(
      tester,
      StatefulBuilder(
        builder: (context, setState) => Center(
          child: CodSwitch(value: value, onChanged: (v) => setState(() => value = v), semanticLabel: 'Agadir desservie'),
        ),
      ),
    );
    await tester.tap(find.byType(CodSwitch));
    await settle(tester);
    expect(value, isTrue);
  });

  testWidgets('CodSegmented selects one option', (tester) async {
    var selected = true;
    await pumpCod(
      tester,
      StatefulBuilder(
        builder: (context, setState) => CodSegmented<bool>(
          segments: const [CodSegment(value: true, label: 'Retenir pour toutes les clientes'), CodSegment(value: false, label: 'Cas particulier')],
          selected: selected,
          onChanged: (v) => setState(() => selected = v),
        ),
      ),
    );
    await tester.tap(find.text('Cas particulier'));
    expect(selected, isFalse);
  });

  testWidgets('CodTextField shows the error instead of the help and counts characters', (tester) async {
    await pumpCod(
      tester,
      const Column(children: [
        CodTextField(label: 'Téléphone', prefix: '+212', help: 'Aide', error: 'Téléphone invalide'),
        CodTextField(label: 'Fiche qualité', multiline: true, maxLength: 600),
      ]),
    );
    expect(find.text('Téléphone invalide'), findsOneWidget);
    expect(find.text('Aide'), findsNothing);
    expect(find.text('+212'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Plaqué or');
    await tester.pump();
    expect(find.text('9 / 600'), findsOneWidget);
  });

  testWidgets('directional icons are mirrored in right-to-left layouts', (tester) async {
    await pumpCod(
      tester,
      const Row(children: [CodIcon(CodIcons.chevronRight), CodIcon(CodIcons.bell)]),
      direction: TextDirection.rtl,
    );
    expect(find.descendant(of: find.byType(CodIcon).first, matching: find.byType(Transform)), findsOneWidget);
    expect(find.descendant(of: find.byType(CodIcon).last, matching: find.byType(Transform)), findsNothing);
  });

  group('CodToastController', () {
    test('keeps one toast, closes it after its duration and runs the action once', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final toasts = container.read(codToastProvider.notifier);
      var undone = 0;
      toasts.show(const CodToastData('Réponse envoyée à la cliente.'));
      toasts.show(CodToastData('Commande validée.', actionLabel: 'Annuler', onAction: () => undone++, countdown: true));
      expect(container.read(codToastProvider)!.text, 'Commande validée.');
      expect(container.read(codToastProvider)!.duration, const Duration(seconds: 5));
      toasts.runAction();
      expect(undone, 1);
      expect(container.read(codToastProvider), isNull);
    });

    testWidgets('dismisses itself after 3.8 s', (tester) async {
      late WidgetRef ref;
      await pumpCod(
        tester,
        CodToastHost(child: Consumer(builder: (context, r, _) {
          ref = r;
          return const SizedBox.expand();
        })),
      );
      ref.read(codToastProvider.notifier).show(const CodToastData('Photo ajoutée.'));
      await settle(tester);
      expect(find.text('Photo ajoutée.'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 3800));
      await settle(tester);
      expect(find.text('Photo ajoutée.'), findsNothing);
    });
  });
}
