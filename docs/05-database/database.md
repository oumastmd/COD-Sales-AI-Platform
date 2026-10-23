# Base de données — conception, usage local, passage vers Supabase

> Version 1.0 — 22 octobre 2026
> Documents liés : [architecture.md](../02-architecture/architecture.md) · [technical-requirements.md](../02-architecture/technical-requirements.md) · [development-plan.md](../00-project/development-plan.md) (jalon M1) · [database-app-mapping.md](database-app-mapping.md)

---

## 1. Où on en est

| Sujet | État |
|---|---|
| Base **locale** (Supabase dans Docker, sur ce Mac seulement) | Créée : 15 migrations, 33 tables, données de démo chargées, tests au vert |
| Projet Supabase **hébergé** `cod-sales-ai-dev` | **Toujours vide** : rien n'y a été poussé. Le transfert est une étape à part, avec ta validation (voir §8) |
| Application Flutter | Lit encore sa mémoire (`MockStore`). Elle sera branchée sur la base plus tard (voir §9) |
| Backend (`apps/api`) | Pas encore branché : c'est M2 |

Le schéma a été écrit à partir du cahier des charges (§11), de l'architecture et de tout ce que l'application affiche, puis relu par quatre revues indépendantes (sécurité, qualité Postgres, adéquation avec l'application, adéquation avec le backend et l'IA). Leurs corrections sont dans les migrations.

---

## 2. Lancer la base en local

Il faut un moteur Docker. Sur ce Mac, il est installé **sans Docker Desktop** : Colima (machine virtuelle), la ligne de commande `docker` et Lima, dans `~/development/` avec des liens dans `~/.local/bin/`.

```bash
export PATH="$HOME/.local/bin:$PATH"
export DOCKER_HOST="unix://$HOME/.colima/default/docker.sock"

colima start                      # une fois par session (4 CPU, 6 Go, 40 Go de disque)
cd COD-Sales-AI-Platform
npx supabase start -x edge-runtime,logflare,vector,imgproxy,mailpit,supavisor
npx supabase db reset             # applique les migrations puis supabase/seed.sql
npx supabase test db              # lance les tests de la base
npx supabase stop                 # arrête (les données sont gardées)
colima stop
```

| Service | Adresse (127.0.0.1 seulement) |
|---|---|
| API (PostgREST, Auth, Storage, Realtime) | http://127.0.0.1:54321 |
| Base PostgreSQL | 127.0.0.1:54322 (utilisateur `postgres`) |
| Studio (interface web) | http://127.0.0.1:54323 |

**Rien n'est joignable depuis le réseau.** La configuration de Colima (`~/.colima/_lima/_config/override.yaml` et `docker.ip: 127.0.0.1`) lie tous les ports de la machine virtuelle à `127.0.0.1` ; un port publié en `0.0.0.0` par un conteneur reste en `127.0.0.1` sur le Mac (vérifié).

**Compte de démonstration** (local seulement) : `salma@boutique.ma` / `motdepasse`, les identifiants que le prototype pré-remplit. Il est créé par `supabase/seed.sql`, qui n'est jamais exécuté sur un projet hébergé (voir §8).

**Lancer toute la chaîne** (base, API avec le vrai modèle de test et un faux WhatsApp, application en mode `live`) : voir le README, section « The app on your own data ». `npm run local` (dans `apps/api`) démarre l'API et le faux WhatsApp ; `flutter run --dart-define=DATA_SOURCE=live` (dans `apps/app`) ouvre l'application sur ces données.

Les clés locales s'obtiennent avec `npx supabase status -o env`. Elles ne sont pas secrètes (elles ne valent que pour cette base locale) mais ne les colle nulle part.

---

## 3. Le schéma

Deux schémas : `public` (les tables, joignables par l'API de données selon les droits ci-dessous) et `app` (fonctions privées pour les règles de sécurité et les déclencheurs, **non exposé**).

Une migration par domaine, dans l'ordre :

| Migration | Contenu |
|---|---|
| `…100000_foundation` | Extension `vector`, fonctions privées, `shops`, `shop_members`, `profiles`, `shop_settings`, procédure `app.secure_table` |
| `…100100_catalog` | `products`, `variants`, `packs`, `pack_items`, `ads`, `offers`, fonction `adjust_stock` |
| `…100200_places_and_couriers` | `cities`, `couriers` |
| `…100300_customers_and_orders` | `customers`, `orders`, `order_items`, `order_events` |
| `…100400_conversations_and_messages` | `conversations`, `messages` |
| `…100500_escalations_and_knowledge` | `escalations`, `human_requests`, `knowledge_entries`, `knowledge_embeddings`, `banned_phrases` |
| `…100600_costs_stats_activity` | `ai_runs`, `daily_stats`, `shop_metrics`, `activity_events` |
| `…100700_storage_and_realtime` | Buckets `product-media` et `chat-media`, publication temps réel |
| `20261023100100_conversation_customer_window` | `conversations.last_customer_message_at` : début de la fenêtre de 24 h de WhatsApp |
| `20261023110400_supervisor_observation` | `agent_policies` (autonomie du Patron par type d'action, tout à « proposition » ; modifiable par propriétaire et admins), `agent_findings` (ce qu'il remarque ; lecture propriétaire et admins), `ai_runs.purpose` accepte `supervisor` |
| `20261023110300_agent_turn_claim` | `conversations.agent_turn_claimed_at` : un seul tour de l'IA à la fois par conversation |
| `20261023110200_sandbox_orders` | `orders.is_sandbox` : commandes du bac à sable, numérotées à part (à partir de 10 000 000) ; l'application doit les écarter des listes |
| `20261023110100_conversation_summary_marker` | `conversations.summary_until_seq` (jusqu'où va le résumé) ; `ai_runs.purpose` accepte `summary` |
| `20261023110000_m3_ai_foundations` | `ai_runs.prompt_version` et `sandbox` ; `is_sandbox` sur `customers` et `conversations` (une cliente et une conversation de bac à sable par boutique) |
| `20261023100000_m2_backend_foundations` | M2 : `whatsapp_channels`, `whatsapp_webhook_events`, `domain_events` (réservées au backend), `agent_actions` (lue par propriétaire et admins), `orders.version` (verrou optimiste) |

### Les 33 tables

| Table | Rôle |
|---|---|
| `shops` | Une ligne par boutique (nom, fuseau horaire, compteur des numéros de commande) |
| `shop_members` | Qui appartient à quelle boutique, avec son rôle (`owner`, `admin`, `agent`) |
| `profiles` | Nom affiché d'un utilisateur (« Bonsoir Salma ») |
| `shop_settings` | Réglages de l'IA : ton, pause globale, horaires calmes, notifications, budget, fiche qualité, politique d'échange |
| `products`, `variants` | Les bijoux, et leurs déclinaisons (finition + taille, stock, photo) |
| `packs`, `pack_items` | Les parures et leur composition |
| `ads` | Les pubs qui amènent des clientes (correspondance pub → bijou) |
| `offers` | Les offres (livraison offerte, 2e pièce à −50 %, prix spécial) |
| `cities` | Le tableau des villes : seule source de tarifs de livraison pour l'IA |
| `couriers` | Les livreurs |
| `customers` | Les clientes (identité WhatsApp, téléphone facultatif) |
| `orders`, `order_items`, `order_events` | Les commandes, leurs lignes (nom et prix copiés au moment de la commande) et leur historique (ajout seulement) |
| `conversations`, `messages` | Une conversation par cliente ; tous les types de messages (texte, vocal, photo, vidéo, position, récapitulatif, ligne système) |
| `escalations`, `human_requests` | Questions de l'IA ; demandes « À traiter par un humain » |
| `knowledge_entries`, `knowledge_embeddings` | Ce que l'IA a appris ; les vecteurs de recherche, à part (le backend seul y touche) |
| `banned_phrases` | Les phrases interdites |
| `ai_runs` | Journal des appels à l'IA (modèle, jetons, coût, outils, résultat du contrôle) |
| `daily_stats`, `shop_metrics` | Coûts et activité par jour ; chiffres de l'accueil et des statistiques (recalculés par le backend) |
| `activity_events` | Le fil « Ce qui s'est passé » |
| `whatsapp_channels` | Le numéro WhatsApp de la boutique (`phone_number_id` : retrouve la boutique d'un webhook). Backend seulement |
| `whatsapp_webhook_events` | Chaque webhook reçu, tel quel, gardé 30 jours. Backend seulement |
| `domain_events` | Outbox : les événements écrits avec le changement qu'ils décrivent. Backend seulement |
| `agent_actions` | Journal des actions des agents (raisons, niveau d'autonomie, annulable jusqu'à…). Lecture : propriétaire et admins |
| `agent_policies`, `agent_findings` | Niveaux d'autonomie du Patron et ses limites (150 DH, 5 relances par jour) ; ses alertes. Écriture par le backend (les règles sont modifiables depuis l'application) |

### Conventions

- **Identifiants** : `uuid`. Le numéro d'une commande (`#1045`) est une colonne à part, donnée en ordre par boutique (`shops.last_order_number`, déclencheur `assign_order_number`) et jamais modifiable.
- **Boutique partout** : chaque table métier a `shop_id`. Une ligne enfant désigne son parent par **clé composée** `(parent_id, shop_id)` : elle ne peut pas pointer vers les données d'une autre boutique (testé).
- **Argent** : `numeric` en dirhams. Total d'une commande = sous-total − remise + livraison (contrainte). Le serveur calcule, l'IA ne calcule jamais.
- **Dates** : `timestamptz` = vrais instants UTC. « Aujourd'hui », les horaires calmes et les cumuls par jour suivent `shops.timezone` (Africa/Casablanca). Le jeu de démo est écrit à l'heure du Maroc dans l'application ; `seed.sql` le convertit.
- **Textes** : bornes de longueur sur tout ce qui entre dans le prompt de l'IA.
- **Fichiers** : le chemin d'un fichier commence par l'identifiant de la boutique (`<shop_id>/…`), vérifié par contrainte.

---

## 4. Sécurité

Principe d'architecture ([architecture.md](../02-architecture/architecture.md) §3) : l'application **lit** les données de sa boutique (RLS) et reçoit les mises à jour en temps réel ; toute **action** qui a un effet passe par l'API (`service_role`).

| Rôle | Droits |
|---|---|
| `anon` | Aucun, sur aucune table ni fonction |
| `authenticated` (l'application) | Lit les lignes de **sa** boutique. Écrit seulement la configuration, colonne par colonne (voir ci-dessous) |
| `service_role` (l'API) | Tout, hors RLS |

Chaque migration se termine par `call app.secure_table(...)`, qui active la RLS, crée les politiques et accorde les droits. Trois modes : `read` (lecture), `update` (lecture + modification), `edit` (+ ajout et suppression) ; deux publics : `members` (tous les membres) ou `admins` (propriétaire et admin seulement : coûts, chiffres, journal de l'IA) ; et une liste de colonnes que l'application peut écrire.

| Ce que l'application peut modifier | Détail |
|---|---|
| Boutique | Le **nom** seulement (le compteur de commandes et le fuseau sont au backend) |
| Réglages | Tous les champs de `shop_settings` |
| Catalogue | Bijoux, packs, pubs, offres, villes, livreurs, phrases interdites. Pas le stock en direct (voir `adjust_stock`), ni `sold_this_month` |
| Ce que l'IA a appris | Corriger la question ou la réponse, ou la désactiver (`active`), pas d'ajout ni de suppression |
| Tout le reste | Lecture seule : clientes, commandes, conversations, messages, questions, journal, coûts |

- **Stock** : l'application passe par `public.adjust_stock(variante, delta)` (changement relatif, jamais sous 0), pour ne pas écraser ce que l'API vient de retirer à la validation d'une commande.
- **Fonctions** : une fonction créée dans `public` n'est appelable par personne tant qu'on ne l'a pas autorisée (sinon elle serait appelable par l'API publique). Aujourd'hui une seule : `adjust_stock`, réservée aux comptes connectés.
- **Fichiers** : deux seaux privés. `product-media` (photos et vidéos des bijoux, écrits par la vendeuse) et `chat-media` (vocaux et photos des clientes, écrits par l'API ; l'application ne fait que lire).
- **Rôles** : un `agent` (employé de confirmation, plus tard) ne voit ni les coûts ni le journal de l'IA, et ne modifie pas la configuration.
- **Connexion** : l'inscription publique est fermée et le mot de passe fait au moins 12 caractères (`supabase/config.toml`). Sur le projet hébergé, il faudra faire pareil dans le tableau de bord (§8).

---

## 5. Données de démonstration

Les données de démonstration de l'application (celles du prototype) sont maintenant dans la base : mêmes chiffres, mêmes valeurs.

```
MockStore (Dart)  ──►  supabase/seed-data/demo-data.json  ──►  supabase/seed.sql  ──►  base locale
 flutter test            (apps/app/tool/export_demo_data.dart)   (node tools/db/build-seed.mjs)   (supabase db reset)
```

```bash
cd apps/app && flutter test tool/export_demo_data.dart        # écrit le JSON (identique d'un lancement à l'autre)
node tools/db/build-seed.mjs                                   # écrit supabase/seed.sql (--check pour vérifier qu'il est à jour)
npx supabase db reset                                          # recharge tout
```

L'export lit le `MockStore` lui-même : il ne peut pas s'écarter de ce que l'application affiche. Le constructeur du seed vérifie au passage ce que l'application affiche (somme des bijoux d'un pack, somme des lignes d'une commande, coût d'un jour, nombres de lignes) et s'arrête à la moindre différence.

Contenu : 1 boutique, 8 bijoux et 36 variantes, 3 packs, 3 offres, 3 pubs, 6 villes, 2 livreurs, 25 clientes, 30 commandes (12 statuts, 32 lignes, 109 événements), 24 conversations et 89 messages, 4 questions, 3 demandes pour un humain, 7 réponses apprises, 5 phrases interdites, 30 jours de coûts, 16 chiffres, 5 lignes d'activité, et le compte `salma@boutique.ma`.

À savoir :
- Les identifiants sont des UUID v5 de « type:identifiant dans l'application » : les mêmes à chaque génération.
- Les variantes « avec photo » reçoivent un chemin fictif (`<boutique>/demo/<variante>.jpg`) : **aucun fichier n'existe**. Les vraies photos arriveront avec la vendeuse.
- Les packs et leur composition (`pack_items`) sont déduits du texte de l'application, puis vérifiés contre la somme qu'elle affiche. Les paramètres des offres (2 pièces, −50 %, 179 DH) sont lus dans leur nom.
- Les vecteurs de recherche ne sont pas calculés (cela demande un appel à OpenAI) : `knowledge_embeddings` est vide.

---

## 6. Tests

`npx supabase test db` lance les tests pgTAP de `supabase/tests/database/` (chacun dans une transaction annulée à la fin) :

| Fichier | Vérifie |
|---|---|
| `00_schema.test.sql` | Structure : RLS partout, aucun droit pour `anon`, clés composées, seaux, publication temps réel (une table écoutée par l'application mais absente de la publication fait échouer tout l'abonnement) |
| `10_tenancy.test.sql` | Isolation entre deux boutiques, droits de chaque rôle, règles dont le backend dépend |
| `20_demo_data.test.sql` | Les données de démo sont celles du prototype (comptes, totaux, ordre) |
| `30_constraints.test.sql` | Règles de la base : types de messages, doublon de webhook, numéro et total d'une commande, historique en ajout seulement, offre active complète, phrase interdite trop courte |

**Tests de l'application contre cette base** (`flutter test`, dans `apps/app`) : `test/data/supabase_repositories_test.dart` compare ce que chaque dépôt Supabase lit avec ce que donnent les données de démonstration (valeurs et ordre), puis essaie les écritures (chaque test défait ce qu'il a fait). Il demande une base **fraîche** (`npx supabase db reset`) et passe son tour si la base locale ne tourne pas. Le scénario de bout en bout (`flutter test --dart-define=E2E=true test/e2e`) démarre l'API avec un modèle scripté et un faux Meta, joue le parcours cliente → IA → validation → réponse retenue → réglage, puis demande un nouveau `db reset`.

---

## 7. Ce que les revues ont fait corriger

Avant tout transfert, 8 défauts importants ont été corrigés dans les migrations : un message vocal entrant était refusé (il est enregistré avant sa transcription) ; une cliente sans numéro marocain ne pouvait pas être enregistrée ; l'application pouvait réécrire le compteur de commandes ; l'index du `wamid` ne permettait pas d'ignorer un webhook reçu deux fois ; le stock pouvait être écrasé ; une fonction créée plus tard aurait été appelable par `anon` ; les coûts étaient lisibles par un futur employé ; l'ordre des lignes et des événements d'une commande n'était pas gardé.

---

## 8. Passer sur Supabase (hébergé)

**Ne rien faire sans validation de la vendeuse.** Le projet `cod-sales-ai-dev` est vide ; l'état actuel du dépôt est la source de vérité (`supabase/migrations/`).

Avant le premier envoi :

1. Régénérer les clés OpenAI et la clé secrète Supabase (collées dans le chat), mettre à jour `apps/api/.env`.
2. `npx supabase db push --dry-run` : relire ce qui partirait. **Jamais `--include-seed`** : le seed crée un compte avec un mot de passe connu.
3. Dans le tableau de bord du projet : fermer l'inscription publique, exiger 12 caractères, activer la confirmation par e-mail et l'authentification à deux facteurs pour le propriétaire, couper « Allow public access » de Realtime. Ne pas lancer `supabase config push` avec le fichier local (l'adresse du site est locale).
4. Créer le compte de la vendeuse et sa boutique par l'API ou à la main (pas de seed), puis relancer les alertes de sécurité et de performance du projet : zéro alerte non expliquée.
5. Pour avoir les données de démo sur le projet de développement : seulement si on le décide, avec un compte et un mot de passe de développement, jamais ceux de la démo.

---

## 9. Points ouverts

À traiter quand le sujet arrive, sans migration cassante :

| Sujet | Quand | Détail |
|---|---|---|
| Charges brutes des webhooks | M2 | Une table pour garder le payload tel que Meta l'envoie ; l'objet `pricing` complet |
| Compteurs de conversation | M2 | `unread_count`, `last_activity_at`, `cost_dh` : incréments atomiques côté API |
| Suppression à la demande (loi 09-08) | M8 | Fonction réservée à l'API qui anonymise la cliente (`customers.anonymized_at`), vide l'adresse des commandes et supprime ses messages |
| Escalade | M6 | Numéro de la vendeuse pour le secours WhatsApp, jetons de notification, unicité des réponses apprises |
| Recherche par similarité | M6 | Fonction de recherche sur `knowledge_embeddings` (requête testée pendant la revue) |
| Sommes d'une commande | M7 | Contrôle que le sous-total égale la somme des lignes (aujourd'hui vérifié par l'API) |
| Branchement de l'application | après M2 | Voir [database-app-mapping.md](database-app-mapping.md) : correspondance champ par champ, ordres de tri, requêtes des écrans. À prévoir côté application : « Créer une offre » doit demander les paramètres de l'offre ; les montants deviennent des décimaux ; les conversations se chargent par pages |
