# 08 — Banc d'essai et choix du modèle (M4)

**Contenu**

| Fichier | Rôle |
|---|---|
| [m4-evals-plan.md](m4-evals-plan.md) | Le plan détaillé de M4 : format des scénarios, catégories, seuils, modèles candidats, lanceur, notation, juge IA, étapes 0 à 10 |

**Décision (23/10) : M4 n'est pas fait.** La vendeuse garde `gpt-4o-mini`, déjà validé par les essais en direct de M3 (14 tests avec le vrai modèle, scénario de commande réussi 8 fois sur 8 après les corrections). Ce plan reste comme référence, si le choix du modèle doit être revu un jour.

**Ce qui en reste :** les 7 scénarios en direct de M3 (`npm run test:live`) servent de garde-fou : à relancer après chaque changement du prompt ou des outils.

**Pourquoi :** l'agent de M3 marche avec `gpt-4o-mini`, mais ce modèle a été choisi par défaut. M4 joue environ 70 conversations réalistes, **relues par la vendeuse**, sur plusieurs modèles, et note chaque réponse (langue, prix exacts, phrases interdites, bonne action, ton, coût, rapidité). Le modèle retenu doit réussir 100 % sur les prix et les phrases interdites. Les scénarios critiques se relancent ensuite avant chaque changement du prompt ou des outils.
