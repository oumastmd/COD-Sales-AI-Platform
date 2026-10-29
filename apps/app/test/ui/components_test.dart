import 'package:cod_sales_app/theme/cod_tokens.dart';
import 'package:cod_sales_app/ui/components/cod_badge.dart';
import 'package:cod_sales_app/ui/components/cod_button.dart';
import 'package:cod_sales_app/ui/components/cod_chip.dart';
import 'package:cod_sales_app/ui/components/cod_choices.dart';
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
  group('CodChoices', () {
    testWidgets('shows the text, the label of a list and each choice; a tap gives its index', (tester) async {
      final taps = <int>[];
      await pumpCod(
        tester,
        CodChoices(text: 'اختر الفئة:', listButton: 'الفئات', choices: const [(title: 'Bagues', description: '3 منتجات'), (title: 'Colliers', description: null)], onTap: taps.add),
      );
      expect(find.text('اختر الفئة:'), findsOneWidget);
      expect(find.text('الفئات'), findsOneWidget);
      await tester.tap(find.text('Colliers'));
      expect(taps, [1]);
      expect(find.text('Bagues · 3 منتجات'), findsOneWidget);
    });
  });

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

  group('CodTextField text', () {
    testWidgets('a single line is as high as asked: 48 px, or 44 px for the fee of a city', (tester) async {
      await pumpCod(
        tester,
        const Column(children: [
          CodTextField(semanticLabel: 'Nom', initialValue: 'Agadir'),
          CodTextField(semanticLabel: 'Tarif', initialValue: '19', height: 44),
        ]),
      );
      expect(tester.getSize(find.byType(AnimatedContainer).first).height, 48);
      expect(tester.getSize(find.byType(AnimatedContainer).last).height, 44);
    });

    testWidgets('the placeholder shows while the field is empty and goes with the first letter', (tester) async {
      await pumpCod(tester, const CodTextField(semanticLabel: 'Nouvelle phrase interdite', placeholder: 'Ex. ne noircit jamais'));
      expect(find.text('Ex. ne noircit jamais'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'a');
      await tester.pump();
      expect(find.text('Ex. ne noircit jamais'), findsNothing);
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      expect(find.text('Ex. ne noircit jamais'), findsOneWidget);
    });

    testWidgets('the counter groups thousands and the text stops at the limit', (tester) async {
      await pumpCod(tester, const SingleChildScrollView(child: CodTextField(semanticLabel: 'Fiche', multiline: true, maxLength: 1000, height: 168)));
      expect(find.text(fr('0 / 1 000')), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'a' * 1200);
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text.length, 1000);
      expect(find.text(fr('1 000 / 1 000')), findsOneWidget);
      expect(tester.getSize(find.byType(AnimatedContainer)).height, greaterThanOrEqualTo(168));
    });

    testWidgets('a tap in the empty part of a tall field puts the cursor in it', (tester) async {
      await pumpCod(tester, const CodTextField(semanticLabel: 'Fiche', multiline: true, height: 168, initialValue: 'Plaqué or'));
      final box = tester.getRect(find.byType(AnimatedContainer));
      await tester.tapAt(Offset(box.center.dx, box.bottom - 10));
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
    });
  });

  testWidgets('CodButton without its label is the icon alone, 40 px wide when small, and still says what it does', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await pumpCod(
      tester,
      Center(
        child: CodButton(
          label: 'Supprimer',
          icon: CodIcons.trash,
          showLabel: false,
          variant: CodButtonVariant.dangerGhost,
          size: CodButtonSize.small,
          onPressed: () => taps++,
        ),
      ),
    );
    expect(find.text('Supprimer'), findsNothing);
    expect(tester.getSize(find.byType(CodButton)), const Size(40, 44));
    await tester.tap(find.bySemanticsLabel('Supprimer'));
    expect(taps, 1);
    semantics.dispose();
  });

  testWidgets('CodChip can be red, for what must never be said', (tester) async {
    await pumpCod(
      tester,
      Wrap(children: [
        CodChip(label: 'or massif', onTap: null, danger: true, onRemove: () {}, removeLabel: 'Retirer or massif'),
        const CodChip(label: 'casa', onTap: null),
      ]),
    );
    BoxDecoration decoration(String label) => tester
        .widget<Container>(find.descendant(of: find.widgetWithText(CodChip, label), matching: find.byType(Container)).first)
        .decoration! as BoxDecoration;
    final danger = tester.element(find.byType(CodChip).first).cod.danger;
    expect((decoration('or massif').border! as Border).top.color, danger);
    expect((decoration('casa').border! as Border).top.color, isNot(danger));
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

  testWidgets('the send plane is mirrored only where the prototype mirrors it', (tester) async {
    await pumpCod(
      tester,
      const Row(children: [CodIcon(CodIcons.send), CodIcon(CodIcons.send, mirror: true)]),
      direction: TextDirection.rtl,
    );
    expect(find.descendant(of: find.byType(CodIcon).first, matching: find.byType(Transform)), findsNothing);
    expect(find.descendant(of: find.byType(CodIcon).last, matching: find.byType(Transform)), findsOneWidget);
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
