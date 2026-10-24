# 10 — Validation en conditions réelles

**Contenu**

| Fichier | Rôle |
|---|---|
| [production-validation-plan.md](production-validation-plan.md) | Le plan : objectif, acteurs, préparation (graine vierge, lancement réel), procédure de chaque séance, et les vérifications écran par écran (phases A à I) |
| [phone-scenario.md](phone-scenario.md) | Le scénario à jouer depuis un téléphone sur la boutique de test connue (`tools/validation/catalog-test.sql`) : ce qu'on écrit, les faits attendus, ce qu'on vérifie dans l'application |
| [live-faults.md](live-faults.md) | Les fautes relevées pendant les essais sur le vrai WhatsApp (agent de vente et envoi), à corriger en un lot après la séance |
| [results.md](results.md) | Le journal : une ligne par vérification (OK, KO, N/A), les séances et les défauts trouvés |
| [summary.md](summary.md) | Le résumé détaillé de ce qui a été fait, testé, corrigé et poussé (étape 0 et phases A à G), et de ce qui reste |

**Ce qui a été fait (24/10) :** le plan et le journal sont écrits, la préparation (étape 0) est faite, et les phases A à G sont déroulées sur la base vierge avec des clientes simulées : 70 vérifications OK, 2 N/A, 31 défauts corrigés (voir [summary.md](summary.md)). Restent les phases H et I, les essais avec de vrais téléphones et la passe finale de tous les tests.

**Pourquoi :** jusqu'ici, l'application a été testée avec les données de démo, et WhatsApp avec un simulateur puis un seul message réel. Avant d'ouvrir à de vraies clientes, il faut vérifier que tout marche pour une boutique qui démarre **de zéro** : la vendeuse saisit son catalogue, ses villes et ses réglages, deux vrais téléphones jouent les clientes sur le numéro de test Meta, et chaque écran et chaque bouton est vérifié sur ces vraies données.
