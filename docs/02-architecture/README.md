# 02 — Choix techniques et architecture

**Contenu**

| Fichier | Rôle |
|---|---|
| [technical-study.md](technical-study.md) | L'étude : chaque technologie comparée à ses alternatives, décisions T-01 à T-10 |
| [architecture.md](architecture.md) | La vue d'ensemble : composants, qui a le droit de faire quoi, flux principaux, agent de vente |
| [technical-requirements.md](technical-requirements.md) | Les versions, paquets et outils exigés |
| [platform-core.md](platform-core.md) | **Le cœur de la plateforme** : l'agent superviseur (« le gérant »), où vit chaque partie, niveaux d'autonomie, choix T-11 à T-17 — *proposition à valider* |

**Ce qui a été fait :** l'étude et l'architecture le 20/10 (Flutter, TypeScript, Supabase, pg-boss, Vercel AI SDK, OpenAI). Le 23/10 : passage de Fastify à **NestJS** et conception de l'agent superviseur.

**Pourquoi :** choisir des outils simples, peu coûteux et fiables, et poser la règle centrale : **le serveur décide, l'IA propose**, et l'IA n'a jamais plus de droits que la vendeuse.
