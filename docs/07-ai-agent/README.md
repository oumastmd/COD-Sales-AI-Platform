# 07 — Agent de vente IA (M3)

**Contenu**

| Fichier | Rôle |
|---|---|
| [m3-ai-agent-plan.md](m3-ai-agent-plan.md) | Le plan détaillé de M3 : objectif, choix techniques, organisation du code, tables à ajouter, étapes 0 à 9 avec leurs tâches et leurs critères de fin |

**Ce qui a été fait (23/10) :** le plan est écrit, la branche `feat/m3-ai-agent` est créée. **Le développement n'a pas commencé** : il attend le feu vert de la vendeuse.

**Pourquoi :** c'est le cœur visible du produit. L'agent répond aux clientes dans leur langue, ne calcule jamais lui-même un prix (les outils du serveur le font et un contrôle vérifie chaque montant avant l'envoi), dit « je vérifie » quand il ne sait pas, et prend la commande jusqu'à « À valider ». Le Patron commence à observer et à proposer, sans agir seul. Tout se teste avec un faux modèle et le simulateur Meta ; le vrai modèle n'est appelé qu'à la main.
