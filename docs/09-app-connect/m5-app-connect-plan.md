# M5 (suite) — Brancher l'application sur la base et le backend : plan détaillé

> Version 1.0 — 23 octobre 2026
> Branche : `feat/m5-app-connect` (créée depuis `develop`) · un commit par étape, poussé directement (pas de pull request)
> Statut : **terminé — étapes 0 à 7 faites** (reste, hors périmètre de ce plan : enregistrement et lecture des vocaux, vidéos, heure du fuseau de la boutique)
> Documents liés : [database-app-mapping.md](../05-database/database-app-mapping.md) · [database.md](../05-database/database.md) · [architecture.md](../02-architecture/architecture.md) §3 · [m2-backend-plan.md](../06-backend/m2-backend-plan.md) · [m3-ai-agent-plan.md](../07-ai-agent/m3-ai-agent-plan.md) · [apps/app/MIGRATION_NOTES.md](../../apps/app/MIGRATION_NOTES.md)

---

## 1. Objectif

Aujourd'hui, l'application Flutter (les 24 écrans du prototype) lit des **données simulées en mémoire**, et le backend (WhatsApp, agent IA, Patron) tourne à côté sans elle. Ce jalon les **relie** :

- la vendeuse **se connecte** avec son vrai compte ;
- l'application **lit** les données de sa boutique dans Supabase (RLS) et les voit changer **en temps réel** ;
- toute **action** qui a un effet (envoyer un message, valider une commande, répondre à une question de l'IA) passe par **l'API** ;
- la configuration (catalogue, villes, livreurs, règles, réglages) s'écrit directement dans Supabase, colonne par colonne, comme prévu par la sécurité.

**Terminé quand :**
- connexion avec le compte de démo `salma@boutique.ma`, sur le web et sur Android ;
- un message simulé (`npm run sim`) apparaît **en direct** dans « Conversations », l'IA lui répond (vrai modèle, clé de test) et la réponse s'affiche ;
- la vendeuse valide une commande dans l'application : la confirmation part au faux Meta, le statut change partout, l'annulation sur 5 s marche ;
- elle répond à une question de l'IA avec « Retenir pour toutes » : la réponse part à la cliente et l'IA s'en sert au tour suivant ;
- elle modifie un prix, un stock, un tarif de livraison : l'IA utilise la nouvelle valeur au tour suivant ;
- le mode démo (données simulées, aucune connexion) **marche toujours**, avec tous ses tests et la démo guidée.

## 2. Ce qui n'est pas dans ce jalon

| Sujet | Jalon |
|---|---|
| Notifications push (Firebase Cloud Messaging) | M6 (il faut un projet Firebase) |
| Vrai numéro WhatsApp | Étape 9 de M2 ([pending-log.md](../00-project/pending-log.md)) |
| Écrans du Patron (journal, propositions, réglages d'autonomie) | Avec l'étape C (M7) ; à dessiner d'abord dans le prototype |
| Mise en ligne (Supabase hébergé, Railway, application publiée) | M8 |

---

## 3. À lire avant de commencer

| # | Fichier | Pourquoi |
|---|---|---|
| 1 | [database-app-mapping.md](../05-database/database-app-mapping.md) | **La référence** : pour chaque modèle Dart, la table et la colonne ; pour chaque méthode de dépôt, la lecture et le chemin d'écriture ; les requêtes de chaque écran. Sa section « Écarts » dit ce qui a changé depuis |
| 2 | [database.md](../05-database/database.md) §4 | Ce que l'application a le droit de lire et d'écrire (RLS, colonnes, `adjust_stock`) |
| 3 | `apps/app/lib/data/` | Les 11 interfaces de dépôt (47 méthodes), les implémentations `Mock…`, `providers.dart` (le seul endroit qui choisit les implémentations) |
| 4 | `apps/api/src/modules/*/` (contrôleurs) | Les routes qui existent : messages, prise de main, statut de commande, bac à sable |
| 5 | [apps/app/MIGRATION_NOTES.md](../../apps/app/MIGRATION_NOTES.md) | Les choix de l'application (horloge, adresses, toasts, états des listes) à garder |
| 6 | `supabase/seed.sql` | Le compte de démo et les données de démo, identiques à celles de l'application |

---

## 4. Décisions techniques

| Sujet | Choix | Pourquoi |
|---|---|---|
| Deux sources de données | `--dart-define=DATA_SOURCE=demo` (par défaut) ou `live` ; `providers.dart` choisit les implémentations `Mock…` ou `Supabase…` | Le mode démo reste intact (tests, démo guidée, présentation) ; aucun écran ne change |
| Accès à Supabase | **`supabase_flutter`** (SDK officiel) : authentification, lectures, temps réel, stockage | T-08 |
| Appels à l'API | Un client unique (`ApiClient`, paquet `http`) qui ajoute le jeton Supabase de la vendeuse ; erreurs traduites en messages de l'application | Une seule porte, un seul endroit pour les erreurs |
| Configuration | `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` (publique), `API_URL` par `--dart-define` ; valeurs locales par défaut en développement | Aucune clé secrète dans l'application |
| Temps réel | Une souscription par table utile, filtrée par boutique ; à chaque changement, la liste concernée est relue (pas de recollage à la main des lignes reçues) | Simple et toujours juste ; le volume d'une boutique le permet |
| Modèles | Les modèles Dart actuels restent ; une fonction `fromRow` par modèle, d'après le tableau A de la correspondance | Les écrans ne voient aucune différence |
| Horloge | En mode `live`, l'horloge est la vraie (le mode démo garde le 21 octobre 2026 à 21:42) | |
| CORS | Le backend accepte les adresses de l'application en développement (`localhost`) ; liste configurable (`CORS_ORIGINS`) | Sans cela, l'application web ne peut pas appeler l'API |

---

## 5. Les routes à ajouter au backend

Toutes protégées par le *guard* de M2 (jeton Supabase, appartenance à la boutique, rôle). Chacune appelle une commande d'un module (règle d'or).

| Route | Rôle | Module |
|---|---|---|
| `POST /conversations/:id/read` | Marquer une conversation lue (`unread_count = 0`) | conversations |
| `POST /escalations/:id/answer` | Répondre à une question de l'IA : réponse adaptée à la langue de la cliente puis envoyée ; portée « pour toutes » (réponse apprise + vecteur) ou « cas particulier » ; ville à ajouter ; conversation rendue à l'IA | escalations, knowledge, catalog |
| `POST /human-requests/:id/handled` | Demande « À traiter par un humain » traitée ; conversation rendue à l'IA | conversations |
| `POST /orders/:id/validate` | Valider une commande « À valider » : statut « Confirmée », confirmation à la cliente (template), stock retiré | orders, outbound |
| `POST /orders/:id/undo-validation` | Annuler la validation dans les 5 s : retour « À valider », confirmation retirée si elle n'est pas partie | orders |
| `POST /orders/:id/courier` | Choisir le livreur | orders |
| `POST /orders` | Commande créée à la main par la vendeuse (cliente trouvée ou créée par son téléphone) | orders, customers |
| `POST /catalog/products/:id/photo` *(si besoin)* | Lien d'envoi signé pour la photo d'une variante | catalog |

`POST /orders/:id/status`, `POST /conversations/:id/messages`, `/takeover`, `/handback` et les routes du bac à sable existent déjà.

---

## 6. Les étapes

Chaque étape : un commit `M5c step N: …`, les contrôles du §8 au vert, `tasks.md` et `CHANGELOG.md` à jour dans le même commit.

### Étape 0 — Socle

| Tâches | Détail |
|---|---|
| Paquets | `supabase_flutter`, `http` |
| Configuration | `lib/app/config.dart` : `DATA_SOURCE`, `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `API_URL` ; valeurs locales par défaut |
| Démarrage | Supabase initialisé seulement en mode `live` |
| `providers.dart` | Choix des implémentations selon `DATA_SOURCE` |
| `ApiClient` | Jeton ajouté, erreurs 401 (retour à la connexion), 403, 409 (commande modifiée entre-temps), 5xx et hors ligne traduites |
| Backend | CORS (`CORS_ORIGINS`) |
| Lancement | Une configuration `flutter-app-live` dans `.claude/launch.json` et une commande documentée |

**Terminé quand :** l'application démarre dans les deux modes ; en mode `demo`, tous les tests et la suite de comparaison restent au vert.

### Étape 1 — Connexion

| Tâches | Détail |
|---|---|
| Écran de connexion | Vraie connexion Supabase (e-mail et mot de passe) à la place de la connexion simulée ; erreurs claires (« identifiants incorrects », « pas de réseau ») |
| Session | Gardée entre deux ouvertures ; déconnexion dans « Plus » |
| Boutique | Après la connexion : la boutique de la vendeuse (`shop_members`) et son rôle ; un fournisseur `currentShop` |
| Routes | Sans session, toutes les adresses mènent à la connexion |
| Écran verrouillé | Reste comme dans le prototype (le déverrouillage biométrique viendra plus tard) |

**Terminé quand :** `salma@boutique.ma` se connecte, recharge la page sans perdre sa session, se déconnecte.

### Étape 2 — Lectures en temps réel

Une implémentation `Supabase…Repository` par interface, pour les méthodes de **lecture**, d'après les sections A, C, D et E de la correspondance :

| Ordre | Dépôts | Écrans |
|---|---|---|
| 1 | Conversations (liste et messages), clientes | Conversations, conversation |
| 2 | Commandes (lignes, historique) | Commandes, détail, validation, accueil |
| 3 | Questions de l'IA, demandes humaines | Questions, À traiter |
| 4 | Catalogue, villes, livreurs | Catalogue, fiche bijou, packs, villes, livreurs |
| 5 | Réponses apprises, règles, réglages | Ce que l'IA a appris, Qualité et règles, Réglages |
| 6 | Coûts, chiffres, activité | Accueil, Coûts, Statistiques |

Pour chacun : la requête, le temps réel (souscription filtrée par boutique), et un test qui compare ce que l'implémentation Supabase lit sur la base locale avec ce que l'implémentation simulée donne (mêmes données de démo).

**Terminé quand :** chaque écran affiche, en mode `live`, exactement ce qu'il affiche en mode `demo` ; un changement fait en base (Studio) apparaît sans recharger.

### Étape 3 — Écritures directes (configuration)

| Dépôt | Écriture |
|---|---|
| Catalogue | Bijou, variante, offre, pack (avec ses lignes), pub ; stock par `adjust_stock` ; photo dans le seau `product-media` |
| Villes, livreurs | Ajouter, desservie ou non, tarif, délai, actif |
| Réponses apprises | Corriger, désactiver, réactiver |
| Règles, réglages | Fiche qualité, politique d'échange, phrases interdites, réglages de l'IA, nom de la boutique |

**Terminé quand :** chaque modification faite dans l'application est en base, et l'agent l'utilise au tour suivant (vérifié dans le bac à sable).

### Étape 4 — Actions par l'API

| Tâches | Détail |
|---|---|
| Backend | Les routes du §5, chacune avec ses tests (droits, cas refusés, idempotence) |
| Application | Les méthodes d'action des dépôts appellent l'API : marquer lu, envoyer un message, prendre et rendre la main, répondre à une question, traiter une demande, valider et annuler, statut, livreur, commande manuelle |
| Erreurs | Un 409 (la commande a changé entre-temps) affiche un toast et relit la commande |

**Terminé quand :** les parcours 1 à 11 du brief M5 marchent en mode `live` (voir §7).

### Étape 5 — Bac à sable et médias

| Tâches | Détail |
|---|---|
| Bac à sable | L'écran appelle `POST /sandbox/messages`, `/voice`, `/reset` ; il affiche la réponse, les outils, le contrôle et le coût renvoyés par l'API |
| Médias des conversations | Vocaux, photos et vidéos de `chat-media` par liens signés de courte durée |
| Photos des bijoux | `product-media` par liens signés ; les dessins actuels restent quand il n'y a pas de photo |

**Terminé quand :** un vocal envoyé dans le bac à sable est transcrit et compris ; une photo de bijou ajoutée dans l'application est envoyée par l'IA.

### Étape 6 — États réels

| Tâches | Détail |
|---|---|
| Chargement, vide, erreur, hors ligne | Les états de liste du prototype, branchés sur le vrai réseau ; bandeau « hors ligne » quand la connexion tombe, reprise automatique |
| Session expirée | Retour propre à la connexion |

**Terminé quand :** couper le backend ou le réseau affiche les bons états, et tout reprend quand il revient.

### Étape 7 — De bout en bout

| Tâches | Détail |
|---|---|
| Scénario | Backend + base locale + simulateur Meta + application en mode `live` : message de la cliente (`npm run sim`) → apparaît en direct → l'IA répond (vrai modèle, clé de test) → commande « À valider » → la vendeuse valide dans l'application → confirmation au faux Meta → statut « Confirmée » partout |
| Test automatique | Le même scénario en test d'intégration (Playwright sur l'application web, ou `integration_test` Flutter) avec le faux modèle |
| Documentation | Comment tout lancer en local, dans [database.md](../05-database/database.md) et le README |

**Terminé quand :** le scénario passe à la main et en test automatique.

---

## 7. Les parcours à vérifier en mode `live`

Les 11 parcours du [brief M5](../04-flutter-app/prototype-to-flutter-migration.md) : question de l'IA, validation d'une commande, ville inconnue, réponse bloquée, nouvelle commande, prise de main, catalogue et photo, packs et offres, coûts, horaires calmes, arabe. Ceux qui dépendent de la démo guidée restent en mode `demo`.

---

## 8. Contrôles à chaque étape

| Contrôle | Commande |
|---|---|
| Application | `flutter analyze && flutter test` (mode `demo`, comme aujourd'hui) |
| Comparaison avec le prototype | `tools/parity` en mode `demo` (rien ne doit bouger) |
| Backend | `npm run typecheck && npm test && npm run build` (dans `apps/api`) |
| Base | `npx supabase db reset && npx supabase test db` |
| Agent (si le prompt ou les outils changent) | `npm run test:live`, puis `npx supabase db reset` |
| Secrets | Recherche de clés dans ce qui va être commité (seule la clé de test OpenAI est permise) |

---

## 9. Règles

- **Aucun écran ne lit Supabase ou l'API directement** : ils passent par les dépôts, comme aujourd'hui.
- **Le mode démo ne casse jamais** : c'est lui que testent `flutter test` et la suite de comparaison.
- L'application n'a **aucune clé secrète** : seulement l'adresse de Supabase, sa clé publique et l'adresse de l'API.
- Toute action qui a un effet passe par l'API ; l'application n'écrit directement que la configuration autorisée (database.md §4).
- Un commit par étape, poussé directement ; à la fin, fusion dans `develop` puis `main`, toutes les branches alignées.
