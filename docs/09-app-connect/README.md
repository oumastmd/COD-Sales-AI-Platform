# 09 — Brancher l'application (fin de M5)

**Contenu**

| Fichier | Rôle |
|---|---|
| [m5-app-connect-plan.md](m5-app-connect-plan.md) | Le plan détaillé : connexion, lectures en temps réel, écritures de configuration, routes à ajouter au backend, bac à sable, médias, états réels, scénario de bout en bout |

**Ce qui a été fait (23 et 24/10) :** les étapes 0 à 7 sont faites et fusionnées dans `develop` et `main` : connexion réelle, lectures en temps réel, écritures directes, actions par l'API, bac à sable et photos, états réels (chargement, vide, erreur, hors ligne), et un scénario de bout en bout (`flutter test --dart-define=E2E=true test/e2e`, à lancer sur une base remise à zéro). Le mode `demo` reste intact. Reste, hors périmètre : enregistrement et lecture des vocaux, vidéos, heure du fuseau de la boutique.

**À savoir pour les tests :** les tests de l'API écrivent des coûts dans la base locale et le scénario de bout en bout modifie la boutique de démo. Lancer chaque suite après `npx supabase db reset`, sinon certains tests de lecture échouent.

**Pourquoi :** l'application (24 écrans) et le backend (WhatsApp, agent IA, Patron) marchent chacun de leur côté. Ce jalon les relie : la vendeuse se connecte, voit les vraies conversations arriver en direct, et ses actions (valider une commande, répondre à une question de l'IA, modifier un prix) agissent vraiment. Le mode démo, avec ses données simulées, reste disponible.
