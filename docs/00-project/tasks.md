# Suivi des Tâches

> Mis à jour : 23 octobre 2026
> Plan détaillé : [development-plan.md](development-plan.md)

## 📍 Où on en est

**La conception est terminée** (cahier des charges, analyse des concurrents, étude technique, architecture, design system, prototype testé). **On entre dans le développement**, à partir du jalon M1 (base de données) : la **base locale existe** (8 migrations, 27 tables, sécurité par boutique, données de démo chargées, tests au vert), rien n'est encore poussé sur le projet Supabase hébergé ([database.md](../05-database/database.md)).

En parallèle, le jalon **M5** (prototype → application Flutter, données simulées, sans réseau) avance sur la branche `feat/m5-prototype-app` : **étapes 0 à 6 terminées (Accueil, Conversations, Questions de l'IA, Validation, Commandes, Catalogue, Fiche bijou, Packs et offres, Villes, Réglages, Qualité et règles, Ce que l'IA a appris, À traiter par un humain, détail d'une commande, Livreurs et export, Bac à sable, Coûts, Statistiques, Notifications), étape 7 terminée : chiffres dans le bon ordre en arabe (7a), écrans bienvenue, connexion et verrouillage et parcours 8 (7b), parcours 10 et contrôle visuel mobile du thème sombre, de l'arabe et de la nuit (7c) ; étapes 8 (démo guidée de 3 minutes) et 9 (parité visuelle) terminées** ([brief](../04-flutter-app/prototype-to-flutter-migration.md), [notes de migration](../../apps/app/MIGRATION_NOTES.md)).

## ✅ Terminé

### Cadrage et conception

| Date | Tâche | Résultat |
|---|---|---|
| 20/10/2026 | Cahier des charges | [project-specification.md](../01-product/project-specification.md) v2.0 (28 décisions validées) |
| 20/10/2026 | Analyse concurrentielle | [competitive-analysis.md](../01-product/competitive-analysis.md) (Replyk, eGrow, Yanmo, Babliy) |
| 20/10/2026 | Session de questions (grill-me) | Décisions D-01 à D-28 |
| 20/10/2026 | Estimation des coûts | Tarifs officiels Meta (Maroc) et OpenAI, ≈ 1 500 DH par mois en production |
| 20/10/2026 | Étude technique | [technical-study.md](../02-architecture/technical-study.md) (T-01 à T-10) |
| 20/10/2026 | Architecture technique | [architecture.md](../02-architecture/architecture.md) |
| 20/10/2026 | Exigences techniques | [technical-requirements.md](../02-architecture/technical-requirements.md) |
| 20/10/2026 | Fichiers pour le system design | [features-and-components.md](../03-design/features-and-components.md) et [design-system-prompt.md](../03-design/design-system-prompt.md) |
| 21/10/2026 | Design system « COD Agent » | [`design-system/`](../../design-system/) : logo, couleurs, typographie, 73 icônes, composants, exports CSS / JSON / Flutter (`cod_theme.dart`) |
| 21/10/2026 | Prompt du prototype et de la démo | [prototype-prompt.md](../03-design/prototype-prompt.md) |
| 21/10/2026 | Prototype interactif | [`prototype/`](../../prototype/) : mobile et bureau, 24 écrans reliés, données simulées, démo guidée de 3 minutes, thème sombre, arabe RTL, carte de navigation, 13 nouveaux composants |
| 21/10/2026 | Test du prototype en local | Parcours vérifiés : question de l'IA, commande et validation, réponse bloquée (« or massif »), coûts, statistiques, thème sombre, arabe RTL, nuit |
| 21/10/2026 | Corrections de la revue | Validation à deux volets sur bureau, réponse neutre à la réclamation, ordre des chiffres en arabe, Kanban sur 7 colonnes, barre de démo réduite (vérifiées) |
| 21/10/2026 | Branche `develop` | Créée depuis `main` et poussée ; workflow : `main` = versions stables, `develop` = développement ([development-plan.md §5.1](development-plan.md)) |
| 21/10/2026 | Plan de développement | [development-plan.md](development-plan.md) : jalons M1 à M8, méthode, contrôles, risques, définition du MVP |
| 23/10/2026 | Cœur de la plateforme | [platform-core.md](../02-architecture/platform-core.md) : agent superviseur « Le Patron », niveaux d'autonomie, NestJS à la place de Fastify ; décisions S-01 à S-05 (validation seule jusqu'à 150 DH, relances limitées, bilan à 20 h, 1 conseil par jour) |
| 23/10/2026 | Documentation réorganisée | Un dossier par étape dans `docs/`, chacun avec son `README.md` ([index](../README.md)) |

### Mise en place technique

| Date | Tâche | Résultat |
|---|---|---|
| 20/10/2026 | Dépôt git et GitHub | `main` poussé sur `git@github.com:oumastmd/COD-Sales-AI-Platform.git` ; branche `prototype` fusionnée dans `main` (21/10) |
| 20/10/2026 | Backend (`apps/api`) | Fastify + TypeScript + Zod, `GET /health` ; typecheck, test et build OK |
| 23/10/2026 | **M2 étape 0** : socle NestJS (`apps/api`) | NestJS 12 + adaptateur Fastify, config Zod (refuse de démarrer si une variable est fausse, écoute `127.0.0.1` par défaut), journaux pino sans clé ni contenu, `GET /health` ; typecheck, 5 tests et build OK |
| 23/10/2026 | **M2 étape 1** : accès base et nouvelles tables | 4 tables + `orders.version`, 133 tests de base au vert, backend lit les 30 commandes de démo (Kysely, types générés) |
| 23/10/2026 | **M2 étape 2** : fondations du Patron | Machine à états (29 passages sur 144), commandes de commande en une transaction avec historique et événement, verrou de version, outbox, journal des actions, stock ; 56 tests backend |
| 23/10/2026 | **M2 étape 3** : file d'attente pg-boss | Distribution des événements, tâche `conversation-turn` (une par conversation, 6 s après le dernier message), nouvelles tentatives, redémarrage sans perte, nettoyage des webhooks bruts ; 60 tests backend |
| 23/10/2026 | **M2 étape 4** : webhook WhatsApp (réception) | Vérification de l'inscription, signature du corps brut, webhook gardé tel quel, réponse < 100 ms, simulateur Meta (`npm run sim`) ; 69 tests backend |
| 23/10/2026 | **M2 étape 5** : enregistrement des messages entrants | Cliente, conversation, tous les types de messages une seule fois, pub d'origine et fenêtre gratuite, fenêtre de 24 h, événement ; 79 tests backend, 134 tests de base |
| 23/10/2026 | **M2 étape 6** : médias entrants | Vocaux, photos et vidéos téléchargés depuis (faux) Meta vers `chat-media`, limites de type et de taille, échec visible sur le message ; 89 tests backend |
| 23/10/2026 | **M2 étape 7** : envoi et routes de l'application | Jeton Supabase vérifié, appartenance et rôle contrôlés, message de la vendeuse envoyé avec son `wamid`, fenêtre de 24 h, prise de main, statut de commande ; 102 tests backend |
| 23/10/2026 | **M2 étape 8** : statuts et coût réel | Envoyé/livré/lu dans le bon ordre, échec avec la raison, coût par message, par conversation et par jour (sans double comptage), part de messages gratuits ; 117 tests backend |
| 20/10/2026 | Application (`apps/app`) | Flutter (web, Android, iOS), modèle vide ; `flutter analyze` OK |
| 20/10/2026 | Dossiers Supabase et banc d'essai | `supabase/config.toml`, `supabase/migrations/`, `evals/scenarios/`, `evals/runner/` |
| 20/10/2026 | Projet Supabase `cod-sales-ai-dev` | Créé (plan gratuit, Europe, RLS automatique, tables non exposées par défaut) |
| 20/10/2026 | Clés OpenAI et Supabase | Dans `apps/api/.env` (ignoré par git) ; API REST Supabase et OpenAI testées (200) |
| 20/10/2026 | Supabase CLI relié | Projet `uwhbeibmodkjfjuswgbu` (Postgres 17, eu-west-1, ACTIVE_HEALTHY) |
| 20/10/2026 | MCP Supabase | `.mcp.json` limité au projet de dev ; testé : base vide, extension `vector` disponible, 2 alertes sur `rls_auto_enable()` à corriger |
| 20/10/2026 | Plugin Flutter officiel | `dart-flutter@dart-flutter` (skills et serveur MCP Dart) |
| 21/10/2026 | Règle Flutter pour l'agent | `CLAUDE.md` : règle officielle de rechargement à chaud ([flutter/agent-plugins](https://github.com/flutter/agent-plugins/tree/main/rules)) |
| 21/10/2026 | Visionneuse du prototype | [`tools/prototype-viewer/`](../../tools/prototype-viewer/) : le prototype tourne dans Chrome sans le canvas Claude ; 15 tests Playwright au vert (17 écrans du bureau, 11 parcours, démo guidée) |
| 21/10/2026 | M5 · étape 0 (mise en place) | `apps/app` : Riverpod, go_router, flutter_svg, intl ; thème `cod_theme.dart` copié ; 73 icônes, 10 logos, 6 illustrations ; polices converties en `.ttf` + licences OFL ; français (ARB) et arabe partiel ; `flutter analyze` à zéro, test et `flutter build web` OK ; Flutter 3.47.7 |
| 21/10/2026 | M5 · étape 1 (fondations) | 17 composants de base (`lib/ui/components/`) : bouton, champ, puce, étiquette, badge, carte, liste, avatar, contrôle segmenté, interrupteur, feuille du bas, toast, bandeau, squelette, états vide et erreur, icônes, logo, illustrations ; galerie `/galerie` en clair et en sombre ; 14 tests au vert |
| 21/10/2026 | M5 · étape 2 (données) | Modèles, 11 interfaces de dépôt (flux), base simulée en mémoire, horloge fixe (21/10, 21:42), port de `rnd` et de toutes les données du prototype (8 bijoux, 25 clientes, 24 conversations, 30 commandes sur 12 statuts, 30 jours de coûts…) ; actions simulées (valider et annuler, changer un statut, répondre à une question, ajouter une ville, prendre la main…) ; parité vérifiée valeur par valeur avec un export du prototype ; 46 tests au vert |
| 21/10/2026 | M5 · étape 3 (navigation) | 24 adresses ; barre latérale (268 px, 76 px sur les commandes) avec badges calculés sur les données ; barre du bas à 5 entrées ; écran « Plus » ; bandeaux globaux (pause, horaires calmes, hors ligne) ; pause de l'IA avec confirmation ; thème sombre, arabe en droite à gauche et nuit simulée depuis les barres ; écrans vides à leur titre ; 54 tests au vert |
| 21/10/2026 | M5 · étape 4a (Accueil) | Écran d'accueil complet : salutation et date, carte « L’IA répond » avec pause, « À faire maintenant » (questions, commandes à valider, demandes à traiter, question la plus ancienne), activité récente, chiffres du jour avec courbes, coût du jour et jauge de budget, raccourcis ; chaque tuile ouvre son écran (parcours 11) ; 71 tests au vert |
| 21/10/2026 | M5 · étape 4b (Conversations) | Liste (recherche, 7 filtres avec compteurs, pastilles de mode, publicité, commande) et conversation (publicité d'origine, coût, langue, commande ; messages texte avec traduction, vocal avec transcription, photo, récapitulatif, lignes système, « Pourquoi cette réponse ? », indicateur de frappe ; pied selon qui répond) ; bureau en deux volets, mobile en deux écrans ; lecture à l'ouverture ; parcours 6 (prendre la main, écrire, rendre la main) ; états de liste (chargement, vide, erreur) ; 85 tests au vert |
| 22/10/2026 | M5 · étape 4c (Questions de l'IA) | Pile de questions (position, points, précédente / suivante), carte (raison, cliente, citation et traduction, résumé, réponse de l'IA bloquée avec la phrase barrée, ajout de ville avec tarif et délai, réclamation), suggestions, réponse, aperçu « Ce que la cliente recevra », « Retenir pour toutes » ou « Cas particulier » ; l'envoi écrit dans la conversation, ajoute à « Ce que l'IA a appris » et à « Villes et livraison » ; parcours 1 et 3 ; états vide, chargement, erreur ; 97 tests au vert |
| 22/10/2026 | M5 · étape 4d (Validation) | Une commande à la fois, la plus ancienne d'abord (celles remises à plus tard passent après), avec cartes empilées derrière ; vérifications (téléphone valide, ville connue et livraison, première commande, adresse), articles et total ; sur bureau la conversation à côté de la carte ; « Valider la commande » envoie la carte au loin, confirme à la cliente dans la conversation et propose « Annuler » pendant 5 s ; « Plus tard » ; « Annuler la commande » ; état « Tout est validé » ; parcours 2 ; 106 tests au vert |
| 22/10/2026 | M5 · étape 4e (Commandes) | Onglets « Bloquées » et 12 statuts avec compteurs ; mobile : cartes (rail de progression, vignettes, « Pub », « En attente depuis… », « Passer à … »), états chargement, vide, erreur ; bureau : tableau de 7 colonnes avec glisser-déposer (« Exceptions » demande le statut) ; bandeau « N commandes à valider » ; feuilles « Nouvelle commande » et « Changer le statut » ; anneau doré sur la carte modifiée ; barre latérale réduite à 76 px avec le logo du prototype ; parcours 2 de bout en bout ; 126 tests au vert |
| 22/10/2026 | M5 · étape 5a (Catalogue et Fiche bijou) | Catalogue : filtres avec compteurs, grille de 2 ou 4 colonnes, tuiles (finitions, stock, « Meilleure vente », « Photo manquante », « Prêt pour l'IA »), lien « Packs et offres », alertes de rupture et de photo, états chargement, vide, erreur, « Ajouter » ; Fiche bijou : image par finition, nom, type, prix, description, noms alternatifs (arabe de droite à gauche), points forts, variantes avec stock + / −, « Ajouter la photo », ajout de variante, enregistrement immédiat ; parcours 5 ; icônes et barre latérale alignées sur le prototype ; 139 tests au vert |
| 22/10/2026 | M5 · étape 5b et 5c (Packs et offres, Villes et livraison) | Packs : parures avec prix, somme des bijoux et économie, offres avec état (active, programmée, terminée) et interrupteur, feuilles « Créer une parure » et « Créer une offre » (dates jour/mois vérifiées) ; Villes : demande d'une cliente en tête, tableau avec orthographes, tarif modifiable sur place, délai, interrupteur « desservie », feuille « Ajouter une ville » ; parcours 3 de bout en bout ; segments alignés comme dans le prototype ; 156 tests au vert |
| 22/10/2026 | M5 · étape 5d (Réglages de l'IA) | Carte de pause (rouge quand l'IA est en pause, même confirmation que la barre latérale), nom de la boutique, ton (3 choix et leur aide), emojis, « Ouverture du colis autorisée », horaires calmes avec listes d'heures, alerte WhatsApp de secours (5 min à 1 h), 4 notifications push, « Aller plus loin » ; tout est enregistré aussitôt ; parcours 7 (pause globale) ; les lignes de liste ont la règle dans leurs 56 px comme au prototype ; 162 tests au vert |
| 22/10/2026 | M5 · étape 5e (Qualité et règles, Ce que l'IA a appris) | Qualité et règles : fiche « Qualité et garantie » (1 000 caractères, compteur) avec l'aperçu de la réponse de l'IA qui suit la saisie, phrases interdites (puces rouges à retirer, ajout avec Entrée, puce mise en avant quand on arrive d'une réponse bloquée), politique d'échange et lien vers « À traiter » ; Ce que l'IA a appris : recherche dans les questions et les réponses (conservée), correction sur place, suppression avec annulation pendant 5 s, réponse retenue en tête avec « Nouveau » et l'anneau doré ; parcours 1 de bout en bout et côté règles du parcours 4 ; le texte saisi dans tous les champs est aligné sur le prototype (il était 4 px trop haut) ; 193 tests au vert |
| 22/10/2026 | M5 · étape 6a (À traiter par un humain) | Filtres Toutes, Réclamations, Échanges, Retours avec compteurs, rappel que l'IA ne promet rien, une carte par demande (type, commande, ancienneté, cliente, résumé, ce que l'IA a répondu) ; « Prendre la main » (ouvre la conversation sans la rendre à l'IA si elle est déjà en main), « Voir la commande », « Marquer comme traité » (la demande quitte la file, l'IA reprend la conversation, compteurs de la barre latérale et de l'accueil à jour) ; états chargement, vide, erreur ; parcours 9 ; 202 tests au vert |
| 22/10/2026 | M5 · étape 6b (Détail d'une commande) | Six étapes de « À valider » à « Payée » (la courante en gras ; une commande hors parcours montre sa note), cliente (téléphone, adresse, « 2e commande · 1 livrée », pub d'origine, bouton « Conversation »), récapitulatif (bijoux, livraison, offre, total à encaisser, ouverture du colis), livreur à choisir, coût de la conversation (IA et WhatsApp), historique du plus récent au plus ancien ; barre du bas : « Changer le statut » et « Valider la commande » ou « Passer à … » ; 213 tests au vert |
| 22/10/2026 | M5 · étape 6c (Livreurs et export) | Livreurs : fiche (contact, téléphone, interrupteur « disponible », villes, colis en cours), feuille « Ajouter un livreur » (un nom suffit, le livreur démarre sur Agadir) ; Export : commandes confirmées prêtes à partir, choix CSV ou Excel, quatre premières lignes, bouton qui annonce le fichier (simulé) ; le bouton « Exporter » des commandes y mène ; 221 tests au vert |
| 22/10/2026 | M5 · étape 6d (Bac à sable) | La vendeuse écrit comme une cliente : l'IA « écrit » 1,1 s puis répond (tarif d'une ville du tableau, prix du catalogue, réponse déjà apprise, échange transmis à un humain, ville ou question inconnue, jamais de tarif inventé) ; journal des outils et des contrôles (le plus récent en haut) ; « Wach hada or massif ? » est bloqué, une question arrive dans « Questions de l'IA » et une notification apparaît (gardée jusqu'au matin pendant les horaires calmes) ; deux colonnes sur bureau, deux onglets sur mobile ; parcours 4 ; les 56 glyphes du prototype remplacent ceux du design système (outil `icon-diff`) ; 236 tests au vert |
| 22/10/2026 | M5 · étape 6e (Coûts, Statistiques, Notifications) | Coûts : mois contre budget (jauge et seuil d'alerte, projection), coût par commande et par conversation, 30 jours en barres (IA et WhatsApp) avec le détail du jour choisi, d'où vient le coût, part de conversations gratuites, conseils, trois conversations les plus coûteuses ; Statistiques : huit chiffres avec leur évolution et leur courbe sur 7 ou 30 jours, courbes conversations et commandes, qualité de l'IA de la semaine ; Notifications : questions en attente, commandes à valider et budget, chacune ouvre son écran ; « Phrases interdites » tire maintenant son compte de réponses bloquées des chiffres ; 252 tests au vert |
| 22/10/2026 | M5 · étape 7a (chiffres en arabe) | En arabe, les montants, pourcentages, heures, téléphones et numéros de commande gardent leur ordre de gauche à droite (« 882 DH » et non « DH 882 ») aux 42 endroits où le prototype les isole (`.kpi`, `.price`, `.num`, `.ltr`) ; dans une phrase, seul le chiffre est isolé ; les dates écrites dans une phrase française restent en français ; 261 tests au vert |
| 22/10/2026 | M5 · étape 7b (Bienvenue, Connexion, Écran verrouillé) | Bienvenue : trois diapositives (l'agent, vous gardez la main, vous validez en un geste) avec leur image, pastilles, « Passer » et « Continuer / Commencer » ; Connexion : champs pré-remplis comme dans le prototype, mot de passe masqué, aucune vérification, « Se connecter » ouvre l'accueil et affiche « Connectée. » ; Écran verrouillé : heure et jour (01:12 la nuit), les deux premières questions de l'IA et la première commande à valider, ligne « Horaires calmes : COD Agent vous préviendra à 08:00 » la nuit, chaque notification ouvre l'écran où l'on agit ; parcours 8 testé ; 276 tests au vert |
| 22/10/2026 | M5 · étape 7c (contrôle mobile, parcours 10) | Thème sombre, arabe et nuit comparés au prototype sur mobile : accueil, conversations, commandes, catalogue (identiques) ; corrections : les sous-titres de l'accueil, la question la plus ancienne et les noms de villes suivent la direction de leur texte comme `dir="auto"`, le bouton « Répondre » garde son avion dans le même sens en arabe (seuls trois boutons d'envoi le retournent), l'étiquette « En attente depuis … » d'une commande garde sa largeur ; parcours 10 testé (coût de la conversation, de la commande, part gratuite) ; 278 tests au vert |
| 22/10/2026 | M5 · étape 8 (démo guidée) | Barre de la démo (chapitre, légende, pause, étape suivante, quitter, 5 segments) et carte de fin (« Rejouer », « Explorer librement ») ; les 32 pas de la démo du prototype rejoués avec les mêmes durées : Rania arrive de la pub « Bague Soleil » (notification, conversation, vocal transcrit, réponse de l'IA et vraie photo), une question inconnue arrive dans « Questions de l'IA » et la réponse est retenue, récapitulatif, commande #1049 à valider puis validée, préparée, expédiée, accueil et coûts ; passe par les mêmes actions que les écrans (annulation sur 5 s, toasts, surbrillance) ; relancer remet les données à zéro ; boutons de la barre latérale, de l'accueil et de « Plus » ; 7 tests (285 au total) au vert |
| 22/10/2026 | M5 · étape 9 (parité) | Titres en Newsreader à la taille optique du prototype (largeur de « Bonsoir Salma » : 166 px contre 165 px, 170 px avant) ; écarts acceptés notés dans les notes de migration (phase du point qui pulse, lissage du texte clair sur fond sombre) |
| 22/10/2026 | M5 · vérification Playwright prototype ↔ application | [`tools/parity/`](../../tools/parity/) : 24 écrans × mobile et bureau × clair, sombre, arabe, nuit simulée et états de liste (chargement, vide, erreur) (plus de 250 comparaisons de captures, textes et positions) ; écarts trouvés et corrigés (barres des colonnes, retours à la ligne, hauteurs des champs et du pied de validation, espacements de la conversation, titres arabes, chiffres isolés) ; 46 tests au vert : écrans et variantes, 16 feuilles et gestes, démo guidée pas à pas (écarts de 0,9 % au plus pour la nuit et les états de liste) ; synthèse dans [implementation-summary.md](implementation-summary.md) ; écarts acceptés dans le README (lissage du texte, espaces insécables, contrôles natifs) |
| 22/10/2026 | M1 · base de données locale | Supabase local dans Docker (Colima, sans Docker Desktop, ports sur 127.0.0.1 seulement) ; 8 migrations (27 tables, RLS partout, clés composées avec la boutique, droits par colonne, seaux de fichiers, temps réel) revues par quatre relectures indépendantes puis corrigées ; données de démo du prototype chargées (30 commandes, 24 conversations, 89 messages…) avec le compte `salma@boutique.ma` ; tests de la base (`supabase test db`) ; [database.md](../05-database/database.md) |

## ⏳ À faire

### Maintenant

| # | Tâche | Qui | Jalon |
|---|---|---|---|
| 1 | Clé OpenAI de test **fournie et validée** (`apps/api/.env.openai-test`, limite 3 $, à révoquer après M3) ; **reste à régénérer** la clé secrète Supabase collée dans le chat | Vendeur | — |
| 2 | ~~**Première migration**~~ **faite en local** (voir M1 ci-dessus), reste à la pousser sur le projet hébergé, avec ta validation : schéma complet avec `shop_id` et RLS, extension `vector`, correction de `rls_auto_enable()`, données de départ (Agadir 19 DH) | Claude | M1 |
| 3 | Tests de RLS faits en local ; reste la relecture des alertes de sécurité et de performance du projet hébergé après le transfert | Claude | M1 |
| 4 | Générer les types TypeScript (`supabase gen types`) et les modèles Dart depuis le schéma, quand l'API et l'application s'y branchent | Claude | M1 |
| 5 | **M2 — Backend** : étapes 0 à 8 faites, testées (117 tests backend, 134 tests de base) et **fusionnées dans `develop` et `main`** ; **étape 9 reportée** (numéro de test Meta bloqué par l'ancien portfolio ToyFlow, voir [pending-log.md](pending-log.md)) | Claude | M2 |
| 6 | ~~Créer l'application Meta~~ faite le 23/10 (app et portfolio « COD Agent ») ; reste le numéro de test, voir [pending-log.md](pending-log.md) | Vendeur (guidé) | M2 |
| 7 | **M3 — Agent de vente IA** : **terminé, vérifié et fusionné** dans `develop` et `main` ([m3-ai-agent-plan.md](../07-ai-agent/m3-ai-agent-plan.md)). 3 problèmes trouvés avec le vrai modèle OpenAI et corrigés (vocal silencieux, phrases recopiées en français, test de cache instable) ; 319 tests backend, 158 tests de base, 14 tests en direct, tous relancés et au vert | Claude | M3 |
| 8 | ~~**M4 — Banc d'essai**~~ **non retenu** (décision du 23/10) : `gpt-4o-mini` gardé, validé par les tests en direct de M3 ([plan gardé comme référence](../08-evals/m4-evals-plan.md)) | — | M4 |
| 9 | **M5 (suite) — Brancher l'application** : **étapes 0 à 7 faites** sur `feat/m5-app-connect` ([m5-app-connect-plan.md](../09-app-connect/m5-app-connect-plan.md)) : connexion réelle, lectures en temps réel, écritures, actions par l'API, bac à sable, photos, états réels, scénario de bout en bout (mode `demo` intact : 320 tests de l'application). **Fusionné dans `develop` et `main` le 24/10/2026** (revue : API 338 tests, application 320, base 159, scénario de bout en bout 5/5 sur base neuve). Reste : enregistrement vocal dans le bac à sable, lecture des vocaux et vidéos, heure du fuseau de la boutique | Claude | M5 |
| 10 | **Validation en conditions réelles** : base vierge, application en mode réel, numéro de test Meta, deux téléphones clientes ; chaque écran et chaque bouton ([plan](../10-validation/production-validation-plan.md), [journal](../10-validation/results.md)), sur `feat/production-validation`. À faire : étape 0 (graine vierge, lancement réel, correctif d'envoi), puis les phases A à I | Vendeuse + Claude | M5 |
| 11 | **Plateforme générale** : catégories libres et écran Produits (tous produits, pas seulement des bijoux), l'IA présente par catégorie, « Configuration de l'IA » (profil de la boutique, instructions modifiables, règles fixes en lecture seule), arabe complet (37 → 913 textes). Conception : [README](../11-generic-platform/README.md), [plan G0 à G9](../11-generic-platform/plan.md), sur `feat/generic-catalog`. **Décisions G-01 à G-08 confirmées le 25/10/2026 ; G1 (base) faite : 178 tests de base ; G2 (API) faite ; G3 (prompt v2, agent général) faite ; G4 (grand catalogue, `search_products`) faite ; G5 (écrans Produits et Catégories) faite ; G6 (Configuration de l'IA, textes généraux) faite : 400 tests API et 350 tests de l'application au vert**, relecture G1–G7 faite (14 corrections, 180 / 407 / 410 tests) ; G7 (arabe complet) faite, captures en attente de validation du propriétaire : 988 textes traduits + test de couverture, codes « pourquoi », questions traduites en arabe, test de chaque écran en arabe (RTL, aucun texte français), 50 captures dans `docs/11-generic-platform/captures-ar/` ; G8, G9 à faire | Agent de développement | M5 |

### Ensuite (dans l'ordre)

| Jalon | Contenu | Détail |
|---|---|---|
| **M2** | Backend WhatsApp | Webhook (signature, idempotence), file pg-boss, enregistrement, médias, envoi, statuts avec coût réel |
| **M3** | Agent IA | Couche IA, contexte en cache, outils, contrôle avant envoi, regroupement, transcription, bac à sable |
| **M4** | Banc d'essai | 60 à 80 scénarios relus par le vendeur, lanceur, benchmark, choix du modèle |
| **M5** | Application Flutter | Thème du design system, authentification, temps réel, écrans du prototype, notifications push. En cours : migration du prototype avec données simulées, étapes 0 à 6 faites (tous les écrans du prototype), étapes 7 à 9 à venir (états transverses, démo guidée, parité) |
| **M6** | Escalade et apprentissage | Escalade, notification, secours WhatsApp, horaires calmes, retenir pour toutes, base de connaissances |
| **M7** | Commandes et livraison | Cycle de vie, validation, stock, doublons, livreurs, export, intégration du livreur |
| **M8** | Production | Vérification Meta, numéro dédié, templates, Supabase Pro, Railway, Sentry, revue de sécurité, lancement progressif |

## 🧭 Préparation côté vendeur

| Tâche | Pour | Statut |
|---|---|---|
| Clé OpenAI de test fournie (limite 3 $) ; régénérer la clé secrète Supabase | Maintenant | OpenAI : fait · Supabase : à faire |
| Limite de dépense OpenAI | Maintenant | Fait (3 $) |
| Noter ou réinitialiser le mot de passe de la base Supabase (Settings > Database) | M2 | À faire |
| Compte développeur Meta et application WhatsApp (numéro de test) | M2 | À faire |
| Un téléphone de test pour recevoir les messages | M2 | À faire |
| Relire les scénarios de test (darija) | M4 | À faire |
| Rédiger la fiche « Qualité et garantie » et les phrases interdites | M5 | À faire |
| 5 vraies photos de bijoux (et une vidéo portée si possible) | M5 | À faire |
| Compte Firebase pour les notifications | M5 | À faire |
| Choisir le livreur (et savoir s'il a une API) | M7 | À faire |
| Demande du statut auto-entrepreneur | M8 | À faire |
| Vérifier l'existence d'un compte Meta Business | M8 | À faire |
| Choisir le nom de la boutique (modifiable dans les réglages) | M8 | À faire |

## ⚠️ Points ouverts du prototype (non bloquants)

| Point | Détail |
|---|---|
| Photos des bijoux | Le prototype montre des icônes tant que les vraies photos ne sont pas fournies |
| Arabe de droite à gauche | Seule une partie des écrans est traduite |
| Filtre « Reportée » | Légèrement coupé à droite dans la barre de filtres des commandes |
| Nom de la plateforme | « COD Agent » est un nom provisoire |
| Questions du design system | [14-choix-et-questions.md](../../design-system/guide/14-choix-et-questions.md) : nom, police des titres, statuts ajoutés, focus en or, écran d'ouverture |
