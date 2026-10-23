# Brief pour l'agent — Migrer le prototype en application Flutter

> Version 1.0 — 21 octobre 2026
> **Destinataire : un agent de développement (Claude Code).** Lis ce fichier en entier avant d'écrire la moindre ligne de code.
> Branche de travail : `feat/m5-prototype-app` (créée depuis `develop`). Jalon : **M5** du [plan de développement](../00-project/development-plan.md).
> Dossier de travail : `apps/app/` (Flutter : web, Android, iOS).

---

## 1. Ta mission

Reproduire **fidèlement** le prototype interactif « COD Agent » en vraie application Flutter.

| | |
|---|---|
| **À faire** | Les mêmes 24 écrans, les mêmes parcours, les mêmes composants, le même rendu (mobile et bureau, thème clair et sombre, français et début d'arabe), la même démo guidée de 3 minutes, avec les **mêmes données simulées** |
| **« Fidèlement »** | Si le prototype et ton goût divergent, **le prototype gagne**. Ne redessine rien, n'ajoute aucune fonctionnalité, ne « corrige » aucun choix visuel |
| **À ne PAS faire** | Aucun backend, aucune base de données, aucune IA réelle, aucun appel réseau, aucune clé, aucune notification push réelle. Tout vient d'une couche de données simulée (§6) |
| **But ultérieur** | Plus tard, la couche simulée sera remplacée par Supabase et l'API du backend **sans toucher aux écrans** : c'est la contrainte d'architecture n° 1 |

Le prototype est le **contrat visuel et fonctionnel**. Le design system est la **source de vérité des composants et des tokens**.

---

## 2. Ce que tu dois lire, dans l'ordre

Ne commence à coder qu'après avoir lu les points 1 à 6.

### 2.1 Comprendre le produit (lire en entier)

| # | Fichier | Pourquoi |
|---|---|---|
| 1 | [`docs/01-product/project-specification.md`](../01-product/project-specification.md) | Le produit, les 28 décisions validées (§4), les exigences, les règles métier (villes, statuts, escalade, horaires calmes) |
| 2 | [`docs/00-project/development-plan.md`](../00-project/development-plan.md) | Le jalon M5, les principes, la méthode Git, les contrôles de qualité |
| 3 | [`docs/02-architecture/architecture.md`](../02-architecture/architecture.md) | Ce que le client Flutter a le droit de faire (lire, écouter, appeler l'API) et ne pas faire |
| 4 | [`docs/02-architecture/technical-requirements.md`](../02-architecture/technical-requirements.md) | Versions, règles de développement (code en anglais, secrets, tests) |

### 2.2 Le prototype (la référence à reproduire)

| # | Fichier | Contenu |
|---|---|---|
| 5 | [`prototype/README.md`](../../prototype/README.md) | Écrans, données simulées, réglages, mode démo, limites connues |
| 6 | [`prototype/canvas/Map.dc.html`](../../prototype/canvas/Map.dc.html) | **La carte de navigation** et les **11 relations** entre écrans : c'est ta liste de parcours à implémenter et à tester |
| 7 | [`prototype/canvas/Main.dc.html`](../../prototype/canvas/Main.dc.html) | **Le prototype complet** (≈ 2 300 lignes) : le balisage de tous les écrans en première partie ; la logique, l'état et **toutes les données** dans le bloc `<script type="text/x-dc">` à partir d'environ la ligne 1300 |
| 8 | [`prototype/canvas/Desktop.dc.html`](../../prototype/canvas/Desktop.dc.html) | La version bureau : elle réutilise `Main` avec la mise en page `desktop` (les différences bureau/mobile sont dans `Main`, via `isDesk`) |
| 9 | [`prototype/canvas/Components.dc.html`](../../prototype/canvas/Components.dc.html) | Les **13 nouveaux composants** créés pour le prototype (rôle, variantes, états, tokens) |
| 10 | [`prototype/screenshots/`](../../prototype/screenshots/) | 10 captures de référence (mobile et bureau, thème sombre, arabe, démo, validation, Kanban) : ta **référence de comparaison visuelle** |

**Comment lire `Main.dc.html`** (les fichiers `.dc.html` ne s'ouvrent pas seuls dans un navigateur : ils ont besoin du moteur de Claude Design) :

| Où chercher | Quoi |
|---|---|
| `const SCREENS = [...]` (≈ ligne 1591) | La liste des 24 écrans : `intro, login, lock, home, convs, conv, esc, human, orders, order, validate, catalog, product, packs, cities, couriers, settings, rules, learned, sandbox, costs, stats, notifs, more` |
| `initState()` (≈ ligne 1592) | L'état initial de toute l'application |
| `PRODUCTS0`, `CITIES0`, `COURIERS0`, `LEARNED0`, `HUMAN0`, `QUALITY0`, `BANNED0`, `CUST`, `ADS`, `COSTS`, `buildConvs()`, `mkOrder()` (≈ lignes 1357–1590) | **Toutes les données simulées** : à porter telles quelles en Dart |
| `rnd(i)` (≈ ligne 1308) | Générateur pseudo-aléatoire déterministe (`sin(i × 12.9898) × 43758.5453`) : **à porter à l'identique** pour obtenir les mêmes données (coûts, statistiques, commandes générées) |
| `ST_ORDER`, `PATH`, `RAILN`, `NEXT` (≈ lignes 1351–1354) | Les 12 statuts de commande, le parcours normal, le rail de progression, le statut suivant |
| `startDemo()`, `demoRun()`, `demoSteps` (≈ lignes 1778+) | **Le scénario de la démo guidée**, étape par étape, avec les durées |
| Les méthodes `go()`, `tab()`, `back()` (≈ ligne 1595+) | La navigation : pile, onglets, retour |
| `isQuiet()` | La logique des horaires calmes |

### 2.3 Le design system (la source des composants et des tokens)

| # | Fichier ou dossier | Contenu |
|---|---|---|
| 11 | [`design-system/README.md`](../../design-system/README.md) | Règles d'usage, ton des textes, fondations visuelles |
| 12 | [`design-system/guide/`](../../design-system/guide/) | 14 sections. **À lire en priorité** : `08-composants.md`, `09-ecrans-navigation.md`, `11-accessibilite-rtl.md`, `12-principes.md`, `13-tokens.md` |
| 13 | [`design-system/tokens.json`](../../design-system/tokens.json) | Source des tokens |
| 14 | [`design-system/assets/Export/cod_theme.dart`](../../design-system/assets/Export/cod_theme.dart) | **Thème Flutter prêt à l'emploi** : `CodTheme.light()`, `CodTheme.dark()`, `CodColors` (ThemeExtension), `CodSpace`, `CodMotion`, `CodText`. Fichier **généré : ne pas éditer à la main** |
| 15 | [`design-system/components/<Nom>/README.md`](../../design-system/components/) et `preview.html` | Pour **chaque composant** (46) : le guide (variantes, états, tokens) et l'aperçu. `components/bundle.css` donne le détail du rendu (classes `cod-*`) |
| 16 | [`design-system/assets/Icones/`](../../design-system/assets/Icones/) | 73 icônes SVG (24 px, trait 1,75, `currentColor`) |
| 17 | [`design-system/assets/Logos/`](../../design-system/assets/Logos/) et [`Illustrations/`](../../design-system/assets/Illustrations/) | Logo (10 variantes) et 6 illustrations d'états vides |
| 18 | [`design-system/fonts/`](../../design-system/fonts/) | Polices (OFL) : Instrument Sans, Newsreader, IBM Plex Sans Arabic, Noto Naskh Arabic, IBM Plex Mono |

**Règle d'or :** les composants Flutter se nomment comme dans le design system, préfixés `Cod` (`CodButton`, `CodStatusPill`, `CodMessageBubble`…). Lis le `README.md` et le `preview.html` du composant **avant** de l'écrire.

### 2.4 Outils à ta disposition

| Outil | Usage |
|---|---|
| Plugin `dart-flutter` | Serveur MCP Dart (analyse, tests, rechargement à chaud, inspecteur de widgets, erreurs d'exécution) et skills Flutter : `flutter-apply-architecture-best-practices`, `flutter-setup-declarative-routing`, `flutter-setup-localization`, `flutter-build-responsive-layout`, `flutter-add-widget-test`, `flutter-fix-layout-issues`, `dart-run-static-analysis`, `dart-add-unit-test`. **Utilise-les.** |
| Navigateur intégré | `flutter run -d chrome`, puis comparaison avec `prototype/screenshots/` |

---

## 3. Décisions techniques (déjà prises : ne les rediscute pas)

| Sujet | Décision |
|---|---|
| Plateformes | Web, Android, iOS, **un seul code** |
| Architecture | Couches **UI → logique → données**, selon le skill `flutter-apply-architecture-best-practices` |
| État | `flutter_riverpod` |
| Navigation | `go_router` (mêmes routes sur web et mobile, retour navigateur sur le web) |
| Thème | `CodTheme.light()` et `CodTheme.dark()` copiés dans `apps/app/lib/` ; couleurs via `Theme.of(context).extension<CodColors>()!` |
| Données | Interface `Repository` + implémentation `Mock…` (§6) |
| Traduction | `flutter_localizations` + `intl`, fichiers ARB, **français d'abord**, structure prête pour l'arabe |
| Langue du code | **Anglais** (noms, commentaires, commits). Les textes visibles sont en français, dans les fichiers ARB |
| Sans réseau | Aucun appel HTTP, aucune clé, aucun SDK externe (pas de Supabase, pas de Firebase pour l'instant) |

**Paquets à ajouter** (versions récentes compatibles avec Dart 3.12) : `flutter_riverpod`, `go_router`, `flutter_localizations` (SDK), `intl`, `flutter_svg`. Ajoute les autres seulement si c'est nécessaire, et dis pourquoi dans le commit.

### 3.1 Les 3 pièges connus

| Piège | Que faire |
|---|---|
| **Polices `.woff2` non supportées par Flutter** | Flutter n'accepte que `.ttf` et `.otf`. Les polices du design system sont des familles OFL : récupère leurs fichiers `.ttf` (ou convertis les `.woff2` avec `fonttools`), range-les dans `apps/app/assets/fonts/`, déclare-les dans `pubspec.yaml` avec **les mêmes noms de famille que `CodText`** (`Newsreader`, `Instrument Sans`, `IBM Plex Sans Arabic`, `Noto Naskh Arabic`, `IBM Plex Mono`). Préfère des fichiers embarqués (hors ligne, déterministes). Documente le choix et ajoute les licences OFL |
| **Icônes SVG en `currentColor`** | Les fichiers SVG sont dessinés en encre fixe (`#1a2f56`). Charge-les avec `flutter_svg` et applique un `ColorFilter.mode(couleur, BlendMode.srcIn)` pour qu'elles prennent la couleur du texte et du thème. Les icônes directionnelles (flèches, chevrons) se **retournent en RTL** (classe `cod-ic--dir` dans le design system) |
| **Ordre des chiffres en arabe (RTL)** | Dans le prototype, le compteur de la démo, les pourcentages, les prix et les montants ont été corrigés pour garder l'ordre « 4 / 5 », « 86 % », « 129 DH ». En Flutter, isole les valeurs numériques en LTR (par exemple avec `Directionality(textDirection: TextDirection.ltr)` ou des marques d'isolation Unicode) |

---

## 4. Structure de code attendue

```
apps/app/
  assets/
    fonts/            polices .ttf + licences OFL
    icons/            73 SVG du design system (copie)
    logos/            logos du design system
    illustrations/    6 illustrations
  lib/
    main.dart
    app/              MaterialApp.router, routes, shell de navigation, thème
    theme/            cod_theme.dart (copié, non édité)
    l10n/             fichiers ARB (fr, ar partiel)
    core/             utilitaires : formats (DH, heures, dates), générateur déterministe, bidi
    data/
      models/         Order, Product, Variant, City, Customer, Conversation, Message, Escalation, …
      repositories/   interfaces
      mock/           MockRepository + toutes les données du prototype (port fidèle)
    features/
      home/  conversations/  escalations/  orders/  validation/  catalog/  cities/
      settings/  quality/  learned/  sandbox/  costs/  stats/  notifications/  more/
      onboarding/  demo/
    ui/
      components/     CodButton, CodStatusPill, CodMessageBubble, … (un fichier par composant)
      new_components/ les 13 nouveaux composants du prototype
  test/               tests unitaires, tests de widgets, tests de parcours
  MIGRATION_NOTES.md  tes écarts et tes questions (voir §9)
```

Fichiers courts, une responsabilité par fichier. Aucun écran ne contient de donnée en dur : tout passe par le dépôt de données.

---

## 5. Les écrans à migrer (24)

La source de chaque écran est dans `Main.dc.html` (balisage et logique). Les captures du prototype sont dans `prototype/screenshots/`.

| # | Identifiant | Écran | Composants principaux (design system) | Différences bureau / mobile à respecter |
|---|---|---|---|---|
| 1 | `intro` | Premier lancement (3 écrans) | Illustration, Button, pastilles de pagination | Mobile surtout ; la démo peut démarrer ici |
| 2 | `login` | Connexion | TextField, Button | Identifiants simulés pré-remplis |
| 3 | `lock` | Écran verrouillé (notification push simulée) | PushNotification | Maquette d'écran verrouillé, mène à Questions ou Validation |
| 4 | `home` | Accueil | AiPulse, ActionQueue, KpiTile, CostGauge, EscalationCard (aperçu), liste « Ce que l'IA vient de faire » | Bureau : colonne « Aujourd'hui » (KPI, coût, raccourcis) à droite |
| 5 | `convs` | Conversations | ListItem, ModePill, Chip (filtres), SearchField | Bureau : liste + conversation côte à côte |
| 6 | `conv` | Conversation | MessageBubble, VoicePlayer, AdCard, OrderSummary, CostTicket, WhyTrail, TypingIndicator | Bureau : liste, fil et détail |
| 7 | `esc` | Questions de l'IA | EscalationStack, EscalationCard, ReplyPreview, InlineCityAdd, BlockedDraft | Une question à la fois, pile visible |
| 8 | `human` | À traiter par un humain | EscalationCard, ListItem | Réclamations, échanges, retours |
| 9 | `orders` | Commandes | StatusPill, OrderCard, KanbanColumn, OrderRail, Chip | **Mobile : onglets de statut. Bureau : Kanban en 7 colonnes** (« Livrée · Payée » regroupées, colonne « Exceptions » avec choix du statut au dépôt), **barre latérale réduite aux icônes** sur cet écran, glisser-déposer |
| 10 | `order` | Détail d'une commande | OrderSummary, HistoryTimeline, StatusPill, sélecteur de livreur | — |
| 11 | `validate` | Validation des commandes | OrderSummary, ValidateButton, UndoToast | **Bureau : deux volets** (commande à gauche, conversation à droite avec lien « Ouvrir ») ; annulation possible 5 s |
| 12 | `catalog` | Catalogue | ProductCard, Chip, alertes de rupture et de photo manquante | Grille adaptative |
| 13 | `product` | Fiche d'un bijou | VariantEditor, MetalPicker, PhotoPicker, TextField, noms alternatifs | Création et modification |
| 14 | `packs` | Packs et offres | OfferCard, BottomSheet (« Créer une offre ») | — |
| 15 | `cities` | Villes et livraison | CityRow, DataTable, InlineCityAdd, BottomSheet (« Ajouter une ville ») | Agadir 19 DH ; Tiznit demandée |
| 16 | `couriers` | Livreurs et export | ListItem, Button | Export CSV simulé |
| 17 | `settings` | Réglages de l'IA | AiPauseSwitch, Choices, TextField, sélecteur d'heure, QuietHoursBanner | — |
| 18 | `rules` | Qualité et règles | QualityEditor, BannedPhrases | — |
| 19 | `learned` | Ce que l'IA a appris | KnowledgeCard, SearchField | Modifier et supprimer |
| 20 | `sandbox` | Bac à sable | MessageBubble, AiActionLog, Chip (messages suggérés) | **Bureau : fil et journal côte à côte**. Le message « Wach hada or massif ? » doit être bloqué par le contrôle, créer une escalade et une notification |
| 21 | `costs` | Coûts | CostGauge, FreePaidBar, Charts, KpiTile | — |
| 22 | `stats` | Statistiques | KpiTile, Charts, onglets 7 / 30 jours | — |
| 23 | `notifs` | Notifications (centre) | PushNotification, ListItem | Chaque alerte ouvre son écran |
| 24 | `more` | Menu « Plus » | ListItem, Navigation | Mobile : accès à tous les écrans. Bureau : sections dépliées dans la barre latérale |

**Navigation :** barre du bas à 5 entrées sur mobile (Accueil, Conversations, Commandes, Catalogue, Plus), barre latérale sur bureau, avec badges (escalades, commandes à valider). L'interrupteur « Pause de l'IA » est accessible depuis toutes les barres. Voir `design-system/guide/09-ecrans-navigation.md`.

**Points de rupture :** le prototype a deux mises en page, mobile (390 × 844) et bureau (1280 × 800). Choisis un seuil de largeur unique (par exemple 900 px) et applique-le partout ; documente-le.

### Les 13 nouveaux composants (à implémenter comme composants réutilisables)

`AiPulse` · `ActionQueue` · `WhyTrail` · `CostTicket` · `EscalationStack` · `ReplyPreview` · `BlockedDraft` · `InlineCityAdd` · `UndoToast` · `OrderRail` · `InAppPush` · `GlobalBanner` · `DemoBar`

Leur description (rôle, variantes, états, tokens) est dans `prototype/canvas/Components.dc.html`.

### États transverses

| Fonction | À reproduire |
|---|---|
| Thème clair et sombre | Bascule dans « Plus » (mobile) ou la barre latérale (bureau) |
| Français / arabe de droite à gauche | Bascule ; menus, titres et boutons principaux traduits (le reste reste en français, comme dans le prototype) |
| Soir / nuit | « Simuler la nuit » : bandeau d'horaires calmes, notifications mises en attente jusqu'à 08:00 |
| Pause globale de l'IA | Bandeau rouge partout, avec « Réactiver » |
| États de liste | Normal, chargement (squelette), vide (illustration), erreur ; réglables comme le panneau « Tweaks » du prototype |
| Hors ligne | Bandeau d'avertissement |

---

## 6. La couche de données simulée

| Règle | Détail |
|---|---|
| Interface d'abord | Définis des interfaces de dépôt (`ConversationRepository`, `OrderRepository`, `CatalogRepository`, `CityRepository`, `EscalationRepository`, `KnowledgeRepository`, `SettingsRepository`, `CostRepository`…), puis `Mock…` |
| Flux | Les dépôts exposent des `Stream` (ou des `AsyncNotifier`) pour que l'interface réagisse aux changements, comme avec le temps réel de Supabase plus tard |
| Données à l'identique | 8 bijoux et leurs variantes (une rupture, une photo manquante), 6 villes (+ Tiznit demandée), 25 clientes, 25 conversations (darija latine et arabe, français, 3 vocaux), 4 questions de l'IA, 30 commandes sur 12 statuts, 2 livreurs, 7 réponses apprises, 30 jours de coûts et de statistiques. **Porte les tableaux et la fonction `rnd`** de `Main.dc.html`, ne les réinvente pas |
| Horloge | Le temps de référence est fixe : **mercredi 21 octobre, 21:42** (variable `NOW`). Les « il y a 2 h » en dépendent |
| Actions simulées | Répondre à une escalade, valider une commande, changer un statut, ajouter une ville, retenir une réponse : chacune modifie l'état en mémoire et met à jour compteurs, listes et conversation |
| Plus tard | Les mêmes interfaces seront implémentées avec Supabase et l'API. **Les écrans ne doivent jamais connaître le dépôt concret** (injection par Riverpod) |

---

## 7. Les 11 parcours à faire fonctionner (critères de réussite)

Chaque parcours devient un **test de parcours** (widget ou intégration). Source : `Map.dc.html` et le README du prototype.

| # | Parcours | Étapes |
|---|---|---|
| 1 | Question de l'IA | Notification → Questions de l'IA → réponse → la réponse apparaît dans la conversation → « Retenir pour toutes » l'ajoute à « Ce que l'IA a appris » |
| 2 | Nouvelle commande | La cliente confirme → « À valider » + compteur → notification → validation → « Confirmée » → message de confirmation dans la conversation |
| 3 | Ville inconnue | Question « Ville inconnue » → tarif et délai saisis dans la carte → la ville apparaît dans « Villes et livraison » |
| 4 | Réponse bloquée | Bac à sable → journal « Bloqué » → question de l'IA → règle modifiable dans « Qualité et règles » |
| 5 | Photo manquante | Alerte au catalogue → fiche du bijou → ajout de la photo |
| 6 | Prendre la main | Conversation → vous répondez → rendre la main à l'IA |
| 7 | Pause globale | Accueil, barre latérale ou réglages → bandeau rouge partout → réactiver |
| 8 | Horaires calmes | Simuler la nuit → bandeau → notifications gardées jusqu'à 08:00 |
| 9 | Échange ou réclamation | Conversation → « À traiter par un humain » → marquer comme traité |
| 10 | Coûts | Coût par conversation → coût par commande → écran Coûts avec la part gratuite |
| 11 | Accueil | Chaque tuile mène à l'écran où l'on agit |

### La démo guidée (5 chapitres, environ 3 minutes)

Reproduis `startDemo()` et `demoSteps` : la cliente arrive par une pub Instagram → vocal en darija transcrit → l'IA répond seule avec la photo → question inconnue (notification, réponse en un geste, « Retenir pour toutes ») → la cliente confirme → commande « À valider » → validation avec annulation 5 s → suivi (« En préparation », « Expédiée ») → coûts. Barre de démo (`DemoBar`) avec légende, chapitre, progression, pause, étape suivante, quitter. **Les messages arrivent en direct** (l'IA « écrit », compteurs qui changent).

---

## 8. Plan de travail (une étape = un ou plusieurs commits sur la branche)

| Étape | Contenu | Contrôle |
|---|---|---|
| **0. Mise en place** | Paquets, structure, `MaterialApp.router`, thème copié, assets copiés, polices converties, ARB français | `flutter analyze` à zéro ; l'application démarre sur une page vide avec le bon thème |
| **1. Fondations** | Composants de base (Button, TextField, Chip, Badge, Card, ListItem, Avatar, Tabs, BottomSheet, Toast, états vide/chargement/erreur), icônes SVG, logo, illustrations | Une page « galerie » interne qui affiche chaque composant dans tous ses états, en clair et en sombre |
| **2. Données** | Modèles, interfaces, `MockRepository`, port de `rnd`, port de toutes les données, horloge fixe | Tests unitaires : mêmes comptes que le prototype (25 conversations, 30 commandes, 12 statuts…) |
| **3. Navigation** | Barre du bas, barre latérale, `go_router`, badges, seuil mobile/bureau, bandeaux globaux | Navigation entre des écrans vides |
| **4. Écrans de valeur** | Accueil → Conversations et Conversation → Questions de l'IA → Validation → Commandes (statuts puis Kanban) | Parcours 1, 2, 6, 11 passent |
| **5. Catalogue et règles** | Catalogue, Fiche bijou, Packs et offres, Villes, Réglages, Qualité et règles, Ce que l'IA a appris | Parcours 3, 5 passent |
| **6. Bac à sable, coûts, stats, notifications, livreurs, Plus, détail commande** | Le reste des écrans | Parcours 4, 9, 10 passent |
| **7. Transverses** | Thème sombre, arabe RTL, nuit, pause globale, états de liste, hors ligne | Parcours 7, 8 passent |
| **8. Démo guidée** | `DemoBar`, scénario, messages en direct | La démo se déroule de bout en bout |
| **9. Parité** | Comparer chaque écran aux captures du prototype ; corriger les écarts | Liste de contrôle du §10 entièrement cochée |

Travaille par **petites étapes**. Commite à la fin de chaque étape avec un message court en anglais. Ne commence jamais une étape tant que `flutter analyze` n'est pas à zéro et que les tests ne passent pas.

---

## 9. Règles à respecter

| Domaine | Règle |
|---|---|
| **Fichiers en lecture seule** | Ne modifie **jamais** `design-system/` ni `prototype/`. Ce sont des sources. Si tu penses qu'elles contiennent une erreur, écris-le dans `apps/app/MIGRATION_NOTES.md` |
| **Tokens uniquement** | Aucune couleur, aucun espacement, aucun rayon, aucune durée en dur dans les écrans : toujours `CodColors`, `CodSpace`, `CodMotion`, `CodText` |
| **Textes** | Aucun texte visible en dur dans le code : tout dans les fichiers ARB. Respecte le ton du design system : vouvoiement, phrases courtes, verbes d'action sur les boutons, espace insécable avant `? ! :` et dans « 189 DH », heures en 24 h, pas d'emoji, pas de lorem ipsum |
| **Accessibilité** | Contraste AA, cibles d'au moins 44 px, focus visible (anneau or), statuts jamais signalés par la couleur seule (couleur + icône + mot), respect de « réduire les animations » |
| **Secrets** | Aucune clé, aucun jeton, aucun `.env` dans l'application. Ne lis jamais `apps/api/.env` |
| **Réseau** | Aucun appel réseau. Pas de Supabase, pas de Firebase, pas d'IA à ce stade |
| **Photos** | Les bijoux utilisent des visuels de remplacement (icônes) comme dans le prototype ; les vraies photos viendront du vendeur. Prévois un seul endroit pour les remplacer |
| **Qualité** | `flutter analyze` à zéro avertissement ; `flutter test` au vert ; pas de code mort ; pas de commentaire qui répète le code |
| **Git** | Branche `feat/m5-prototype-app` uniquement ; pas de commit sur `main` ni `develop` ; scan des secrets avant chaque commit ; ne pousse que sur cette branche |
| **Documentation** | Mets à jour [`docs/00-project/tasks.md`](../00-project/tasks.md) et [`CHANGELOG.md`](../../CHANGELOG.md) à chaque étape terminée |
| **Doute** | Si le prototype est ambigu : applique le comportement **visible dans le prototype**, note l'ambiguïté dans `apps/app/MIGRATION_NOTES.md`, continue. Ne bloque pas |

### Ce que contient `MIGRATION_NOTES.md`

Tes écarts par rapport au prototype (avec la raison), tes choix techniques non triviaux (polices, seuil mobile/bureau, bibliothèque de glisser-déposer pour le Kanban), les erreurs trouvées dans le design system ou le prototype, et tes questions pour le vendeur.

---

## 10. Définition de « terminé » (parité avec le prototype)

- [ ] Les **24 écrans** existent, reliés comme dans `Map.dc.html`
- [ ] Les **46 composants** du design system et les **13 nouveaux** sont des widgets réutilisables
- [ ] Les **11 parcours** passent en tests
- [ ] La **démo guidée** se déroule de bout en bout en environ 3 minutes
- [ ] **Mobile (390 × 844)** et **bureau (1280 × 800)** : mises en page conformes, dont validation à deux volets, Kanban à 7 colonnes, conversations en volets
- [ ] **Thème clair et sombre**, tous les couples texte/fond lisibles
- [ ] **Arabe de droite à gauche** : mise en page miroir, chiffres dans le bon ordre, icônes directionnelles retournées
- [ ] **Soir / nuit** et **pause globale** fonctionnent partout
- [ ] Chaque liste a ses états **vide, chargement et erreur**
- [ ] Données **identiques** au prototype (mêmes comptes, mêmes valeurs, même horloge)
- [ ] Rendu comparé aux 10 captures de `prototype/screenshots/` sans écart visible important
- [ ] `flutter analyze` à zéro, `flutter test` au vert, `flutter build web` réussit
- [ ] Aucun secret, aucun appel réseau, `design-system/` et `prototype/` intacts
- [ ] `MIGRATION_NOTES.md`, `tasks.md` et `CHANGELOG.md` à jour

---

## 11. Hors périmètre (ne pas le faire ici)

Backend et API · Supabase (base, authentification, temps réel) · IA réelle et banc d'essai · WhatsApp · notifications push réelles (Firebase) · vraies photos · publication sur les magasins d'applications · nouvelles fonctionnalités.

Tout cela vient dans les jalons suivants du [plan de développement](../00-project/development-plan.md) (M1 à M4, M6 à M8), **sans changer les écrans**.
