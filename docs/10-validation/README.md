# 10 — Validation en conditions réelles

**Contenu**

| Fichier | Rôle |
|---|---|
| [production-validation-plan.md](production-validation-plan.md) | Le plan : objectif, acteurs, préparation (graine vierge, lancement réel), procédure de chaque séance, et les vérifications écran par écran (phases A à I) |
| [results.md](results.md) | Le journal : une ligne par vérification (OK, KO, N/A), les séances et les défauts trouvés |

**Ce qui a été fait (24/10) :** le plan et le journal sont écrits, la branche `feat/production-validation` est créée. La préparation (étape 0) et les séances restent à faire.

**Pourquoi :** jusqu'ici, l'application a été testée avec les données de démo, et WhatsApp avec un simulateur puis un seul message réel. Avant d'ouvrir à de vraies clientes, il faut vérifier que tout marche pour une boutique qui démarre **de zéro** : la vendeuse saisit son catalogue, ses villes et ses réglages, deux vrais téléphones jouent les clientes sur le numéro de test Meta, et chaque écran et chaque bouton est vérifié sur ces vraies données.
