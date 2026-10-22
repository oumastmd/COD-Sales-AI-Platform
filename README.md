# COD Sales AI Platform

AI sales agent and order management platform for cash-on-delivery e-commerce in Morocco (WhatsApp first).

## Structure

```
apps/api/      TypeScript backend (Fastify)
apps/app/      Flutter app (web, Android, iOS)
supabase/      Supabase config, SQL migrations, demo seed, database tests
tools/         Local tools (prototype viewer, database seed builder)
evals/         Agent test scenarios and benchmark runner
design-system/ Design system v1.0: brand book, tokens, components, screens
prototype/     Interactive demo prototype (Claude Design canvas): mobile + desktop
docs/          Specification, analyses, architecture, tasks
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

## Branches

- `main` — stable versions only (merged from `develop` when a milestone is done and validated, then tagged)
- `develop` — ongoing development; step branches (`feat/<milestone>-<topic>`) start from and are merged back into it directly (no pull requests: commit and push directly)
- Details: [development plan](docs/development-plan.md#51-git)

## Docs

- [Project specification](docs/project-specification.md) (FR)
- [Competitive analysis](docs/competitive-analysis.md) (FR)
- [Technical study](docs/technical-study.md) (FR)
- [Architecture](docs/architecture.md) (FR)
- [Technical requirements](docs/technical-requirements.md) (FR)
- [Development plan](docs/development-plan.md) (FR)
- [Database](docs/database.md) (FR): schema, security, local use, demo data, moving to Supabase
- [Design system inputs](docs/design/) (FR): prompt and features/components
- [Design system v1.0](design-system/) (FR): brand book, tokens (CSS / JSON / Flutter), components, key screens
- [Interactive prototype](prototype/) (FR): all screens, simulated data, 3-min guided demo
- [Tasks](docs/tasks.md) (FR)
- [Changelog](CHANGELOG.md)
