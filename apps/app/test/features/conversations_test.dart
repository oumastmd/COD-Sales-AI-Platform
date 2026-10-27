import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/features/conversations/conversations_state.dart';
import 'package:cod_sales_app/ui/components/cod_list_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

/// Lets the toast of the previous action go: on desktop it sits over the send button for 3.8 s.
Future<void> waitForToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await settle(tester);
}

void main() {
  group('list', () {
    testWidgets('shows the latest conversation first, with who answers, the ad and the order', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/conversations');
      expect(find.text('24 au total'), findsOneWidget);
      expect(find.textContaining('Fatima-Zahra L.'), findsOneWidget);
      expect(find.text('#1048 · Nouvelle'), findsOneWidget);
      expect(find.text('Question en attente'), findsWidgets);
      expect(find.text(fr('IA : لحظة من فضلكم، غادي نتأكد ونرجع ليكم فأقرب وقت.')), findsWidgets);
    });

    testWidgets('filters with their counts, and searches name, city, ad and last message', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/conversations');
      for (final (name, count) in [
        ('Toutes', 24),
        ('Non lues', 3),
        ('Questions', 3),
        ('À traiter', 3),
        ('Avec commande', 19),
        ('Vous', 1),
        ('IA', 17),
      ]) {
        // The filters scroll sideways: bring each one into view before reading it.
        await tester.ensureVisible(find.text(name).first);
        await settle(tester);
        expect(find.bySemanticsLabel('$name\n$count'), findsOneWidget, reason: name);
      }
      await tester.ensureVisible(find.text('Toutes').first);
      await settle(tester);

      await tester.tap(find.text('Non lues'));
      await settle(tester);
      expect(find.textContaining('Nora A.'), findsOneWidget);
      expect(find.textContaining('Hajar M.'), findsOneWidget);
      expect(find.textContaining('Yasmine O.'), findsOneWidget);
      expect(find.textContaining('Fatima-Zahra L.'), findsNothing);

      await tester.tap(find.text('Toutes'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).first, 'tiznit');
      await settle(tester);
      expect(find.textContaining('Imane R.'), findsOneWidget);
      expect(find.textContaining('Fatima-Zahra L.'), findsNothing);

      await tester.enterText(find.byType(TextField).first, 'collier étoile');
      await settle(tester);
      expect(find.textContaining('Hajar M.'), findsOneWidget); // by the ad of its conversation
      expect(find.textContaining('Imane R.'), findsNothing);
      semantics.dispose();
    });

    testWidgets('loading, empty and error states of the list', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/conversations');
      final display = container.read(listDisplayProvider.notifier);

      display.set(ListDisplay.loading);
      await settle(tester);
      expect(find.textContaining('Fatima-Zahra L.'), findsNothing);

      display.set(ListDisplay.error);
      await settle(tester);
      expect(find.text('Impossible de charger les conversations.'), findsOneWidget);
      expect(find.textContaining('Hors ligne'), findsOneWidget); // the global banner
      await tester.tap(find.text('Réessayer'));
      await settle(tester);
      expect(find.textContaining('Fatima-Zahra L.'), findsOneWidget);

      display.set(ListDisplay.empty);
      await settle(tester);
      expect(find.text('Aucune conversation ici.'), findsOneWidget);
      expect(find.text('Changez de filtre ou de recherche.'), findsOneWidget);
    });
  });

  group('desktop: list and conversation side by side', () {
    testWidgets('opens Khadija’s conversation beside the list and switches without a back arrow', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/conversations');
      expect(find.text('Khadija Elalami'), findsOneWidget);
      expect(find.text('L’IA répond à cette cliente.'), findsOneWidget);

      await tester.tap(find.textContaining('Hajar M.'));
      await settle(tester);
      expect(routeLocation(tester), '/conversations/c4');
      expect(find.text('Hajar Mansouri'), findsOneWidget);
      expect(find.bySemanticsLabel('Retour'), findsNothing);
      semantics.dispose();
    });

    testWidgets('opening a conversation reads it', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      expect(find.bySemanticsLabel('Conversations, 3'), findsOneWidget);
      await goTo(tester, container, '/conversations/c3');
      expect(find.bySemanticsLabel('Conversations, 2'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('mobile', () {
    testWidgets('the list opens a conversation as its own screen, with a back arrow', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/conversations');
      expect(find.text('Khadija Elalami'), findsNothing);

      await tester.tap(find.textContaining('Khadija E.'));
      await settle(tester);
      expect(routeLocation(tester), '/conversations/c1');
      expect(find.text('Khadija Elalami'), findsOneWidget);
      expect(find.text('Prendre la main'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Retour'));
      await settle(tester);
      expect(routeLocation(tester), '/conversations');
      semantics.dispose();
    });
  });

  group('parcours 6: prendre la main', () {
    testWidgets('take over, write to the customer, hand back to the AI', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/conversations/c1');
      expect(find.text('Prendre la main'), findsOneWidget);

      await tester.tap(find.text('Prendre la main'));
      await settle(tester);
      expect(find.text('Vous avez la main. L’IA ne répond plus à cette cliente.'), findsOneWidget);
      expect(find.text('Vous avez pris la main · l’IA est en pause pour cette cliente'), findsOneWidget);
      expect(find.text('Vous répondez. L’IA est en pause pour cette cliente.'), findsOneWidget);
      await waitForToast(tester);

      await tester.enterText(find.byType(TextField).last, 'Merci Khadija !');
      await tester.tap(find.bySemanticsLabel('Envoyer'));
      await settle(tester);
      expect(find.widgetWithText(TextField, ''), findsWidgets); // the field was emptied
      expect(find.text('Merci Khadija !'), findsOneWidget);
      expect(find.text('Livré'), findsOneWidget);
      // The conversation moved to the top of the list.
      expect(
        tester.getTopLeft(find.textContaining('Khadija E.')).dy,
        lessThan(tester.getTopLeft(find.textContaining('Fatima-Zahra L.')).dy),
      );

      await tester.tap(find.text('Rendre la main à l’IA'));
      await settle(tester);
      expect(find.text('L’IA reprend la conversation.'), findsOneWidget);
      expect(find.text('Vous avez rendu la main à l’IA'), findsOneWidget);
      expect(find.text('L’IA répond à cette cliente.'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a conversation to handle is taken over from its footer', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/conversations/c5');
      expect(find.text('À traiter par un humain. L’IA ne promet rien.'), findsOneWidget);
      await tester.tap(find.text('Prendre la main'));
      await settle(tester);
      expect(find.text('Vous répondez. L’IA est en pause pour cette cliente.'), findsOneWidget);
    });
  });

  testWidgets('a conversation waiting for the seller leads to the question', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/conversations/c3');
    expect(find.text('L’IA attend votre réponse pour continuer.'), findsOneWidget);
    await tester.tap(find.text('Répondre'));
    await settle(tester);
    expect(routeLocation(tester), '/questions');
  });

  group('messages', () {
    testWidgets('voice note: the transcription unfolds, playback toggles', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/conversations/c9');
      expect(find.text('0:12'), findsOneWidget);

      await tapVisible(tester, find.text('Lire la transcription'));
      expect(find.text('Masquer la transcription'), findsOneWidget);
      expect(find.textContaining('bghit nchri 3 dyal l bagues'), findsOneWidget);
      // No translation under it: the seller reads darija.
      expect(find.textContaining('Je veux acheter'), findsNothing);

      expect(find.bySemanticsLabel('Écouter le vocal'), findsOneWidget);
      await tapVisible(tester, find.bySemanticsLabel('Écouter le vocal'));
      expect(find.bySemanticsLabel('Mettre en pause le vocal'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('« Pourquoi cette réponse ? » unfolds what the AI relied on', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/conversations/c1');
      expect(find.text('Pub reconnue · Parure Lune'), findsNothing);
      await tapVisible(tester, find.text(fr('Pourquoi cette réponse ?')).first);
      expect(find.text('Pub reconnue · Parure Lune'), findsOneWidget);
      expect(find.text(fr('Catalogue · 199 DH · doré, argenté')), findsOneWidget);
    });

    testWidgets('a customer\'s darija is shown as she wrote it, with no French translation under it', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/conversations/c1');
      expect(find.text('Salam, bch7al hadi ?'), findsOneWidget);
      expect(find.text('Bonjour, c’est combien ?'), findsNothing);
      expect(find.textContaining('وعليكم السلام، مرحبا بيكم'), findsOneWidget);
    });

    testWidgets('free messages, the order tag and the ad the customer came from', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/conversations/c1');
      await tester.ensureVisible(find.text('ARRIVÉE PAR UNE PUBLICITÉ'));
      await settle(tester);
      expect(find.text(fr('Gratuit jusqu’au 25/10 · 0,00 DH')), findsOneWidget);
      expect(find.text('Message gratuit'), findsWidgets);
      expect(find.text('Darija latine'), findsOneWidget);
      expect(find.text(fr('#1045 · À valider · 218 DH')), findsOneWidget);
      expect(find.text(fr('« Parure Lune » · Instagram Story')), findsOneWidget);
      expect(find.text(fr('Produit reconnu : Parure Lune · 18/10')), findsOneWidget);

      await tapVisible(tester, find.text(fr('#1045 · À valider · 218 DH')));
      expect(routeLocation(tester), '/commandes/1045');
    });

    testWidgets('validating the order sends the confirmation template into the conversation', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/conversations/c1');
      await container.read(orderRepositoryProvider).validate(1045);
      await settle(tester);
      expect(find.text('IA · confirmation automatique'), findsOneWidget);
      expect(find.text('Modèle WhatsApp'), findsOneWidget);
      expect(
        find.text('الطلب ديالكم #1045 تأكد. المجموع: 218 درهم. الموزع غادي يتصل بيكم قبل ما يدوز. شكرا !'),
        findsOneWidget,
      );
    });

    testWidgets('the AI « is writing »', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/conversations/c1');
      expect(find.text('L’IA écrit…'), findsNothing);
      container.read(typingConversationProvider.notifier).set('c1');
      await settle(tester);
      expect(find.text('L’IA écrit…'), findsOneWidget);
    });
  });
}
