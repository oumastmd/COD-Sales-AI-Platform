# 08 — Banc d'essai et choix du modèle (M4)

**Contenu**

| Fichier | Rôle |
|---|---|
| [m4-evals-plan.md](m4-evals-plan.md) | Le plan détaillé de M4 : format des scénarios, catégories, seuils, modèles candidats, lanceur, notation, juge IA, étapes 0 à 10 |

**Ce qui a été fait (23/10) :** le plan est écrit, la branche `feat/m4-evals` est créée. **Le développement n'a pas commencé** : il attend le feu vert de la vendeuse.

**Pourquoi :** l'agent de M3 marche avec `gpt-4o-mini`, mais ce modèle a été choisi par défaut. M4 joue environ 70 conversations réalistes, **relues par la vendeuse**, sur plusieurs modèles, et note chaque réponse (langue, prix exacts, phrases interdites, bonne action, ton, coût, rapidité). Le modèle retenu doit réussir 100 % sur les prix et les phrases interdites. Les scénarios critiques se relancent ensuite avant chaque changement du prompt ou des outils.
