# Changelog

All notable changes to this project are documented here.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added
- 2026-10-20 — Project docs (FR): specification v2.0, competitive analysis, technical study, architecture design, technical requirements, task list.
- 2026-10-20 — Git repository and monorepo structure (`apps/`, `supabase/`, `evals/`, `docs/`).
- 2026-10-20 — `apps/api`: TypeScript backend skeleton (Fastify 5, Zod env validation, `GET /health`, Vitest test).
- 2026-10-20 — `apps/app`: Flutter app (web, Android, iOS), empty template.
- 2026-10-20 — `supabase/`: Supabase CLI config and empty migrations folder.
- 2026-10-20 — `.gitignore`, `apps/api/.env.example`, `README.md`.
- 2026-10-20 — Supabase dev project `cod-sales-ai-dev` created (Europe, free plan, automatic RLS on, new tables not auto-exposed).
- 2026-10-20 — Official Flutter plugin `dart-flutter` installed for Claude Code (skills and Dart MCP server).
- 2026-10-20 — Git remote `origin` set to the GitHub repository (SSH); Supabase CLI linked to `cod-sales-ai-dev`.
- 2026-10-20 — Supabase MCP server added (`.mcp.json`, scoped to the dev project).
- 2026-10-20 — `docs/design/`: features/screens/components file and Claude Design prompt for the design system.
- 2026-10-21 — `design-system/`: design system v1.0 « COD Agent » — logo (3 routes, chosen « bague-bulle » with all variants), light/dark colors with verified contrast, 12 order statuses, typography (Instrument Sans, Newsreader, IBM Plex Sans Arabic, Noto Naskh Arabic; OFL font files), grid/spacing/radii/shadows, 73 custom icons, 6 illustrations, motion, 46 components with all states, 11 key screens mobile + desktop and one RTL screen, usage principles, token exports (`cod-tokens.css`, DTCG `cod-tokens.json`, Flutter `cod_theme.dart`).
- 2026-10-21 — `docs/design/prototype-prompt.md`: Claude Design prompt for the interactive prototype and guided demo.
- 2026-10-21 — `prototype/`: interactive demo prototype « COD Agent » (Claude Design canvas) — mobile and desktop, 24 linked screens, simulated data (8 jewels, 25 customers, 30 orders on 12 statuses, 30 days of costs), guided 3-min demo, light/dark themes, Arabic RTL toggle, navigation map, 13 new components documented.
- 2026-10-21 — `prototype/` tested locally (mobile and desktop flows, dark theme, Arabic RTL, quiet hours, guided demo); review fixes verified: two-pane order validation on desktop, neutral complaint reply, RTL number order, 7-column Kanban, smaller demo bar.
- 2026-10-21 — `prototype/` merged into `main`; `main` pushed to GitHub.
- 2026-10-21 — `docs/development-plan.md`: technical roadmap (milestones M1–M8, working method, checks, risks, MVP definition).
- 2026-10-21 — `CLAUDE.md`: entry points for the agent and the official Flutter hot-reload rule.
- 2026-10-21 — `tools/prototype-viewer/`: local runtime replacing the Claude Design canvas (`support.js`), 127.0.0.1-only server, Playwright tests (render, 17 desktop screens, 11 flows, guided demo).
- 2026-10-21 — M5 step 0 (`apps/app`): flutter_riverpod, go_router, flutter_svg, intl, flutter_localizations; `MaterialApp.router` on an empty page; `cod_theme.dart` copied unchanged; design-system icons, logos and illustrations; fonts converted to static TTF with OFL licenses; French ARB (Arabic partial); web title and manifest; `MIGRATION_NOTES.md`.
- 2026-10-21 — M5 step 1 (`apps/app`): base components in `lib/ui/components/` (button, text field, chip, tag, badge, card, list, avatar, segmented control, switch, sheet, toast with controller, banner, skeleton, empty/error states, spinner, icons, logo, illustrations), extra tokens in `lib/theme/cod_tokens.dart`, internal gallery at `/galerie` (light and dark), widget tests.
- 2026-10-21 — M5 step 2 (`apps/app`): data models, 11 repository interfaces exposing streams, in-memory `MockStore` with mock repositories injected by Riverpod, fixed clock (21/10/2026 21:42), faithful port of the prototype data and of `rnd`, simulated actions, number and time formats; `tools/prototype-viewer/export-data.mjs` exports the prototype state and a parity test compares it value by value.
- 2026-10-21 — M5 step 3 (`apps/app`): navigation shell — 24 addresses with `go_router`, desktop sidebar (268 px, 76 px rail on orders) and mobile bottom bar with badges computed from the data, « Plus » screen, global banners (AI paused, quiet hours, offline), AI pause flow, theme / Arabic RTL / simulated night switches, empty screens with titles; sheet close button and toast underline fixed.
- 2026-10-21 — M5 step 4a (`apps/app`): home screen — greeting, AI pulse card with pause, to-do queue, oldest question, recent activity, figures of the day with trend lines, cost gauge, shortcuts; new small components (pill, icon avatar, section header, sparkline, gauge, auto-direction text); extra icons the prototype draws itself.
- 2026-10-21 — M5 step 4b (`apps/app`): conversations — searchable list with 7 filters, mode pills, ad and order tags; conversation with ad context, cost ticket, text with translation, voice note with transcription, photo, order recap, system lines, « why this answer » trail, typing indicator, footer by who answers; two panes on desktop, two screens on mobile; list loading / empty / error states.
- 2026-10-22 — M5 step 4c (`apps/app`): « Questions de l’IA » — queue with stacked cards, customer quote with translation, blocked-reply banner, inline city addition (fee and delay), suggestions, reply preview, remember-for-all or particular case; sending writes into the conversation, the learned answers and the delivery table.
- 2026-10-22 — M5 step 4d (`apps/app`): « Validation » — one order at a time (oldest first, postponed ones last) with stacked cards behind, checks (phone, known city and delivery, first order, address), items and total, the conversation beside the card on desktop; validating flies the card away, sends the confirmation into the conversation and offers a 5-second undo; « Plus tard », cancel order, all-done state.
- 2026-10-22 — M5 step 4e (`apps/app`): « Commandes » — tabs (« Bloquées » and the 12 statuses) with counts; mobile card list with progress rail, ad and stuck tags and a « next status » button; desktop board with 7 columns and drag and drop (« Exceptions » asks the status); « N commandes à valider » banner; « Nouvelle commande » and « Changer le statut » sheets; gold ring on the card that just changed; 76 px sidebar rail with the prototype's logo.
- 2026-10-22 — M5 step 5a (`apps/app`): « Catalogue » and « Fiche bijou » — filters with counts, 2/4-column grid, stock and photo alerts, packs link; jewel page with a picture per finish, name, type, price, description, alternative names, selling points, variants with stock stepper and « Ajouter la photo », saved at once. The prototype's own icon glyphs replace 11 of the design system's, and the expanded sidebar headers are 42 px high as in the prototype.
- 2026-10-22 — M5 steps 5b and 5c (`apps/app`): « Packs et offres » — parures with price against the sum of their jewels, offers with state and switch, « Créer une parure » and « Créer une offre » sheets; « Villes et livraison » — customer request on top, spellings, fee edited in place, delay, served switch, « Ajouter une ville » sheet. Segmented controls start-align their labels like the prototype's.
- 2026-10-22 — M5 step 5d (`apps/app`): « Réglages de l’IA » — pause card, shop name, tone, emojis, parcel opening, quiet hours with hour lists, WhatsApp fallback delay, push notifications, links to rules, learned answers and sandbox; every change is saved at once. List rows now draw their own rule inside their 56 px, as in the prototype.

### Changed
- 2026-10-21 — `docs/tasks.md` restructured around the milestones of the development plan.
- 2026-10-21 — Git workflow: `main` = stable versions, `develop` = development (created from `main`); step branches start from `develop`. Documented in `docs/development-plan.md` and `README.md`.
