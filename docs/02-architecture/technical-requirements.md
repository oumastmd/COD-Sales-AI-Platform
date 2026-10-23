# Exigences Techniques

> Version 0.1 — 20 octobre 2026
> Documents liés : [architecture.md](architecture.md) · [technical-study.md](technical-study.md)

---

## 1. Outils et versions

| Outil | Version minimale | Version installée au démarrage | Usage |
|---|---|---|---|
| Node.js | 24 | 26.3.0 | Backend |
| npm | 10 | 11.16.0 | Paquets du backend |
| TypeScript | 7 | 7.0.2 | Backend |
| Flutter | 3.44 | 3.44.4 (stable) | Application web et mobile |
| Dart | 3.12 | 3.12.2 | Application |
| Supabase CLI | 2.x | 2.121.0 (via `npx`) | Migrations, environnement local |
| Moteur Docker | Docker Desktop, ou Colima + `docker` | Colima 0.10.3, Lima 2.2.1, Docker 29.9 (sans Docker Desktop) | Base Supabase locale |
| git | 2.x | 2.54.0 | Versionnement |

## 2. Dépendances du backend (`apps/api`)

| Paquet | Rôle | Statut |
|---|---|---|
| fastify | Serveur HTTP | Installé |
| zod | Validation (variables d'environnement, webhooks, API, sorties de l'IA) | Installé |
| dotenv | Chargement du `.env` | Installé |
| tsx | Lancement en développement | Installé |
| vitest | Tests | Installé |
| pg-boss | File d'attente | À ajouter |
| @supabase/supabase-js | Accès Supabase côté serveur | À ajouter |
| ai + @ai-sdk/openai | Couche IA | À ajouter |
| pino (inclus dans Fastify) | Journaux | Disponible |

## 3. Dépendances de l'application (`apps/app`)

| Paquet | Rôle | Statut |
|---|---|---|
| supabase_flutter | Authentification, données, temps réel | À ajouter |
| flutter_riverpod | État de l'application | À ajouter |
| go_router | Navigation | À ajouter |
| firebase_messaging | Notifications push | À ajouter |
| flutter_localizations / intl | Traduction (français d'abord) | À ajouter |
| freezed / json_serializable | Modèles de données | À ajouter |

Plateformes activées : **web, Android, iOS**. Identifiant : `com.codsales.cod_sales_app`.

## 4. Variables d'environnement (`apps/api/.env`)

| Variable | Obligatoire | Description |
|---|---|---|
| `NODE_ENV` | Non (défaut `development`) | Environnement |
| `PORT` | Non (défaut `3000`) | Port HTTP |
| `HOST` | Non (défaut `0.0.0.0`) | Interface d'écoute |
| `SUPABASE_URL` | Étape suivante | URL du projet Supabase |
| `SUPABASE_SERVICE_ROLE_KEY` | Étape suivante | Clé de service (serveur uniquement) |
| `DATABASE_URL` | Étape suivante | Connexion PostgreSQL (pg-boss) |
| `OPENAI_API_KEY` | Étape suivante | Clé API OpenAI |
| `WHATSAPP_ACCESS_TOKEN` | Étape suivante | Jeton de l'API Cloud |
| `WHATSAPP_PHONE_NUMBER_ID` | Étape suivante | Identifiant du numéro |
| `WHATSAPP_APP_SECRET` | Étape suivante | Vérification de la signature des webhooks |
| `WHATSAPP_VERIFY_TOKEN` | Étape suivante | Vérification de l'inscription du webhook |

Toutes les variables sont validées au démarrage (`src/config.ts`). Une variable manquante ou invalide arrête le serveur.

## 5. Règles de développement

| Domaine | Règle |
|---|---|
| Secrets | Jamais dans le code, le chat ou git ; uniquement dans `.env` (ignoré par git) ; `.env.example` sans valeur réelle |
| Langue | Code, noms de fichiers et commits en **anglais** ; documents en **français** |
| TypeScript | Mode `strict` + `noUncheckedIndexedAccess` ; modules ES (`NodeNext`) |
| Validation | Toute donnée externe (webhook, requête, réponse de l'IA) passe par un schéma Zod |
| Base de données | Uniquement par migrations SQL dans `supabase/migrations/` ; RLS sur toutes les tables ; `shop_id` sur les tables métier |
| Idempotence | Webhooks WhatsApp dédupliqués par `wamid` |
| Tests | `npm test` (backend) et `flutter test` (application) doivent passer avant chaque commit |
| Changelog | Chaque changement notable est ajouté à [CHANGELOG.md](../../CHANGELOG.md) |
| Tâches | [tasks.md](../00-project/tasks.md) mis à jour à chaque étape |

## 6. Commandes

| Action | Commande |
|---|---|
| Lancer l'API en développement | `cd apps/api && npm run dev` |
| Vérifier les types | `cd apps/api && npm run typecheck` |
| Tests backend | `cd apps/api && npm test` |
| Compiler l'API | `cd apps/api && npm run build` |
| Lancer l'application (web) | `cd apps/app && flutter run -d chrome` |
| Analyse Flutter | `cd apps/app && flutter analyze` |
| Supabase CLI | `npx supabase <commande>` |
| Base locale | `npx supabase start`, `npx supabase db reset` (migrations + données de démo), `npx supabase test db` ; détails dans [database.md](../05-database/database.md) |
| Données de démo | `node tools/db/build-seed.mjs` (écrit `supabase/seed.sql` depuis `supabase/seed-data/demo-data.json`) |

## 7. Exigences non fonctionnelles techniques

| ID | Exigence |
|---|---|
| TR-01 | Réponse 200 au webhook en moins de 1 s (traitement dans la file) |
| TR-02 | Réponse de l'agent en moins de 10 s après le regroupement (20 s pour un vocal) |
| TR-03 | Aucune perte de message : tout message reçu est enregistré avant d'être traité |
| TR-04 | Nouvelles tentatives automatiques pour les appels Meta et OpenAI (avec délai croissant) |
| TR-05 | Journaux structurés (JSON) sans données sensibles (pas de clés, numéros masqués) |
| TR-06 | Coût de chaque appel IA et de chaque message WhatsApp enregistré |
| TR-07 | Application utilisable sur un écran de téléphone (web et mobile) |
