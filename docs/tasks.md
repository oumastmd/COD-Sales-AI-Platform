# Suivi des Tâches

> Mis à jour : 20 octobre 2026

## ✅ Terminé

| Date | Tâche | Résultat |
|---|---|---|
| 20/10/2026 | Cahier des charges | [project-specification.md](project-specification.md) v2.0 (28 décisions validées) |
| 20/10/2026 | Analyse concurrentielle | [competitive-analysis.md](competitive-analysis.md) (Replyk, eGrow, Yanmo, Babliy) |
| 20/10/2026 | Session de questions (grill-me) | Décisions D-01 à D-28 |
| 20/10/2026 | Estimation des coûts | Tarifs officiels Meta (Maroc) et OpenAI, ≈ 1 500 DH par mois en production |
| 20/10/2026 | Étude technique | [technical-study.md](technical-study.md) (T-01 à T-10) |
| 20/10/2026 | Architecture technique | [architecture.md](architecture.md) |
| 20/10/2026 | Exigences techniques | [technical-requirements.md](technical-requirements.md) |
| 20/10/2026 | Initialisation du dépôt git | Branche `main`, `.gitignore`, `README.md`, `CHANGELOG.md` |
| 20/10/2026 | Initialisation du backend | `apps/api` : Fastify + TypeScript + Zod, `GET /health` ; typecheck, test et build OK |
| 20/10/2026 | Initialisation de l'application | `apps/app` : Flutter (web, Android, iOS) ; `flutter analyze` OK |
| 20/10/2026 | Initialisation de Supabase | `supabase/config.toml`, dossier `migrations/` |
| 20/10/2026 | Dossier du banc d'essai | `evals/scenarios/`, `evals/runner/` |
| 20/10/2026 | Projet Supabase `cod-sales-ai-dev` | Créé (plan gratuit, Europe, RLS automatique, tables non exposées par défaut) ; URL dans `apps/api/.env` |
| 20/10/2026 | Clé OpenAI | Enregistrée dans `apps/api/.env` (ignoré par git) |
| 20/10/2026 | Clés Supabase | Clé publishable et clé secrète dans `apps/api/.env` ; API REST testée (200 avec la clé secrète) |
| 20/10/2026 | Dépôt GitHub | `origin` = `git@github.com:oumastmd/COD-Sales-AI-Platform.git` (SSH, dépôt distant vide, rien poussé) |
| 20/10/2026 | Supabase CLI relié | `supabase login` puis `supabase link` : projet `uwhbeibmodkjfjuswgbu` (Postgres 17, eu-west-1, ACTIVE_HEALTHY) |
| 20/10/2026 | MCP Supabase | Installé (`.mcp.json`, limité au projet de dev), authentifié et testé : base vide, extension `vector` disponible, 2 alertes sur `rls_auto_enable()` à corriger |
| 20/10/2026 | Fichiers pour le system design | [features-and-components.md](design/features-and-components.md) et [design-system-prompt.md](design/design-system-prompt.md) |
| 21/10/2026 | Design system « COD Agent » | Ajouté dans [`design-system/`](../design-system/) (PR #1) |
| 21/10/2026 | Prompt du prototype et de la démo | [prototype-prompt.md](design/prototype-prompt.md) |
| 20/10/2026 | Plugin Flutter officiel | `dart-flutter@dart-flutter` installé (skills + serveur MCP Dart) |

## ⏳ À faire (prochaines étapes proposées)

| # | Tâche | Dépend de |
|---|---|---|
| 0 | **Générer le prototype et la démo avec Claude Design** | Prompt prêt, design system disponible |
| 2 | Première migration : schéma (`shop_id`, RLS, Agadir 19 DH) | 1 |
| 3 | Créer l'application Meta et récupérer le numéro de test WhatsApp | Compte Meta |
| 5 | Rédiger le jeu de 60 à 80 scénarios | — |
| 6 | Webhook WhatsApp (vérification, signature, enregistrement) | 2, 3 |
| 7 | Agent IA avec outils et contrôle avant envoi | 2, 4 |
| 8 | Banc d'essai et premier benchmark des modèles | 5, 7 |
| 9 | Application Flutter : authentification, navigation, inbox | 1 |

## 🧭 Préparation côté vendeur

| Tâche | Statut |
|---|---|
| Demande du statut auto-entrepreneur | À faire |
| Vérifier l'existence d'un compte Meta Business | À faire |
| Photos réelles par variante et vidéos portées | À faire |
| Rédiger la fiche « Qualité et garantie » et les phrases interdites | À faire |
| Choisir le nom de la boutique | À faire |
| Limite de dépense OpenAI à 5 $ | À faire |
| **Remplacer la clé OpenAI** (elle a été collée dans le chat) : en créer une nouvelle sur platform.openai.com et mettre à jour `apps/api/.env` | À faire |
| **Régénérer la clé secrète Supabase** (elle a été collée dans le chat) puis mettre à jour `apps/api/.env` | À faire |
| Noter le mot de passe de la base Supabase (ou le réinitialiser dans Settings > Database) | À faire |
