# COD Sales AI Platform

AI sales agent and order management platform for cash-on-delivery e-commerce in Morocco (WhatsApp first).

## Structure

```
apps/api/      TypeScript backend (Fastify today, NestJS from M2)
apps/app/      Flutter app (web, Android, iOS)
supabase/      Supabase config, SQL migrations, demo seed, database tests
tools/         Local tools (prototype viewer, database seed builder)
evals/         Agent test scenarios and benchmark runner
design-system/ Design system v1.0: brand book, tokens, components, screens
prototype/     Interactive demo prototype (Claude Design canvas): mobile + desktop
docs/          Project docs (FR), one folder per step
```

## Requirements

- Node.js >= 24
- Flutter 3.44+ (Dart 3.12+)
- Supabase CLI (`npx supabase`) and a Docker engine (Docker Desktop, or Colima) for the local database

## Getting started

```bash
# Backend
cd apps/api
cp .env.example .env
npm install
npm run dev        # http://localhost:3000/health

# Flutter app
cd apps/app
flutter pub get
flutter run -d chrome
```

### The app on your own data (live mode)

The app has two data sources: `demo` (default, simulated data, no connection: what the tests and the guided demo use) and
`live` (the seller's real account on Supabase and the API). With the local stack running (`npx supabase start`,
`npx supabase db reset`):

```bash
# 1. The API with the real OpenAI test model and a fake WhatsApp (needs `npm run build` once)
cd apps/api && npm run build && npm run local

# 2. The app, signed in as the demo seller (salma@boutique.ma / motdepasse)
cd apps/app && flutter run -d chrome --dart-define=DATA_SOURCE=live

# 3. A customer writes (same secret as `npm run local`): it appears live in « Conversations » and the AI answers
cd apps/api && WHATSAPP_APP_SECRET=local-secret npm run sim -- text "Salam, bch7al l'bague soleil ?"
```

`SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` and `API_URL` can be given with `--dart-define` (the defaults are the local stack).
The app never holds a secret key. Then `npx supabase db reset` to start again from the demo data.

## Branches

- `main` — stable versions only (merged from `develop` when a milestone is done and validated, then tagged)
- `develop` — ongoing development; step branches (`feat/<milestone>-<topic>`) start from and are merged back into it directly (no pull requests: commit and push directly)
- Details: [development plan](docs/00-project/development-plan.md#51-git)

## Docs

All docs are in French, one folder per project step: see [docs/README.md](docs/README.md).

- [00-project](docs/00-project/): development plan, [tasks](docs/00-project/tasks.md), progress summary
- [01-product](docs/01-product/): specification, competitive analysis
- [02-architecture](docs/02-architecture/): technical study, architecture, requirements, [platform core (supervisor agent)](docs/02-architecture/platform-core.md)
- [03-design](docs/03-design/): design system and prototype briefs
- [04-flutter-app](docs/04-flutter-app/): prototype to Flutter migration
- [05-database](docs/05-database/): schema, security, local database
- [06-backend](docs/06-backend/): [M2 backend plan](docs/06-backend/m2-backend-plan.md) (WhatsApp + platform core foundations)
- [07-ai-agent](docs/07-ai-agent/): [M3 AI sales agent plan](docs/07-ai-agent/m3-ai-agent-plan.md)
- [08-evals](docs/08-evals/): [M4 evaluation bench plan](docs/08-evals/m4-evals-plan.md) (not done: gpt-4o-mini kept)
- [09-app-connect](docs/09-app-connect/): [plan to connect the app to Supabase and the API](docs/09-app-connect/m5-app-connect-plan.md)
- [Design system v1.0](design-system/) and [interactive prototype](prototype/)
- [Changelog](CHANGELOG.md)
