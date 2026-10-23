# M2 — Backend : plan détaillé

> Version 1.0 — 23 octobre 2026
> Branche : `feat/m2-backend` (créée depuis `develop`) · un commit par étape, poussé directement (pas de pull request)
> Statut : **étapes 0 à 8 terminées et fusionnées le 23/10/2026** ; **étape 9 reportée** (voir [pending-log.md](../00-project/pending-log.md))
> Documents liés : [platform-core.md](../02-architecture/platform-core.md) · [architecture.md](../02-architecture/architecture.md) · [database.md](../05-database/database.md) · [development-plan.md](../00-project/development-plan.md)

---

## 1. Objectif

Deux choses, dans le même jalon :

1. **Le backend WhatsApp** prévu au plan : **aucun message perdu, aucun message traité deux fois**, et le coût réel de chaque message enregistré.
2. **Les fondations du Patron** (étape A de [platform-core.md](../02-architecture/platform-core.md) §8) : le cœur métier en modules NestJS, la machine à états des commandes, les événements et le journal des actions. Le Patron lui-même n'agit pas encore, mais tout est prêt pour lui.

**Terminé quand :**
- un message envoyé depuis un téléphone de test apparaît en base et dans l'application, en temps réel ;
- le même webhook reçu deux fois n'est enregistré qu'une fois, et un webhook mal signé est refusé ;
- un message envoyé par le serveur arrive sur le téléphone, et son coût réel est enregistré ;
- un changement de statut de commande interdit est refusé, et chaque changement autorisé écrit un événement ;
- tout cela marche d'abord **en local avec le simulateur** (étapes 0 à 8), puis avec le vrai numéro de test Meta (étape 9).

## 2. Ce qui n'est pas dans M2

| Sujet | Jalon |
|---|---|
| L'agent de vente (réponses de l'IA, outils, contrôle avant envoi, transcription) | M3 |
| Le Patron qui observe et propose | M3 et M6 (étape B) |
| Brancher l'application Flutter sur la base à la place de la mémoire | Après M2 ([database-app-mapping.md](../05-database/database-app-mapping.md)) |
| Notifications push, escalades | M6 |
| Envoi du schéma vers Supabase hébergé, hébergement Railway | M8 (sur validation explicite) |

---

## 3. À lire avant de commencer

| # | Fichier | Pourquoi |
|---|---|---|
| 1 | [platform-core.md](../02-architecture/platform-core.md) | Le cœur métier, les événements, le journal, la règle d'or (l'IA passe par les mêmes portes que la vendeuse), les choix T-11 à T-17 |
| 2 | [architecture.md](../02-architecture/architecture.md) | Les flux : message entrant, statut sortant, commande |
| 3 | [technical-study.md](../02-architecture/technical-study.md) §3.3, §3.7, §4 | pg-boss, intégration WhatsApp, regroupement des messages |
| 4 | [database.md](../05-database/database.md) | Le schéma, la sécurité (`app.secure_table`), comment lancer la base locale |
| 5 | `supabase/migrations/20261022100400_conversations_and_messages.sql` | `messages.wa_message_id` (unicité), `status`, `cost_dh`, `pricing_category`, `billable`, `conversations.free_until` |
| 6 | [project-specification.md](../01-product/project-specification.md) | Tarifs WhatsApp au Maroc, fenêtre de 24 h, pubs Click-to-WhatsApp, exigence F-COST-01 |
| 7 | `apps/api/` | Le backend actuel (Fastify, une route `/health`) que l'étape 0 remplace |

---

## 4. Décisions techniques

| Sujet | Choix | Pourquoi |
|---|---|---|
| Framework | **NestJS** (dernière version stable) avec **`@nestjs/platform-fastify`** | T-11 : modules par domaine, injection de dépendances, *guards* ; Fastify en dessous pour la vitesse |
| Configuration | **Zod** au démarrage, dans un module `config` | Le serveur refuse de démarrer si une variable manque ou est fausse |
| Accès à la base | **Kysely** + `pg` (node-postgres), types générés depuis la base locale (`kysely-codegen`) | SQL typé, sans prendre la main sur les migrations (elles restent gérées par Supabase CLI) |
| Fichiers | **`@supabase/supabase-js`** (clé secrète) pour le Storage seulement | Les vocaux et photos vont dans le seau privé `chat-media` |
| File d'attente | **pg-boss** dans la même base (schéma `pgboss`) | T-03 et T-14 : nouvelles tentatives, tâches uniques, tâches planifiées exécutées une seule fois |
| Journaux | **pino** (`nestjs-pino`) | JSON structuré ; numéros masqués, jamais de clé ni de contenu de message en entier |
| Tests | **Vitest** (+ `unplugin-swc` pour les décorateurs) ; tests d'intégration sur la base locale | Même outil que maintenant ; vrais tests contre Postgres, pas de base simulée |
| Validation des entrées | **Zod** sur chaque webhook et chaque route | Un payload inattendu est enregistré puis rejeté proprement, jamais à moitié traité |
| Authentification de l'application | *Guard* qui vérifie le jeton Supabase de l'utilisateur, puis son appartenance à la boutique (`shop_members`) | Les routes de l'API agissent toujours pour une boutique précise |

---

## 5. Organisation du code

```
apps/api/
├── src/
│   ├── main.ts                      # démarrage NestJS + Fastify (corps brut gardé pour la signature)
│   ├── app.module.ts
│   ├── config/                      # schéma Zod des variables d'environnement
│   ├── database/                    # Kysely, types générés, transactions
│   ├── queue/                       # pg-boss : démarrage, déclaration des tâches
│   ├── events/                      # outbox : écriture et distribution des événements
│   ├── auth/                        # guard du jeton Supabase + boutique
│   ├── health/
│   └── modules/
│       ├── orders/                  # machine à états, commandes (validateOrder, changeOrderStatus…)
│       ├── customers/
│       ├── conversations/           # conversations et messages
│       ├── catalog/                 # lecture du catalogue, ajustement du stock
│       ├── whatsapp/                # webhook, signature, client Graph API, médias, statuts, tarifs
│       ├── costs/                   # coût des messages, cumuls du jour
│       └── agents/                  # journal des actions (le Patron viendra ici)
├── test/
│   ├── support/                     # base de test, fabriques de données
│   └── fake-meta/                   # simulateur : webhooks signés + faux Graph API
└── scripts/
    └── simulate.ts                  # « npm run sim » : envoyer un faux message depuis le terminal
```

Chaque module expose ses **commandes** (un service) ; un contrôleur HTTP ou une tâche ne contient pas de règle métier, il appelle une commande.

---

## 6. Base de données : ce qu'il faut ajouter

Nouvelles migrations dans `supabase/migrations/`, chacune terminée par `call app.secure_table(...)` comme les autres, avec leurs tests pgTAP.

| Table ou changement | Contenu | Qui y accède |
|---|---|---|
| `whatsapp_channels` | Le numéro WhatsApp de la boutique : `phone_number_id` (unique), `waba_id`, numéro affiché, version de l'API Graph, actif | Backend seulement. Sert à trouver la boutique d'un webhook (`metadata.phone_number_id`). Le jeton d'accès reste dans `.env`, jamais en base |
| `whatsapp_webhook_events` | Chaque webhook reçu, brut : date, signature valide ou non, type, payload, traité le, erreur | Backend seulement. Gardé 30 jours (tâche de nettoyage) ; sert à rejouer un webhook et à confirmer les vrais noms de champs |
| `domain_events` | L'outbox : type, auteur (`seller`, `sales_agent`, `supervisor`, `system`, `customer`), objet concerné, contenu, date, distribué le | Backend seulement |
| `agent_actions` | Le journal des actions : agent, type d'action, cible, raisons (`why`), niveau d'autonomie, état (`proposed`, `executed`, `undone`, `rejected`), annulable jusqu'au | L'application **lit** (propriétaire et admins) ; tout le reste par l'API |
| `orders.version` | Numéro de version de la commande | Verrou optimiste : deux modifications en même temps → la seconde est refusée |
| Schéma `pgboss` | Créé par pg-boss au démarrage | Jamais exposé par l'API de données (vérifier `schemas` dans `supabase/config.toml`) |

`agent_policies`, `agent_findings` et `agent_reports` (T-16) viendront avec l'étape B du Patron, pas en M2.

---

## 7. Les étapes

Chaque étape : un commit `M2 step N: …`, tous les contrôles du §9 au vert, `tasks.md` et `CHANGELOG.md` à jour dans le même commit.

### Étape 0 — Socle NestJS

| Tâches | Détail |
|---|---|
| Remplacer le Fastify actuel | NestJS + adaptateur Fastify ; garder `GET /health` (même réponse qu'aujourd'hui) |
| Configuration | Module `config` avec Zod ; mettre à jour `.env.example` (§8) |
| Journaux | `nestjs-pino` ; masquer numéros, jetons et contenus |
| Tests | Vitest avec SWC ; test de `/health` ; test « variable manquante → démarrage refusé » |
| Scripts | `dev`, `build`, `start`, `typecheck`, `test` gardent les mêmes noms |
| **Vérifier d'abord** | NestJS a besoin de `experimentalDecorators` et `emitDecoratorMetadata`. Le projet utilise TypeScript 7 : vérifier qu'il les prend en charge ; sinon, compiler avec SWC et garder `tsc` pour la seule vérification des types. Noter le choix |

**Terminé quand :** `npm run dev` répond sur `/health`, `typecheck`, `test` et `build` passent.

### Étape 1 — Accès à la base et nouvelles tables

| Tâches | Détail |
|---|---|
| Connexion | Kysely + `pg` sur `DATABASE_URL` (base locale `127.0.0.1:54322`) ; transactions ; arrêt propre |
| Types | `kysely-codegen` depuis la base locale, fichier généré commité, script `npm run db:types` |
| Migrations | Les tables du §6 et `orders.version` ; tests pgTAP (structure, droits : l'application ne lit pas les webhooks ni l'outbox, lit `agent_actions` seulement pour sa boutique) |
| Données de démo | Une ligne `whatsapp_channels` de test pour la boutique de démo, dans `seed.sql` (identifiants factices) |
| Test d'intégration | Lire les 30 commandes de démo par le module `orders` |

**Terminé quand :** `npx supabase db reset` et `npx supabase test db` passent avec les nouvelles tables ; le backend lit la base.

### Étape 2 — Fondations du Patron (cœur métier)

| Tâches | Détail |
|---|---|
| Machine à états | Table des passages autorisés entre les 12 statuts (`order_status`), en TypeScript, avec un test pour **chaque** passage autorisé et des tests de passages interdits |
| Commandes du module `orders` | `changeOrderStatus`, `validateOrder`, `assignCourier`, `cancelOrder` : vérifient la machine à états et la version, écrivent `order_events` (historique existant) **et** un événement `domain_events`, dans **une seule transaction** |
| Outbox | Service `EventsService.record(tx, event)` utilisable par tous les modules ; chaque événement porte son auteur |
| Journal des actions | Service `AgentActionsService` (enregistrer, marquer exécutée ou annulée) ; pas encore d'agent qui l'appelle, mais testé |
| Stock | `catalog.adjustStock` passe par la fonction SQL `adjust_stock` existante |

**Passages autorisés** (`apps/api/src/modules/orders/order-state-machine.ts`, 29 sur 144 couples) :

| De | Vers |
|---|---|
| Nouvelle | À valider, Annulée, Doublon |
| À valider | Confirmée, Annulée, Doublon |
| Confirmée | En préparation, Reportée, Annulée |
| En préparation | Expédiée, Reportée, Annulée |
| Expédiée | Livrée, Injoignable, Reportée, Retournée |
| Livrée | Payée, Retournée |
| Injoignable | Expédiée, Reportée, Annulée, Retournée |
| Reportée | Confirmée, En préparation, Expédiée, Annulée |
| Annulée | À valider (réouverture) |
| Doublon | Nouvelle, Annulée |
| Payée, Retournée | rien (état final) |

L'application affiche encore les 12 statuts au choix (données simulées) ; une fois branchée à l'API, elle ne proposera que les passages ci-dessus. Le stock passe par une mise à jour relative en SQL côté API : la fonction `adjust_stock` vérifie `auth.uid()`, que l'API n'a pas.

**Terminé quand :** un passage interdit (par exemple *Nouvelle* → *Expédiée*) est refusé ; un passage autorisé crée l'historique et l'événement ; deux modifications simultanées de la même commande → une seule réussit.

### Étape 3 — File d'attente pg-boss

| Tâches | Détail |
|---|---|
| Démarrage | pg-boss sur la même base, schéma `pgboss`, arrêt propre (les tâches en cours finissent) |
| Distribution des événements | Une tâche lit `domain_events` non distribués et les envoie aux abonnés ; idempotente (un événement distribué deux fois ne produit pas deux effets) |
| Tâche par conversation | `conversation-turn` : une seule tâche en attente par conversation (`singletonKey`), lancée environ **6 s** après le dernier message (T-10). En M2 elle ne répond pas : elle note que la conversation est prête pour l'agent (M3) |
| Nouvelles tentatives | Délai croissant, nombre maximum, tâches en échec gardées et visibles dans les journaux |
| Nettoyage | Tâche planifiée quotidienne : webhooks bruts de plus de 30 jours |

**Terminé quand :** trois messages rapprochés ne créent qu'une tâche `conversation-turn` ; une tâche qui échoue est rejouée ; un redémarrage ne perd rien.

### Étape 4 — Webhook WhatsApp (réception)

| Tâches | Détail |
|---|---|
| Inscription | `GET /webhooks/whatsapp` : vérifie `hub.verify_token`, renvoie `hub.challenge` |
| Signature | `POST /webhooks/whatsapp` : HMAC SHA-256 du **corps brut** avec `WHATSAPP_APP_SECRET`, comparaison à temps constant avec `X-Hub-Signature-256` ; mauvaise signature → 401, rien n'est traité |
| Réponse immédiate | Enregistrer le brut dans `whatsapp_webhook_events`, créer une tâche, répondre **200** tout de suite (Meta renvoie le webhook s'il attend trop) |
| Boutique | Trouver la boutique par `metadata.phone_number_id` (`whatsapp_channels`) ; numéro inconnu → enregistré, ignoré, signalé dans les journaux |
| Simulateur (début) | `test/fake-meta` : fabrique des webhooks réalistes (texte, vocal, image, vidéo, position, réponse à une pub avec `referral`, statuts) et les **signe** avec le secret de test ; `npm run sim -- text "Salam, bch7al hadi ?"` |

**Terminé quand :** un webhook signé est accepté en moins de 100 ms ; un webhook mal signé est refusé ; le brut est en base.

### Étape 5 — Enregistrement des messages entrants

| Tâches | Détail |
|---|---|
| Cliente | Trouver ou créer la cliente par `wa_id` (unique par boutique), nom de profil WhatsApp |
| Conversation | Trouver ou créer la conversation (une par cliente), mettre à jour `last_activity_at` et `unread_count` |
| Message | Insérer avec `on conflict (shop_id, wa_message_id) do nothing` : un webhook reçu deux fois = **un** message ; tous les types (`text`, `voice`, `image`, `video`, `location`) |
| Pub d'origine | Objet `referral` → pub (`ads.external_id`) → bijou ; message système `ad_arrival` ; `conversations.ad_id` ; fenêtre gratuite (`free_until`) |
| Fenêtre de 24 h | Noter l'heure du dernier message de la cliente (sert à l'envoi, étape 7) |
| Événement | `MessageReceived` dans l'outbox, puis la tâche `conversation-turn` |
| Temps réel | Vérifier que l'insertion arrive dans l'application par Supabase Realtime (déjà publié pour `messages`) |

**Terminé quand :** chaque type de message simulé est en base, une seule fois, relié à la bonne cliente et à la bonne conversation ; un message venant d'une pub est relié au bon bijou.

### Étape 6 — Médias entrants

| Tâches | Détail |
|---|---|
| Téléchargement | Tâche `download-media` : URL du média via l'API Graph (jeton Meta), puis le fichier |
| Stockage | Seau privé `chat-media`, chemin `<shop_id>/<conversation_id>/<message_id>.<ext>` (contrainte existante) ; `messages.media_path` |
| Limites | Taille et type vérifiés ; échec → nouvelles tentatives, puis message gardé sans fichier et erreur visible |
| Faux Graph API | Le simulateur sert aussi les fichiers (un vocal OGG et une photo d'exemple) |

**Terminé quand :** un vocal et une photo simulés sont dans `chat-media` et reliés à leur message.

### Étape 7 — Envoi et routes de l'application

| Tâches | Détail |
|---|---|
| Client Graph API | Envoi de texte, photo, vidéo et **template** ; version de l'API fixée dans la configuration ; adresse de base configurable (vrai Meta ou simulateur) |
| Fenêtre de 24 h | Hors fenêtre, seul un template est permis : refus clair sinon |
| File d'envoi | Tâche `send-message` avec nouvelles tentatives ; le message est créé en base **avant** l'envoi (état « en cours »), puis reçoit son `wamid` |
| Authentification | *Guard* : jeton Supabase de l'utilisateur vérifié, boutique vérifiée dans `shop_members`, rôle vérifié |
| Routes | `POST /conversations/:id/messages` (message de la vendeuse), `POST /conversations/:id/takeover` et `/handback` (prise de main), `POST /orders/:id/status` (passe par la machine à états de l'étape 2) |
| Faux Graph API | Le simulateur accepte les envois, renvoie un `wamid`, puis envoie les webhooks de statut |

**Terminé quand :** un message écrit par la vendeuse (avec le compte de démo `salma@boutique.ma`) part vers le simulateur, avec son `wamid` en base ; sans jeton ou pour une autre boutique → 401 ou 403.

### Étape 8 — Statuts et coût réel

| Tâches | Détail |
|---|---|
| Statuts | `sent` → `delivered` → `read`, ou `failed` avec l'erreur ; un statut plus ancien n'écrase jamais un plus récent |
| Coût | Objet `pricing` du webhook (`billable`, `category`, `type`) → tarif de la catégorie pour le Maroc (table de tarifs en configuration, en USD, avec le taux USD → DH) → `messages.cost_dh`, `pricing_category`, `billable` |
| Cumuls | `conversations.cost_dh`, `daily_stats.whatsapp_cost_dh` et la part de messages gratuits du jour |
| Vérification | Comparer, au premier vrai webhook (étape 9), les noms de champs de `pricing` avec ceux attendus ; adapter si besoin |

**Terminé quand :** un message simulé passe par les trois statuts ; un message payant simulé ajoute son coût à la conversation et au jour ; un message gratuit ajoute 0.

### Étape 9 — Essai réel avec Meta

| Tâches | Détail |
|---|---|
| Préparation (vendeuse, guidée) | Application Meta Developer, numéro de test WhatsApp, téléphone de test ajouté comme destinataire, jeton et secret dans `apps/api/.env` |
| Tunnel | Cloudflare Tunnel ou ngrok vers le backend local ; adresse du webhook déclarée chez Meta |
| Essai | Message du téléphone → en base et dans l'application ; réponse écrite dans l'application → reçue sur le téléphone ; statuts et coût enregistrés ; webhook renvoyé par Meta → ignoré |
| Vrais champs | Garder quelques webhooks réels anonymisés comme exemples de test ; corriger le simulateur s'ils diffèrent |

**Terminé quand :** les critères du §1 sont vrais avec le vrai téléphone.

---

## 8. Variables d'environnement (`apps/api/.env.example`)

| Variable | Rôle |
|---|---|
| `NODE_ENV`, `PORT`, `HOST`, `LOG_LEVEL` | Démarrage et journaux |
| `DATABASE_URL` | Connexion PostgreSQL (locale : `postgresql://postgres:postgres@127.0.0.1:54322/postgres`) |
| `SUPABASE_URL`, `SUPABASE_SECRET_KEY` | Storage et vérification des jetons (valeurs locales données par `npx supabase status`) |
| `WHATSAPP_APP_SECRET` | Vérification de la signature des webhooks |
| `WHATSAPP_VERIFY_TOKEN` | Inscription du webhook |
| `WHATSAPP_ACCESS_TOKEN` | Appels à l'API Graph |
| `WHATSAPP_GRAPH_VERSION` | Version fixée de l'API Graph |
| `WHATSAPP_GRAPH_BASE_URL` | `https://graph.facebook.com` en vrai, l'adresse du simulateur en local et en test |
| `USD_TO_DH` | Taux de conversion des tarifs Meta |

Les valeurs réelles ne vont **jamais** dans git. Les tests utilisent des secrets factices.

---

## 9. Contrôles à chaque étape

| Contrôle | Commande |
|---|---|
| Types | `npm run typecheck` (dans `apps/api`) |
| Tests | `npm test` (base locale démarrée) |
| Build | `npm run build` |
| Base | `npx supabase db reset && npx supabase test db` (si une migration change) |
| Application | `flutter analyze && flutter test` (si `apps/app` change) |
| Secrets | Recherche de clés dans ce qui va être commité |

---

## 10. Règles

- **Aucun appel réseau vers Meta avant l'étape 9**, aucun envoi vers Supabase hébergé.
- **Une seule porte** : toute modification de commande, de conversation ou de stock passe par une commande d'un module (jamais de SQL direct dans un contrôleur ou une tâche).
- **Chaque tâche est idempotente** : rejouée deux fois, elle ne produit pas deux effets.
- **Journaux** : numéro de téléphone masqué (`+212 6•• •• •• 83`), jamais de jeton, jamais le contenu complet d'un message.
- **Commits** en anglais, un par étape ; `tasks.md` et `CHANGELOG.md` mis à jour dans le même commit.
- À la fin de M2 : fusion dans `develop` (localement, puis push), puis toutes les branches alignées.

---

## 11. Points à vérifier en route

| Point | Quand |
|---|---|
| TypeScript 7 et les décorateurs de NestJS | Étape 0 |
| Corps brut de la requête disponible avec l'adaptateur Fastify (nécessaire à la signature) | Étape 4 |
| Noms exacts des champs `referral` et `pricing` | Étape 9, sur de vrais webhooks |
| Durée de la fenêtre gratuite ouverte par une pub | Étape 9 |
| Compatibilité de la version de pg-boss avec Postgres 17 | Étape 3 |

---

## 12. Ce qu'il faut de la vendeuse

| Quoi | Pour |
|---|---|
| Feu vert pour commencer | Étape 0 |
| Clés OpenAI et Supabase régénérées | Avant l'étape 9 (et avant M3) |
| Application Meta Developer, numéro de test, téléphone de test | Étape 9 (je guide pas à pas) |
