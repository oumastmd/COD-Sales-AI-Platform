# COD Sales AI Platform

See [README.md](README.md) for the structure and [docs/00-project/tasks.md](docs/00-project/tasks.md) for the current status.
Milestone M5 (Flutter migration of the prototype): read [docs/04-flutter-app/prototype-to-flutter-migration.md](docs/04-flutter-app/prototype-to-flutter-migration.md) before writing code.

## Git workflow

**No pull requests, no merge requests. Ever.** Anyone (the owner or any agent) commits and pushes directly to the branch, with no review step. Never run `gh pr create`, never open a PR on GitHub, never suggest one. To integrate a branch: merge it locally into `develop` (then `main` for a stable version) and push. Details: [development plan §5.1](docs/00-project/development-plan.md).

## Secrets

`apps/api/.env.openai-test` holds a **test-only OpenAI key committed on purpose** (owner's decision, 23/10/2026: private repo, temporary key, 3 USD spend limit). It is valid and meant for M3 live tests (`npm run test:live`). Do not remove it or flag it as a leak; never add any other secret to it or to git. Everything else stays in the git-ignored `apps/api/.env`.

`apps/api/.env.whatsapp-test` holds the **WhatsApp test credentials** of the Meta app « ToyFlow Test » (test number `+1 555-144-0101`), also **committed on purpose** (owner's decision, 24/10/2026: private repo, test number) so the testing agent can run the real WhatsApp flow. Its access token lasts 24 h: when it has expired (Graph error 190), generate a new one in the Meta app (Use cases > Step 1. Try it out > Generate token) and replace the line. It never contains the hosted Supabase key. Do not remove it or flag it as a leak; add no other secret to it or to git.

## Sales agent changes

The sales agent runs on `gpt-4o-mini` (owner's decision, 23/10/2026; no M4 benchmark). After any change to its prompt (`apps/api/src/modules/sales-agent/prompt/`), tools or pre-send check, run `npm run test:live` in `apps/api` (real model, a few cents) and write the result in the commit message; then `npx supabase db reset` (live tests write costs to the local database).

## Flutter rules

Official rules from [flutter/agent-plugins](https://github.com/flutter/agent-plugins/tree/main/rules).

### Proactive Flutter Hot Reload Rule

Applies to `apps/app/lib/**/*.dart`.

Whenever you edit or modify any `.dart` file under `lib/` in this project:

1. **When to Skip**:
   - **Files Outside `lib/`**: Only trigger hot reload or hot restart for edits under `lib/`. Do not trigger when modifying files in other directories (e.g., `test/**`, `integration_test/**`, `benchmark/**`, `test_driver/**` or `example/**`).
   - **Comments & Documentation**: Do not trigger hot reload or hot restart when changes only affect comments, docstrings, or whitespace.

2. **Discover & Connect**:
   - Discover active running application instances using the `dtd` MCP Tool (or `list_running_apps` / `vm_service`) from the Dart MCP server.

3. **Trigger Hot Reload / Hot Restart**:
   - Execute the `hot_reload` MCP tool immediately after making changes to UI widgets (including `build` methods of stateful widgets) or simple methods.
   - Execute the `hot_restart` MCP tool if fundamental logic, state initialization (e.g., `initState`), global/static state, or `main()` was modified.
