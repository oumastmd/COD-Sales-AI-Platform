# Ce qui a été réalisé — base de données locale et application Flutter

> Version 1.0 — 22 octobre 2026
> Écrit pour : la vendeuse et le propriétaire du projet (lecture rapide, sans jargon inutile).
> Détails techniques : [database.md](../05-database/database.md) · [tasks.md](tasks.md) · [prototype-to-flutter-migration.md](../04-flutter-app/prototype-to-flutter-migration.md) · [apps/app/MIGRATION_NOTES.md](../../apps/app/MIGRATION_NOTES.md)

---

## 1. En une page

| Sujet | Résultat |
|---|---|
| Application Flutter (M5) | Les 24 écrans du prototype sont portés, avec des données simulées en mémoire et **aucun appel réseau** : 204 fichiers de code, 285 tests, analyse à zéro |
| Démo guidée | Les 32 étapes du prototype (de la publicité à la commande expédiée) tournent dans l'application |
| Base de données locale (M1) | 27 tables, sécurité par boutique, données de démonstration chargées, 112 tests de base |
| Comparaison avec le prototype | Une suite Playwright compare le prototype et l'application web écran par écran ; les écarts trouvés ont été corrigés |
| Supabase hébergé | **Toujours vide** : rien n'y a été envoyé, le transfert attend ta validation |

Branche de travail : `feat/m5-prototype-app` (rien sur `main` ni `develop`).

---

## 2. L'application Flutter

### Écrans (étapes 0 à 7)
- **Fondations** : thème du design system, 17 composants de base, galerie interne (`/galerie`), 24 adresses, barre latérale, barre du bas, bandeaux (pause de l'IA, horaires calmes, hors ligne).
- **Accueil, Conversations** (liste, messages texte, vocal avec transcription, photo, récapitulatif, « Pourquoi cette réponse ? », prise de main).
- **Questions de l'IA, Validation** (une commande à la fois, annulation sur 5 secondes), **Commandes** (liste mobile, tableau à 7 colonnes sur bureau avec glisser-déposer), détail d'une commande.
- **Catalogue et fiche bijou, Packs et offres, Villes et livraison, Livreurs et export.**
- **Réglages de l'IA, Qualité et règles, Ce que l'IA a appris, À traiter par un humain, Bac à sable, Coûts, Statistiques, Notifications.**
- **Bienvenue, connexion (simulée), écran verrouillé.**
- **Transversal** : thème sombre, arabe en droite à gauche (chiffres dans le bon sens), nuit simulée (horaires calmes), états de liste (chargement, vide, erreur), notifications push simulées.

### Démo guidée (étape 8)
Barre de pilotage (chapitre, légende, pause, étape suivante, quitter), carte de fin (« Rejouer », « Explorer librement »). Elle passe par les mêmes actions que les écrans (validation avec annulation, changement de statut, réponse à une question), donc tout réagit comme en vrai. Relancer remet les données à zéro.

### Fidélité au prototype (étape 9 et vérification Playwright)
- Titres en Newsreader à la taille optique du prototype.
- **Suite de comparaison** [`tools/parity/`](../../tools/parity/README.md) : 24 écrans × mobile et bureau × clair, sombre, arabe, nuit simulée et états de liste ; 16 scénarios de feuilles et de gestes ; la démo pas à pas. Pour chaque cas : comparaison des captures pixel par pixel, du texte visible et des positions.
- Écarts trouvés puis corrigés : barres de couleur des colonnes de commandes, retours à la ligne, hauteurs (pied de validation, champs de texte, ligne d'état des messages), espacement de la conversation, titres arabes, chiffres isolés, détails de la démo (réseau « Instagram », adresse de la commande #1049, marges sous la barre de démo, carte de fin).
- **Écarts acceptés** (lissage du texte du navigateur, espaces insécables de la typographie française, contrôles natifs de Chrome, coupure des lignes mêlant arabe et latin) : listés dans le README de `tools/parity`.

### Ce qui n'est pas dans l'application
Pas de réseau, pas de clé, pas de compte réel : l'application lit sa mémoire. Le branchement sur la base viendra après le backend (M2).

---

## 3. La base de données locale (M1)

- **Supabase local** dans Docker (Colima, sans Docker Desktop), joignable depuis ce Mac seulement (127.0.0.1).
- **8 migrations, 27 tables** : boutiques et membres, catalogue (bijoux, variantes, packs, pubs, offres), villes et livreurs, clientes, commandes (lignes et historique), conversations et messages de tous types, questions et réponses apprises, journal de l'IA, coûts par jour, chiffres, activité.
- **Sécurité** : chaque table est liée à une boutique ; l'application ne lit que sa boutique et n'écrit que la configuration, colonne par colonne ; l'API a tous les droits ; un utilisateur non connecté n'a accès à rien. Le stock passe par une fonction qui change la quantité (jamais d'écrasement).
- **Données de démonstration** : exportées depuis l'application elle-même (8 bijoux et 36 variantes, 30 commandes, 24 conversations et 89 messages…), chargées par `supabase db reset`.
- **Tests** : 112 vérifications de base (structure, isolation entre boutiques, règles, données de démo).
- **Revue** : quatre relectures indépendantes ont fait corriger 8 défauts importants avant tout transfert (documenté au §7 de [database.md](../05-database/database.md)).

---

## 4. Comment relancer les vérifications

```bash
# Application : analyse et tests
cd apps/app && flutter analyze && flutter test

# Comparaison avec le prototype (build web nécessaire)
flutter build web --release --no-web-resources-cdn
cd ../../tools/parity && npm install
VARIANTS=light,dark,arabic,night,loading,empty,error npx playwright test

# Base de données locale
npx supabase start -x edge-runtime,logflare,vector,imgproxy,mailpit,supavisor
npx supabase db reset && npx supabase test db
```

---

## 5. Ce qu'il reste

| Sujet | Qui / quand |
|---|---|
| Régénérer les clés OpenAI et Supabase collées dans le chat, mettre une limite de 5 $ côté OpenAI | Toi, avant tout envoi |
| Envoi du schéma vers Supabase hébergé (liste de contrôle au §8 de [database.md](../05-database/database.md)) | Sur ta validation explicite |
| Backend (webhook WhatsApp, agent IA) | Jalon M2 |
| Brancher l'application sur la base (Supabase) à la place de la mémoire | Après M2 ([database-app-mapping.md](../05-database/database-app-mapping.md)) |
| Rendre accessibles aux lecteurs d'écran les textes que Flutter dessine sans les exposer (sous-titres des interrupteurs, lignes de liste, « Bienvenue ») | À planifier |
| Notifications push réelles, authentification réelle | M5 réseau puis M8 |
