import 'package:cod_sales_app/features/gallery/gallery_screen.dart';
import 'package:cod_sales_app/ui/components/cod_button.dart';
import 'package:cod_sales_app/ui/components/cod_segmented.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  testWidgets('desktop gallery shows light and dark side by side without layout errors', (tester) async {
    await pumpCod(tester, const GalleryScreen(), size: const Size(1280, 800));
    expect(find.text('Galerie des composants · Clair'), findsOneWidget);
    expect(find.text('Galerie des composants · Sombre'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -6000));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile gallery switches theme and opens the sheet', (tester) async {
    await pumpCod(tester, const GalleryScreen());
    expect(find.text('Galerie des composants · Clair'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(CodSegmented<Brightness>), matching: find.text('Sombre')));
    await settle(tester);
    expect(find.text('Galerie des composants · Sombre'), findsOneWidget);
    final open = find.widgetWithText(CodButton, 'Ajouter une ville');
    await tester.scrollUntilVisible(open, 400, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(open);
    await settle(tester);
    await tester.tap(open);
    await settle(tester);
    expect(find.descendant(of: find.byType(BottomSheet), matching: find.text('Ajouter la ville')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
