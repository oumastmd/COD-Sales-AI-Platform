# Étude Technique — Plateforme IA COD

> Version 1.0 — 20 octobre 2026
> Statut : **proposition à valider**
> Documents liés : [project-specification.md](../01-product/project-specification.md) · [competitive-analysis.md](../01-product/competitive-analysis.md)

---

## 1. Objectif et critères de choix

Cette étude choisit les technologies du MVP. Ce qui est déjà décidé : **Flutter** pour le web, Android et iOS, et **TypeScript** pour le backend.

Critères, par ordre d'importance :

1. **Fiabilité** : aucun message client perdu, chaque webhook traité une seule fois.
2. **Coût** : gratuit pendant le développement, moins de 35 $ par mois d'infrastructure en production.
3. **Simplicité** : un développeur seul (avec Claude Code) doit pouvoir tout comprendre et tout maintenir. Le moins de services possible.
4. **Compatibilité Flutter** : SDK officiels, temps réel pour l'inbox.
5. **Prêt pour le SaaS** sans travail supplémentaire (`shop_id` partout).

---

## 2. Vue d'ensemble

```
                         ┌─────────────────────────────────────────────┐
  Client WhatsApp ──────►│ Meta WhatsApp Cloud API                     │
                         └───────────────┬─────────────────────────────┘
                                         │ webhooks (messages + statuts)
                                         ▼
┌──────────────────────────── Backend TypeScript (Fastify) ───────────────────────────┐
│                                                                                     │
│  /webhooks/whatsapp ──► vérif. signature ──► enregistrement (idempotent) ──► file   │
│                                                                                     │
│  Workers (pg-boss) :                                                                │
│   • regroupement des messages (attente ~6 s)                                         │
│   • transcription des vocaux                                                         │
│   • agent IA (modèle + outils) ──► contrôle avant envoi ──► envoi WhatsApp           │
│   • escalades (push, secours WhatsApp après 15 min, horaires calmes)                 │
│   • suivi des coûts (webhooks de statut)                                             │
│                                                                                     │
│  API REST (pour l'application) : valider une commande, répondre à une escalade,     │
│  envoyer un message manuel, lancer le bac à sable, lancer le jeu de test            │
└──────────────┬───────────────────────────────┬──────────────────────────────────────┘
               │                               │
               ▼                               ▼
┌─────────────────────────────┐     ┌─────────────────────────┐
│ Supabase                     │     │ OpenAI (via AI SDK)     │
│  • PostgreSQL + pgvector     │     │  • modèle de chat       │
│  • Auth                      │     │  • transcription        │
│  • Storage (photos, vidéos)  │     │  • embeddings           │
│  • Realtime (inbox en direct)│     └─────────────────────────┘
└──────────────┬──────────────┘
               │ lecture directe (RLS par shop_id) + temps réel
               ▼
┌─────────────────────────────┐     ┌─────────────────────────┐
│ Application Flutter          │◄────│ Firebase Cloud Messaging│
│  web · Android · iOS         │     │ (notifications push)    │
└─────────────────────────────┘     └─────────────────────────┘
```

**Règle de séparation :**
- L'application Flutter **lit** directement dans Supabase (avec des règles de sécurité par `shop_id`) et reçoit les mises à jour **en temps réel**.
- Toute **action** qui a un effet (envoyer un message, valider une commande, appeler l'IA) passe par le **backend**. Les clés Meta et OpenAI ne sortent jamais du serveur.

---

## 3. Choix par composant

### 3.1 Backend : framework TypeScript

| Option | Avantages | Inconvénients |
|---|---|---|
| **Fastify** | Rapide, léger, validation des requêtes intégrée, très bon support TypeScript, écosystème mûr | Moins de structure imposée que NestJS |
| NestJS | Architecture très structurée (modules, injection de dépendances) | Lourd pour une petite équipe, beaucoup de code « cérémonie » |
| Hono | Très léger, tourne partout (Node, edge) | Écosystème plus jeune pour les workers longs |
| Express | Le plus connu | Vieillissant, typage et validation à ajouter soi-même |

**Recommandation : Fastify** sur **Node.js LTS**, avec **Zod** pour valider toutes les données entrantes (webhooks, API, réponses de l'IA).

> **Révisé le 23/10/2026 : NestJS** (avec l'adaptateur Fastify), pour structurer le cœur métier en modules et accueillir l'agent superviseur. Raisons et conséquences : [platform-core.md](platform-core.md) (T-11).

### 3.2 Base de données et services

| Option | Avantages | Inconvénients |
|---|---|---|
| **Supabase** | PostgreSQL + pgvector + authentification + stockage + temps réel en un seul service ; **SDK Flutter officiel** ; règles de sécurité par ligne (RLS) | Plan gratuit mis en pause après 1 semaine d'inactivité |
| Neon + Clerk + S3 | Très bon PostgreSQL serverless | 3 services à assembler, pas de temps réel intégré |
| Firebase (Firestore) | Excellent avec Flutter | Pas de SQL ni de jointures (commandes, stock) ; recherche vectorielle moins naturelle |
| PostgreSQL sur un VPS | Contrôle total, pas cher | Sauvegardes, sécurité et mises à jour à gérer soi-même |

**Recommandation : Supabase.**
- Développement : **plan gratuit** (500 Mo de base, 1 Go de stockage, fichiers de 50 Mo maximum, 2 projets).
- Production : **plan Pro à 25 $ par mois**, obligatoire parce que le plan gratuit se met en pause après 1 semaine d'inactivité.
- Stockage : moins de 50 produits × une vidéo compressée (environ 5 à 10 Mo) plus les photos, ça tient dans 1 Go. Il faut **compresser les vidéos** avant l'envoi.

### 3.3 File d'attente et tâches planifiées

Indispensable pour : ne perdre aucun message, regrouper les messages du client, réessayer en cas d'erreur, envoyer le secours WhatsApp après 15 minutes, respecter les horaires calmes.

| Option | Avantages | Inconvénients |
|---|---|---|
| **pg-boss** | File stockée **dans PostgreSQL** (Supabase) : pas de service en plus ; tâches planifiées, nouvelles tentatives, tâches uniques | Moins rapide que Redis (largement suffisant ici) |
| BullMQ + Redis | Très performant | Un service Redis de plus à héberger et payer |
| Supabase Queues (pgmq) | Intégré à Supabase | Plus bas niveau, planification à construire soi-même |

**Recommandation : pg-boss.**

### 3.4 Couche IA (indépendante du fournisseur)

| Option | Avantages | Inconvénients |
|---|---|---|
| **Vercel AI SDK** | Une seule interface pour OpenAI, Anthropic, Google… ; appels d'outils, sorties structurées validées avec Zod ; usage des tokens renvoyé | Une dépendance de plus |
| SDK OpenAI direct | Le plus simple | Changer de fournisseur demande de réécrire le code |
| LangChain | Très complet | Complexe, beaucoup d'abstractions inutiles ici |

**Recommandation : Vercel AI SDK.** Ça répond à la décision D-09 (changer de modèle sans réécrire le code).

**Optimisation du cache :** le début du prompt doit être **identique** d'un appel à l'autre (instructions, ton, fiche qualité, catalogue complet, tableau des villes, offres). Seule la fin change (connaissances trouvées, résumé et derniers messages de la conversation). Les tokens en cache coûtent 2 à 10 fois moins cher.

### 3.5 Transcription des vocaux

- Modèle : **gpt-4o-mini-transcribe** (0,003 $ par minute). À comparer avec gpt-transcribe (0,0045 $ par minute) sur le jeu de test Darija.
- Les vocaux WhatsApp sont en **OGG/Opus**, un format accepté par l'API de transcription. On télécharge le fichier depuis l'API Graph avec le jeton Meta, puis on le transcrit.
- La transcription est enregistrée dans le message et affichée dans l'inbox.

### 3.6 Base de connaissances (RAG)

- **pgvector** dans Supabase, avec un modèle d'embedding économique d'OpenAI (prix à confirmer au moment de l'implémentation ; le coût est négligeable à ce volume).
- Avec moins de 50 produits, le **catalogue n'utilise pas le RAG** : il est entièrement dans le prompt. Le RAG ne sert qu'aux **réponses apprises** du vendeur et aux règles libres.
- Recherche : les 3 à 5 entrées les plus proches, avec un seuil de similarité. En dessous du seuil, l'IA ne s'en sert pas.

### 3.7 Intégration WhatsApp

- **Cloud API de Meta directement**, sans intermédiaire (BSP) : aucun surcoût par message.
- Version de l'API Graph **fixée** dans la configuration.
- Webhook : vérification à l'inscription (`hub.challenge`), **vérification de la signature** `X-Hub-Signature-256` sur chaque requête, réponse 200 immédiate, puis traitement dans la file.
- **Idempotence** : l'identifiant du message WhatsApp (`wamid`) est unique en base, donc un webhook reçu deux fois n'est traité qu'une fois.
- **Pub d'origine** : les messages venant d'une pub Click-to-WhatsApp contiennent un objet `referral` (identifiant de la pub, titre, média…). Le backend associe l'identifiant de la pub à un produit (table `AdMapping`). Les noms exacts des champs sont à confirmer sur un vrai message de test.
- **Coût réel** : les webhooks de statut contiennent un objet `pricing` (facturable ou non, catégorie). On l'enregistre sur chaque message envoyé (exigence F-COST-01). Les valeurs exactes du modèle de tarification par message (gratuit service, fenêtre gratuite, normal) sont à confirmer sur de vrais webhooks.

### 3.8 Notifications push

- **Firebase Cloud Messaging** (gratuit) avec le plugin Flutter officiel : Android, iOS et web.
- Une notification d'escalade ouvre directement l'écran « Répondre ».
- **iOS** : il faut un **compte Apple Developer (99 $ par an)** pour les notifications push et pour installer l'application durablement sur un iPhone. Sur **Android**, l'application s'installe directement (fichier APK), sans frais. Le Play Store coûte 25 $ une seule fois, et seulement si on veut y publier l'application.

**Recommandation :** commencer par **Android + web**, et ajouter iOS seulement si le vendeur travaille sur iPhone.

### 3.9 Hébergement

| Option | Coût | Avantages | Inconvénients |
|---|---|---|---|
| **Railway (Hobby)** | 5 $ par mois, 5 $ d'usage inclus | Déploiement simple depuis git, pas de serveur à gérer | Usage facturé au-delà de 5 $ |
| Render | Offre gratuite, puis payant | Simple | L'offre gratuite **s'endort** : mauvais pour des webhooks |
| Fly.io | À l'usage | Proche des utilisateurs | Plus technique |
| VPS (ex. Hetzner) | Quelques euros par mois | Le moins cher à long terme | Sécurité, mises à jour et sauvegardes à gérer soi-même |
| Supabase Edge Functions | Inclus | Pas de serveur | Limites de durée d'exécution, mal adapté aux workers et à pg-boss |

**Recommandation :**
- **Développement :** le backend tourne sur l'ordinateur, avec un **tunnel** (Cloudflare Tunnel ou ngrok) pour recevoir les webhooks Meta.
- **Production :** **Railway Hobby**, un seul service (API + workers).
- **Application web Flutter :** hébergement statique gratuit (Cloudflare Pages ou Firebase Hosting).

### 3.10 Application Flutter

| Sujet | Choix proposé |
|---|---|
| État de l'application | **Riverpod** |
| Navigation | **go_router** (même navigation sur le web et le mobile) |
| Données et temps réel | **supabase_flutter** (SDK officiel) |
| Notifications | **firebase_messaging** |
| Traduction | Fichiers ARB (`flutter_localizations`), français d'abord |
| Kanban | Paquet de tableau glisser-déposer (ex. `appflowy_board`) à valider, sinon composant maison |
| Modèles de données | `freezed` + `json_serializable` |

### 3.11 Qualité, tests et suivi

| Sujet | Choix proposé |
|---|---|
| Tests backend | **Vitest** |
| Tests de l'agent | **Banc d'essai** maison : lance les 60 à 80 scénarios sur un ou plusieurs modèles et note chaque réponse (bonne langue, bon prix, pas de phrase interdite, bonne action) |
| Journaux | **pino** (JSON structuré) |
| Erreurs | **Sentry**, offre gratuite (backend + Flutter) |
| Migrations de base | Supabase CLI (fichiers SQL versionnés dans git) |

### 3.12 Sécurité

- Clés (Meta, OpenAI, clé de service Supabase) **uniquement sur le serveur**, dans un `.env` **exclu de git**. Un fichier `.env.example` sans valeur réelle documente les variables.
- **RLS** activé sur toutes les tables, avec une condition sur `shop_id` liée à l'utilisateur connecté.
- Signature des webhooks Meta vérifiée ; limitation du nombre de requêtes sur l'API.
- Limite de dépense OpenAI de 5 $ pendant le développement.
- Conservation des données et suppression sur demande (loi 09-08).

---

## 4. Conception de l'agent IA

### 4.1 Déroulement d'un tour de conversation

1. **Réception** : le webhook enregistre le message et crée une tâche de regroupement.
2. **Regroupement** : on attend environ **6 secondes** sans nouveau message du client. Trois messages envoyés à la suite donnent **une seule réponse** : c'est plus humain et moins cher.
3. **Préparation** : vocal → transcription ; image → description (P1).
4. **Contexte** :
   - partie fixe, en cache : instructions, ton, nom de la boutique, fiche qualité, catalogue, villes, offres ;
   - partie variable : connaissances trouvées dans la base, résumé de la conversation, 10 derniers messages, état de la commande en cours, pub d'origine.
5. **Appel au modèle** avec les outils (voir 4.2).
6. **Contrôle avant envoi** (exigence F-IA-13) :
   - aucune phrase interdite ;
   - **chaque montant cité** correspond à une valeur calculée par le serveur (prix, tarif de la ville, offre, total) ;
   - la langue correspond à celle du client.
   Si le contrôle échoue : une seule nouvelle tentative, puis une escalade.
7. **Envoi** : un seul message texte, plus le média si besoin (photo de la variante, vidéo).
8. **Journal** : modèle, tokens, coût, outils appelés, résultat du contrôle (table `AiRun`).

### 4.2 Outils de l'agent

| Outil | Rôle |
|---|---|
| `check_stock(variant_id)` | Disponibilité réelle d'une variante |
| `get_delivery_fee(city_text)` | Reconnaît la ville et renvoie le tarif et le délai ; « inconnue » déclenche une escalade |
| `compute_total(items, city)` | Calcule le total avec les offres et la livraison. **Le modèle ne calcule jamais lui-même** |
| `send_media(variant_id, type)` | Envoie la photo ou la vidéo |
| `upsert_order_draft(fields)` | Remplit la commande en cours (validation Zod : téléphone, ville…) |
| `request_confirmation()` | Génère le récapitulatif à partir des données du serveur |
| `confirm_order()` | Passe la commande au statut « À valider » après le « oui » du client |
| `escalate(reason, question)` | Crée une escalade (question inconnue, ville inconnue, réclamation…) |
| `handoff_to_human(reason)` | Place la conversation dans « À traiter par l'humain » (échange, retour) |

### 4.3 Boucle d'apprentissage

```
Question inconnue ──► escalate() ──► message d'attente au client
                            │
                            ▼
                Notification push (ou attente pendant les horaires calmes)
                            │
              pas de réponse après 15 min ? ──► secours WhatsApp
                            │
                            ▼
                Réponse du vendeur dans l'application
                            │
            ┌───────────────┴────────────────┐
            ▼                                ▼
   reformulée et envoyée au client    « Retenir pour tous » ?
                                             │ oui
                                             ▼
                              KnowledgeEntry + embedding (pgvector)
```

---

## 5. Organisation du code

Un seul dépôt git :

```
COD-Sales-AI-Platform/
├── docs/                    # cahier des charges, analyses, études
├── apps/
│   ├── api/                 # backend TypeScript (Fastify + workers pg-boss)
│   └── app/                 # application Flutter (web, Android, iOS)
├── supabase/
│   ├── migrations/          # schéma SQL versionné
│   └── seed.sql             # données de départ (Agadir 19 DH, exemples)
├── evals/
│   ├── scenarios/           # jeu de 60 à 80 scénarios
│   └── runner/              # banc d'essai des modèles
├── .env.example
└── README.md
```

---

## 6. Environnements

| Environnement | WhatsApp | Base | Backend |
|---|---|---|---|
| **Local** | Numéro de test Meta | Supabase (projet gratuit « dev ») | Ordinateur + tunnel |
| **Production** | Nouveau numéro dédié, entreprise vérifiée | Supabase Pro (projet « prod ») | Railway |

---

## 7. Coûts de l'infrastructure

| Poste | Développement | Production |
|---|---|---|
| Supabase | 0 $ (gratuit) | 25 $ / mois |
| Railway | 0 $ (local) | ≈ 5 $ / mois |
| Hébergement de l'application web | 0 $ | 0 $ |
| Firebase Cloud Messaging | 0 $ | 0 $ |
| Sentry | 0 $ | 0 $ (offre gratuite) |
| Apple Developer (seulement si iPhone) | — | 99 $ / an |
| Google Play (optionnel) | — | 25 $ une seule fois |
| **Total mensuel (hors IA et WhatsApp)** | **0 $** | **≈ 30 $** |

Ces chiffres confirment l'estimation du cahier des charges (§10).

---

## 8. Risques techniques

| Risque | Mesure |
|---|---|
| Le plan gratuit de Supabase se met en pause | Pas de souci en développement ; plan Pro dès la production |
| Champs exacts des webhooks (pub d'origine, tarification) différents de la documentation | Enregistrer les webhooks bruts dès le début et adapter le code sur de vrais exemples |
| Flutter web plus lent au premier chargement | Acceptable pour un dashboard privé ; optimiser plus tard si besoin |
| Kanban glisser-déposer sur le web et le mobile | Tester tôt un paquet existant ; sinon composant maison |
| L'IA calcule mal un total | Le modèle ne calcule jamais : outil `compute_total` + contrôle des montants |
| Notifications push sur iOS | Nécessitent le compte Apple Developer ; commencer par Android + web |

---

## 9. Décisions à valider

| # | Proposition |
|---|---|
| T-01 | Backend **Fastify + TypeScript + Zod** sur Node.js LTS — **remplacé par NestJS (adaptateur Fastify) le 23/10**, voir [platform-core.md](platform-core.md) |
| T-02 | **Supabase** (gratuit en développement, Pro en production) |
| T-03 | File d'attente **pg-boss** dans PostgreSQL |
| T-04 | Couche IA **Vercel AI SDK** |
| T-04b | **Modèle de l'agent : `gpt-4o-mini`** (décision du 23/10/2026, sans banc d'essai M4 : validé par les tests en direct de M3) |
| T-05 | Transcription **gpt-4o-mini-transcribe**, comparée sur le jeu de test |
| T-06 | Notifications **Firebase Cloud Messaging** ; **Android + web d'abord**, iOS ensuite |
| T-07 | Hébergement : **local + tunnel** en développement, **Railway** en production |
| T-08 | Flutter : **Riverpod, go_router, supabase_flutter, freezed** |
| T-09 | Un seul dépôt : `apps/api`, `apps/app`, `supabase/`, `evals/` |
| T-10 | Regroupement des messages du client : **6 secondes** |

---

## 10. Prochaines étapes

1. Valider les décisions T-01 à T-10.
2. Initialiser le dépôt git et la structure du §5.
3. Créer le projet Supabase « dev » et le premier schéma (avec `shop_id`, RLS, Agadir 19 DH).
4. Créer l'application Meta et récupérer le numéro de test WhatsApp.
5. Rédiger le jeu de 60 à 80 scénarios (relecture par le vendeur).
6. Construire l'agent avec ses outils et le banc d'essai, puis lancer le premier benchmark des modèles.
