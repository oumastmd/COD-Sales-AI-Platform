# 06 — Backend (M2)

**Contenu**

| Fichier | Rôle |
|---|---|
| [m2-backend-plan.md](m2-backend-plan.md) | Le plan détaillé de M2 : objectif, choix techniques, organisation du code, tables à ajouter, étapes 0 à 9 avec leurs tâches et leurs critères de fin |

**Ce qui a été fait (23/10) :** étapes 0 à 8 (socle NestJS, base, fondations du Patron, file pg-boss, webhook, messages entrants, médias, envoi, statuts et coût), testées avec le simulateur Meta et fusionnées dans `develop` et `main`. **L'étape 9** (essai avec un vrai numéro) est reportée : voir [pending-log.md](../00-project/pending-log.md).

**Pourquoi :** M2 pose deux bases à la fois : le backend WhatsApp (aucun message perdu, aucun traité deux fois, coût réel enregistré) et les fondations du Patron (cœur métier, machine à états des commandes, événements, journal des actions). Tout se teste d'abord en local avec un simulateur, sans compte Meta.
