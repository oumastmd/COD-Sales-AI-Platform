# Architecture Technique — Design

> Version 0.1 — 20 octobre 2026
> Basée sur les décisions T-01 à T-10 de l'[étude technique](technical-study.md), retenues au démarrage du projet.
> Documents liés : [project-specification.md](../01-product/project-specification.md) · [technical-requirements.md](technical-requirements.md)

---

## 1. Vue d'ensemble

```
Client WhatsApp
      │
      ▼
Meta WhatsApp Cloud API ──webhooks──► apps/api (NestJS)
                                          │
                     ┌────────────────────┼──────────────────────┐
                     ▼                    ▼                      ▼
              Supabase Postgres      Workers pg-boss         OpenAI (AI SDK)
              (+ pgvector, RLS)      (file d'attente)        chat · transcription · embeddings
                     │
          Realtime + lecture (RLS)
                     ▼
              apps/app (Flutter) ◄── Firebase Cloud Messaging (push)
              web · Android · iOS
```

## 2. Composants

| Composant | Dossier | Technologie | Rôle |
|---|---|---|---|
| API | `apps/api` | Node.js ≥ 24, TypeScript, NestJS (adaptateur Fastify), Zod | Webhooks WhatsApp, API REST pour l'application, cœur métier, agents (vente et superviseur). Le code est encore en Fastify : passage à NestJS au début de M2 |
| Workers | `apps/api` (même processus au départ) | pg-boss | Regroupement des messages, transcription, agent, escalades, coûts |
| Application | `apps/app` | Flutter 3.44+, Riverpod, go_router, supabase_flutter | Inbox, catalogue, villes, Kanban, escalades, réglages, bac à sable |
| Base de données | `supabase/` | PostgreSQL (Supabase) + pgvector | Données métier, file pg-boss, base de connaissances |
| Stockage | Supabase Storage | — | Photos des variantes, vidéos des produits |
| IA | `apps/api` | Vercel AI SDK + OpenAI | Modèle de chat (choisi par benchmark), transcription, embeddings |
| Notifications | — | Firebase Cloud Messaging | Escalades vers le vendeur |
| Banc d'essai | `evals/` | TypeScript | Scénarios de test et comparaison des modèles |

## 3. Responsabilités

| Qui | Peut faire | Ne peut pas faire |
|---|---|---|
| Application Flutter | Lire les données de sa boutique (RLS), écouter le temps réel, appeler l'API | Utiliser les clés Meta ou OpenAI, écrire directement les commandes ou les messages sortants |
| API | Toutes les actions qui ont un effet (envoyer, valider, appeler l'IA) | — |
| Agent IA | Appeler les outils définis par l'API | Calculer un prix ou un total, écrire directement en base, envoyer sans passer par le contrôle |

## 4. Flux principaux

### 4.1 Message entrant

1. `POST /webhooks/whatsapp` : vérification de la signature `X-Hub-Signature-256`, réponse 200 immédiate.
2. Enregistrement du payload brut et du message (unicité sur `wamid`).
3. Tâche `debounce-conversation` (environ 6 s, une seule tâche par conversation).
4. Tâche `transcribe` si le message est un vocal.
5. Tâche `agent-turn` : contexte → modèle + outils → contrôle avant envoi → envoi → journal `AiRun`.

### 4.2 Statut d'un message sortant

Webhook de statut → mise à jour du message (envoyé, livré, lu, échec) et enregistrement de l'objet `pricing` (exigence F-COST-01).

### 4.3 Escalade

`escalate()` → message d'attente au client → push FCM (ou mise en attente pendant les horaires calmes) → tâche différée `escalation-fallback` (15 min) → réponse du vendeur via `POST /escalations/:id/answer` → reformulation et envoi au client → option « retenir pour tous » → `KnowledgeEntry`.

### 4.4 Commande

Brouillon (`upsert_order_draft`) → récapitulatif généré par le serveur → « oui » du client → statut **À valider** → validation par le vendeur (`POST /orders/:id/validate`) → statut **Confirmée** → message de confirmation au client.

## 5. Données

- Toutes les tables métier ont `shop_id` (référence `shops.id`) ; une ligne enfant désigne son parent par une clé composée `(id, shop_id)`, donc jamais vers une autre boutique.
- RLS activé partout : un utilisateur ne voit que les lignes des boutiques dont il est membre. L'application lit et ne modifie que la configuration, colonne par colonne ; les actions passent par l'API (`service_role`).
- Migrations SQL versionnées dans `supabase/migrations/` (8 migrations, 27 tables). Le schéma, la sécurité, les données de démo et la façon de les passer sur Supabase sont décrits dans [database.md](../05-database/database.md).
- Le modèle suit le cahier des charges (§11), complété par ce que l'application affiche et ce que le backend et l'IA demanderont (messages de tout type, brouillon de commande, journal de l'IA, cumuls par jour).

## 6. Agent IA

- **Prompt en deux parties** : une partie fixe mise en cache (instructions, ton, fiche qualité, catalogue, villes, offres) et une partie variable (connaissances trouvées, résumé de la conversation, derniers messages, commande en cours).
- **Outils** : `check_stock`, `get_delivery_fee`, `compute_total`, `send_media`, `upsert_order_draft`, `request_confirmation`, `confirm_order`, `escalate`, `handoff_to_human`.
- **Contrôle avant envoi** : phrases interdites, montants identiques aux valeurs calculées par le serveur, langue du client. En cas d'échec : une nouvelle tentative, puis une escalade.
- **Fournisseur interchangeable** : le modèle est un paramètre de configuration.
- **Agent superviseur** (« le gérant ») : pilote les commandes, le stock, la livraison et les coûts, et conseille la vendeuse, dans les limites d'autonomie qu'elle règle. Conception : [platform-core.md](platform-core.md) (proposition à valider).

## 7. Environnements

| | Local | Production |
|---|---|---|
| API | `npm run dev` + tunnel pour les webhooks | Railway |
| Base | Supabase **local** (Docker, `supabase start`) puis projet « dev » (gratuit) | Projet Supabase « prod » (Pro) |
| WhatsApp | Numéro de test Meta | Numéro dédié, entreprise vérifiée |
| Application | `flutter run` (Chrome, Android) | Web statique + APK Android (iOS plus tard) |

## 8. Points à compléter

- ~~Schéma SQL détaillé~~ : fait, voir [database.md](../05-database/database.md).
- Contrat de l'API REST (routes et formats).
- Format des scénarios du banc d'essai.
