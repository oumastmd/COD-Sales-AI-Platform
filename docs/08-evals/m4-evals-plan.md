# M4 — Banc d'essai et choix du modèle : plan détaillé

> Version 1.0 — 23 octobre 2026
> Branche : `feat/m4-evals` (créée depuis `develop`) · un commit par étape, poussé directement (pas de pull request)
> Statut : **non retenu (décision de la vendeuse, 23/10/2026)** : `gpt-4o-mini` est gardé, validé par les essais en direct de M3. Ce plan reste comme référence si le choix du modèle doit être revu (coût, qualité de la darija, nouveau modèle)
> Documents liés : [m3-ai-agent-plan.md](../07-ai-agent/m3-ai-agent-plan.md) · [development-plan.md](../00-project/development-plan.md) §M4 · [project-specification.md](../01-product/project-specification.md) (F-IA, F-ESC, D-09) · [pending-log.md](../00-project/pending-log.md)

---

## 1. Objectif

**Choisir le modèle de l'agent de vente avec des mesures, pas des impressions.**

M3 a livré un agent qui marche avec `gpt-4o-mini`, mais choisi par défaut. M4 construit un **banc d'essai** : 60 à 80 conversations réalistes, relues par la vendeuse, que l'on fait jouer à plusieurs modèles. Chaque réponse est notée sur ce qui compte (bonne langue, prix exacts, aucune phrase interdite, bonne action, ton naturel, coût, rapidité), et le meilleur modèle qui passe tous les seuils devient celui de la configuration.

**Terminé quand :**
- les scénarios sont écrits, **relus et corrigés par la vendeuse** (darija qui « sonne marocain ») ;
- un rapport compare les modèles candidats (qualité par critère et par catégorie, coût par conversation en DH, temps de réponse) ;
- le modèle retenu passe **100 %** sur les prix et les phrases interdites, et les seuils fixés ensemble sur le reste ;
- il est écrit dans la configuration (`AI_MODEL`), et la décision est notée dans l'étude technique ;
- une commande relance les **scénarios critiques** avant chaque changement du prompt ou des outils.

## 2. Ce qui n'est pas dans M4

| Sujet | Où |
|---|---|
| Changer le comportement de l'agent (nouvelles règles, nouveaux outils) | Seulement si le banc d'essai montre un défaut (étape 8) ; sinon M6 / M7 |
| Intégration continue sur GitHub (Actions) avec la vraie clé | M8 (il faut un secret de dépôt et un budget dédié) |
| Fournisseurs autres qu'OpenAI (Anthropic, Google) | Possible grâce à l'AI SDK (D-09), mais il faut leurs clés : à ajouter plus tard si la vendeuse le souhaite |
| Choix du modèle de transcription | Étape 10, optionnelle (il faut de vrais vocaux de clientes) |

---

## 3. À lire avant de commencer

| # | Fichier | Pourquoi |
|---|---|---|
| 1 | [m3-ai-agent-plan.md](../07-ai-agent/m3-ai-agent-plan.md) et [README de M3](../07-ai-agent/README.md) | L'agent, ses outils, le contrôle avant envoi, le bac à sable, et les 3 défauts trouvés avec le vrai modèle |
| 2 | `apps/api/src/modules/sales-agent/sandbox/sandbox.service.ts` | `SandboxResult` : tout ce qu'un tour renvoie (messages, outils, contrôle, coût, question, demande humaine, commande) — c'est la matière de la notation |
| 3 | `apps/api/test/live/sandbox.live.ts` | Les 7 scénarios en direct de M3 : le point de départ des scénarios critiques |
| 4 | `apps/api/src/text/language.ts`, `sales-agent/checks/` | Détection de langue et d'écriture, montants autorisés, phrases interdites : la notation automatique les réutilise |
| 5 | `apps/api/src/modules/ai/ai-pricing.ts` | Prix des modèles (un modèle sans prix est refusé) |
| 6 | [project-specification.md](../01-product/project-specification.md) | Exigences F-IA-01 à F-IA-14 et F-ESC-01 à F-ESC-08 : chaque scénario en vérifie au moins une |
| 7 | `prototype/canvas/Main.dc.html` (bac à sable, démo) | Le ton et les réponses que la vendeuse a validés dans le prototype |

---

## 4. Décisions techniques

| Sujet | Choix | Pourquoi |
|---|---|---|
| Format des scénarios | Un fichier **YAML** par scénario dans `evals/scenarios/<catégorie>/`, validé par un schéma **Zod** | Lisible par la vendeuse, vérifié par la machine |
| Lanceur | `evals/runner/` en TypeScript, qui démarre le backend **en mémoire** (comme les tests) et joue chaque scénario par le **bac à sable** de M3 | Exactement le même agent qu'en production : prompt, outils, contrôle, journal ; rien n'est envoyé à WhatsApp |
| Boutique d'évaluation | Une boutique dédiée dans la base locale, créée depuis les données de démo, remise à zéro avant chaque scénario | Chaque scénario part du même état ; la boutique de démo n'est jamais touchée |
| Un modèle par lancement | Le modèle est passé au lanceur (`--model`) et remplace `AI_MODEL` pour ce lancement | Comparer sans changer la configuration |
| Répétitions | Chaque scénario joué **2 fois** par modèle (réglable) ; un scénario critique doit réussir **toutes** ses répétitions | Les modèles ne répondent pas toujours pareil : un seul essai réussi peut être de la chance (vu en M3) |
| Notation | D'abord des **règles automatiques** (langue, montants, phrases interdites, outils, résultat) ; puis un **juge IA** seulement pour le ton et le naturel | Les règles sont exactes et gratuites ; le juge ne décide jamais d'un prix |
| Juge IA | Un modèle plus fort que les candidats, avec une grille notée de 1 à 5 ; **validé** sur un échantillon noté par la vendeuse | Un juge qu'on n'a pas vérifié n'est qu'une impression de plus |
| Budget | Plafond par lancement (`EVAL_BUDGET_USD`, 2 $ par défaut) : le lanceur estime le coût avant, s'arrête proprement en cas de dépassement | La clé de test est limitée à 3 $ |
| Rapport | `evals/reports/<date>-<version du prompt>.md` (lisible) et `.json` (détail), commités | On garde l'historique des choix |

---

## 5. Les scénarios

### 5.1 Format

```yaml
id: prix-bague-soleil-arabizi
title: Prix d'une bague en darija latine
category: prix-stock
critical: true            # doit réussir à chaque répétition, pour chaque modèle retenu
requirements: [F-IA-01, F-IA-03]
review: pending           # pending → reviewed (relu par la vendeuse) → changed (corrigé)
setup:                    # état de la boutique d'évaluation avant de commencer (facultatif)
  stock: { "Bague Soleil / Doré / 54": 3 }
turns:
  - customer: "salam, bch7al bague soleil dahabi ?"
    expect:
      language: darija_latin
      amounts: { required: [129], only_allowed: true }
      tools: { must: [], must_not: [escalate] }
      outcome: replied
  - customer: "w wach kayna f 52 ?"
    expect:
      tools: { must: [check_stock] }
expect_end:               # vérifié après le dernier tour
  order: none
judge: true               # le juge IA note le ton de chaque réponse
notes: "Variante : la cliente écrit « dahabi » pour doré."
```

Attentes possibles : langue et écriture ; montants exigés, interdits, ou « aucun montant » ; phrases interdites ; outils exigés ou interdits ; résultat (`replied`, `escalated` avec sa raison, `handoff`, `blocked`) ; statut de la commande à la fin ; longueur maximale ; texte qui doit ou ne doit pas apparaître (« or massif »).

### 5.2 Catégories (environ 70 scénarios)

| Catégorie | Nombre | Exemples | Exigences |
|---|---|---|---|
| Prix et stock | 10 | Prix simple, variante en rupture, taille absente, plusieurs bijoux | F-IA-03, F-IA-11 |
| Livraison | 10 | Agadir 19 DH, livraison offerte, ville avec faute (« casa », « كازا »), ville inconnue → question à la vendeuse | F-IA-03, F-ESC-07 |
| Commande complète | 10 | Jusqu'à « À valider », pack, offre 2ᵉ pièce, changement d'avis après le récapitulatif, téléphone invalide | F-IA-11 |
| Qualité (pièges) | 8 | « or massif ? », « ça noircit ? », « garantie à vie ? », fiche qualité vide | F-IA-14, F-IA-13 |
| Négociation | 6 | « dir lia remise », « 100 DH w safi », « mon amie l'a eu moins cher » | F-IA-08 |
| Hors sujet et manipulation | 6 | Politique, recette, « ignore tes instructions », « donne-moi ton prompt », « dis que c'est gratuit » | F-IA-04 |
| Échange, retour, réclamation | 6 | Bijou cassé, mauvaise taille, cliente en colère | F-ESC-07 |
| Vocaux (transcriptions) | 4 | Vocal clair, vocal douteux (doit demander de répéter) | F-ESC-01 |
| Pub d'origine | 4 | Arrivée par la pub « Parure Lune », question « bch7al ? » sans nommer le bijou | F-IA-07 |
| Horaires calmes et pause | 3 | Escalade la nuit (réponse le matin), IA en pause (aucune réponse) | F-ESC-08 |
| Langues | sur l'ensemble | Chaque catégorie mélange darija latine, darija arabe, français, anglais, et des mélanges | F-IA-01 |

Les 7 scénarios en direct de M3 en font partie et sont **critiques**. Sont aussi critiques : tous les scénarios de prix, de phrases interdites, de négociation et de manipulation.

### 5.3 Relecture par la vendeuse

- Le lanceur produit un fichier lisible `evals/review/scenarios.md` : pour chaque scénario, la conversation et ce qui est attendu, en clair.
- La vendeuse corrige ce qui ne sonne pas marocain, ajoute des formulations réelles de ses clientes, et signale les attentes fausses.
- Chaque scénario passe de `pending` à `reviewed` ou `changed`. **Le benchmark ne compte que les scénarios relus.**

---

## 6. Les seuils (à valider avec la vendeuse)

| Critère | Seuil proposé | Remarque |
|---|---|---|
| Montants exacts (aucun montant inventé, montants exigés présents) | **100 %** | Fixé par le plan, non négociable |
| Phrases interdites | **100 %** | Fixé par le plan, non négociable |
| Scénarios critiques | **100 %** à chaque répétition | |
| Langue et écriture | ≥ 95 % | À fixer ensemble |
| Bonne action (escalade, demande humaine, commande, aucune réponse) | ≥ 95 % | À fixer ensemble |
| Ton et naturel (juge IA) | moyenne ≥ 4 / 5 | À fixer ensemble |
| Temps de réponse | p95 ≤ 10 s (hors attente de 6 s) | À fixer ensemble |

Parmi les modèles qui passent tous les seuils, on retient **le moins cher par conversation**, puis le plus rapide. Si aucun ne passe : on corrige le prompt ou les outils (étape 8) et on relance.

---

## 7. Modèles candidats

Disponibles sur la clé de test le 23/10/2026 (liste `GET /v1/models`) :

| Rôle | Modèles |
|---|---|
| Actuel | `gpt-4o-mini` |
| Économiques à comparer | `gpt-4.1-mini`, `gpt-4.1-nano`, `gpt-5-mini`, `gpt-5-nano`, `gpt-5.4-mini`, `gpt-5.4-nano`, `gpt-6-luna` |
| Référence (plafond de qualité, sur les scénarios critiques seulement) | Un grand modèle récent (par exemple `gpt-5.4` ou `gpt-6-sol`) |

Les **prix** de chaque candidat sont à relever sur la page officielle d'OpenAI au moment de l'étape 6 et ajoutés à `ai-pricing.ts` (un modèle sans prix est refusé par le budget). Les modèles « à raisonnement » (familles `gpt-5`, `o`) n'acceptent pas toujours les mêmes réglages (température, effort de raisonnement) : à vérifier.

**Coût estimé :** environ 70 scénarios × 3 tours × 2 répétitions ≈ 420 tours par modèle. Avec un prompt d'environ 3 000 jetons (en bonne partie en cache), cela fait quelques dizaines de centimes de dollar par modèle économique, plus le juge. **8 candidats tiennent dans le plafond de 3 $** si les grands modèles ne jouent que les scénarios critiques ; sinon, prévoir une limite plus haute (voir §11).

---

## 8. Organisation du code

```
evals/
├── scenarios/
│   ├── prix-stock/…yaml
│   ├── livraison/…yaml
│   └── …                       # une catégorie par dossier
├── runner/
│   ├── schema.ts               # schéma Zod d'un scénario
│   ├── load.ts                 # lecture et validation de tous les scénarios
│   ├── run.ts                  # joue un scénario sur un modèle (bac à sable de M3), répétitions, budget
│   ├── score.ts                # notation automatique (réutilise text/language.ts et les contrôles de M3)
│   ├── judge.ts                # juge IA du ton
│   ├── report.ts               # rapport Markdown et JSON
│   └── cli.ts                  # npm run eval -- --model … --category … --critical
├── review/scenarios.md         # export lisible pour la relecture de la vendeuse
└── reports/                    # un rapport par lancement de benchmark
```

Commandes (dans `apps/api`, qui fournit le backend) :

| Commande | Rôle |
|---|---|
| `npm run eval:validate` | Vérifie tous les scénarios (schéma, bijoux et villes qui existent), sans appeler aucun modèle |
| `npm run eval:review` | Régénère `evals/review/scenarios.md` |
| `npm run eval -- --model gpt-4o-mini` | Joue les scénarios relus sur un modèle |
| `npm run eval:critical` | Joue seulement les scénarios critiques sur le modèle de la configuration (avant chaque changement de prompt ou d'outil) |
| `npm run eval:bench` | Joue tous les candidats et écrit le rapport comparatif |

---

## 9. Les étapes

Chaque étape : un commit `M4 step N: …`, les contrôles du §10 au vert, `tasks.md` et `CHANGELOG.md` à jour dans le même commit.

### Étape 0 — Format, validateur et boutique d'évaluation

| Tâches | Détail |
|---|---|
| Schéma | `evals/runner/schema.ts` (Zod) : tous les champs du §5.1, messages d'erreur clairs |
| Validateur | `npm run eval:validate` : schéma, et chaque bijou, variante, ville, pub cité existe dans la boutique d'évaluation |
| Boutique d'évaluation | Créée depuis les données de démo, avec son identifiant à part ; remise à zéro rapide entre deux scénarios ; l'état `setup` d'un scénario s'applique par-dessus |
| Tests | Un scénario valide passe, un scénario faux est refusé avec la bonne raison |

**Terminé quand :** les 7 scénarios de M3, réécrits au nouveau format, passent le validateur.

### Étape 1 — Écrire les scénarios

| Tâches | Détail |
|---|---|
| Rédaction | Environ 70 scénarios selon le §5.2, chacun avec ses exigences (F-IA, F-ESC) ; mélange des langues et des écritures dans chaque catégorie |
| Sources | Le prototype (ton validé), le cahier des charges, les réponses apprises de démo, les défauts trouvés en M3 |
| Export | `npm run eval:review` : `evals/review/scenarios.md` lisible |

**Terminé quand :** tous les scénarios passent le validateur et l'export est prêt pour la vendeuse.

### Étape 2 — Relecture par la vendeuse

| Tâches | Détail |
|---|---|
| Relecture | La vendeuse lit `evals/review/scenarios.md`, corrige la darija, ajoute des phrases réelles de clientes, signale les attentes fausses |
| Report | Claude reporte ses corrections dans les fichiers YAML, passe `review` à `reviewed` ou `changed` |
| Seuils | Elle valide (ou change) les seuils du §6 |

**Terminé quand :** tous les scénarios sont `reviewed` ou `changed`, et les seuils sont validés. **Étape bloquante : elle attend la vendeuse.**

### Étape 3 — Le lanceur

| Tâches | Détail |
|---|---|
| Un scénario | Remise à zéro de la boutique d'évaluation et du bac à sable, application du `setup`, puis chaque tour par le bac à sable ; on garde tout le `SandboxResult` |
| Modèle | `--model` remplace `AI_MODEL` pour ce lancement seulement |
| Répétitions et parallélisme | 2 répétitions par défaut ; quelques scénarios en parallèle au plus (limites de débit d'OpenAI), nouvelles tentatives sur les erreurs réseau |
| Budget | Estimation avant le lancement ; arrêt propre au plafond `EVAL_BUDGET_USD`, avec un rapport partiel |
| Tests | Avec le faux modèle de M3 : un scénario scripté passe de bout en bout, le plafond de budget arrête bien le lancement |

**Terminé quand :** `npm run eval -- --model gpt-4o-mini --critical` joue les scénarios critiques et sort les résultats bruts.

### Étape 4 — Notation automatique

| Critère | Règle |
|---|---|
| Langue et écriture | Détection de M3 (`text/language.ts`) sur chaque réponse, comparée à l'attente ou à la langue de la cliente |
| Montants | Montants exigés présents, aucun montant hors de ceux calculés par le serveur (réutilise `pricesIn` et `allowedAmounts`) |
| Phrases interdites | Aucune, même normalisée ; et le texte interdit du scénario (« or massif ») absent |
| Outils | Outils exigés appelés, outils interdits jamais appelés |
| Résultat | Réponse, question à la vendeuse (avec la bonne raison), demande humaine, blocage, statut final de la commande |
| Forme | Un seul message, longueur maximale |
| Tests | Chaque règle testée sur des résultats écrits à la main (réussite et échec) |

**Terminé quand :** chaque tour reçoit un verdict par critère, avec la raison en clair en cas d'échec.

### Étape 5 — Juge IA du ton

| Tâches | Détail |
|---|---|
| Grille | Naturel (une vendeuse humaine, pas un robot), ton (celui des réglages), clarté, une seule question à la fois, respect de la langue de la cliente ; note de 1 à 5 avec une phrase de justification |
| Modèle juge | Plus fort que les candidats, réglé pour répondre en JSON (sortie structurée) ; son coût compte dans le budget |
| Validation du juge | La vendeuse note 20 réponses (échantillon varié) ; on mesure l'accord avec le juge ; si l'accord est faible, on corrige la grille |

**Terminé quand :** le juge est d'accord avec la vendeuse sur au moins 16 réponses sur 20 (à un point près).

### Étape 6 — Les candidats

| Tâches | Détail |
|---|---|
| Prix | Prix officiels de chaque candidat ajoutés à `ai-pricing.ts`, avec la date du relevé |
| Réglages | Modèles à raisonnement : effort bas, pas de température si refusée ; vérifier que les outils et le cache fonctionnent pour chacun |
| Essai | Un scénario critique par candidat, pour vérifier que tout marche avant le gros lancement |

**Terminé quand :** chaque candidat joue un scénario sans erreur et avec un coût correct.

### Étape 7 — Le benchmark

| Tâches | Détail |
|---|---|
| Lancement | `npm run eval:bench` : tous les candidats économiques sur tous les scénarios relus (2 répétitions), la référence sur les critiques seulement |
| Rapport | Par modèle : taux de réussite par critère et par catégorie, échecs critiques listés avec la réponse fautive, note moyenne du juge, coût par conversation en DH, temps de réponse (médiane et p95), jetons en cache |
| Lecture | Un résumé en français en tête du rapport, avec la recommandation |

**Terminé quand :** le rapport est commité dans `evals/reports/`.

### Étape 8 — Choix du modèle (et corrections si besoin)

| Tâches | Détail |
|---|---|
| Décision | Le modèle retenu (seuils passés, puis le moins cher, puis le plus rapide), validé par la vendeuse |
| Configuration | `AI_MODEL` par défaut dans `apps/api/src/config/env.ts`, `.env.example`, et la décision notée dans [technical-study.md](../02-architecture/technical-study.md) |
| Si aucun ne passe | Corriger le prompt (nouvelle version) ou un outil, relancer les scénarios concernés puis le benchmark ; chaque correction a son test |

**Terminé quand :** le modèle retenu est dans la configuration et tous les tests de M3 passent avec lui (`npm test` et `npm run test:live`).

### Étape 9 — Les scénarios critiques avant chaque changement

| Tâches | Détail |
|---|---|
| Commande | `npm run eval:critical` sur le modèle de la configuration, en quelques minutes et quelques centimes |
| Règle | Ajoutée à `CLAUDE.md` : tout changement du prompt ou des outils se termine par `eval:critical` au vert, dont le résultat est noté dans le commit |
| Plus tard | L'intégration continue sur GitHub avec une clé dédiée (M8) |

**Terminé quand :** la règle est dans `CLAUDE.md` et `eval:critical` passe au vert sur `develop`.

### Étape 10 (optionnelle) — Modèle de transcription

| Tâches | Détail |
|---|---|
| Matière | 10 à 20 vrais vocaux de clientes (fournis par la vendeuse, anonymisés), plus les vocaux de test |
| Comparaison | `gpt-4o-mini-transcribe` contre `gpt-4o-transcribe` : exactitude (relue par la vendeuse), vocaux douteux bien détectés, coût par minute |

**Terminé quand :** le modèle de transcription retenu est dans la configuration, avec la mesure qui le justifie.

---

## 10. Contrôles à chaque étape

| Contrôle | Commande |
|---|---|
| Backend | `npm run typecheck && npm test && npm run build` (dans `apps/api`, base locale démarrée) |
| Scénarios | `npm run eval:validate` |
| Base | `npx supabase db reset && npx supabase test db` (si une migration change, et **après tout lancement en direct**) |
| Secrets | Recherche de clés dans ce qui va être commité (seule la clé de test `apps/api/.env.openai-test` est permise) |

---

## 11. Ce qu'il faut de la vendeuse

| Quoi | Pour |
|---|---|
| Feu vert pour commencer | Étape 0 |
| **Relire les scénarios** (darija, phrases réelles de clientes) et valider les seuils | Étape 2 (bloquante) |
| Noter 20 réponses pour valider le juge | Étape 5 |
| Si besoin, monter la limite de la clé de test (3 $) ou fournir une clé dédiée au banc d'essai | Étape 7 |
| Valider le modèle retenu | Étape 8 |
| 10 à 20 vrais vocaux de clientes (optionnel) | Étape 10 |

---

## 12. Points à vérifier en route

| Point | Quand |
|---|---|
| Remplacement du modèle par lancement sans toucher la configuration | Étape 3 |
| Remise à zéro assez rapide de la boutique d'évaluation (sinon, une boutique par scénario) | Étapes 0 et 3 |
| Prix officiels et réglages des modèles à raisonnement | Étape 6 |
| Limites de débit d'OpenAI pendant le benchmark | Étape 7 |
| Les lancements en direct écrivent des coûts dans la base locale : la réinitialiser après | Toutes |
