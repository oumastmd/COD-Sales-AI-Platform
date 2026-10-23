# Le cœur de la plateforme : l'agent superviseur

> Version 0.1 — 23 octobre 2026
> Statut : **validé le 23 octobre 2026** (réponses de la vendeuse au §10)
> Documents liés : [architecture.md](architecture.md) · [technical-study.md](technical-study.md) · [project-specification.md](../01-product/project-specification.md) · [database.md](../05-database/database.md)

---

## 1. L'idée en une phrase

La plateforme n'est pas un simple robot qui répond aux messages. C'est un **gérant qui travaille 24 h/24** : il répond aux clientes, mais il fait aussi **avancer les commandes**, **surveille** toute la boutique, **prévient** avant que les problèmes arrivent et **explique** à la vendeuse ce qui ne va pas.

La vendeuse garde toujours la main : **c'est elle qui décide jusqu'où l'IA peut agir seule**, action par action.

Il y a donc deux agents :

| Agent | Rôle | Déjà conçu ? |
|---|---|---|
| **Agent de vente** | Parle aux clientes sur WhatsApp, présente les bijoux, prend la commande | Oui ([architecture.md](architecture.md) §6) |
| **Agent superviseur** : « **Le Patron** » dans l'application | Pilote la boutique : commandes, stock, livraison, coûts, qualité ; conseille la vendeuse | **Nouveau : ce document** |

---

## 2. Ce que fait l'agent superviseur

| Domaine | Ce qu'il fait | Exemple |
|---|---|---|
| **Commandes** | Valide les commandes sans risque, signale celles qui sont risquées, fait avancer les statuts, repère les doublons | « #1048 : téléphone valide, ville connue, cliente fidèle → validée. #1047 : même numéro que #1033 il y a 2 h → marquée *Doublon suspect* » |
| **Conversations** | Repère les clientes restées sans réponse, les conversations bloquées, le ton qui monte | « Nora attend depuis 40 min une réponse à une question : je te la remonte en premier » |
| **Stock et catalogue** | Prévient avant la rupture, retire de la vente une variante épuisée, signale une photo manquante | « Bague Soleil or rose 54 : plus que 2 pièces, 5 vendues aujourd'hui » |
| **Livraison** | Choisit le livreur selon la ville, repère les colis bloqués, prépare l'export du soir | « 3 colis *Expédiée* depuis plus de 4 jours chez Colis Atlas » |
| **Coûts** | Surveille le budget IA et WhatsApp, met l'IA en pause si une limite est dépassée | « 80 % du budget du mois atteint le 20 : je passe au modèle le moins cher » |
| **Qualité** | Repère les contradictions (une réponse apprise contraire à la fiche qualité), les réponses bloquées qui se répètent | « Ta réponse du 12/10 dit *garantie 6 mois*, la fiche qualité dit *3 mois* » |
| **Coach** | Explique à la vendeuse ce qui ne va pas et propose une correction | « Tu as annulé 4 commandes de Tanger ce mois-ci pour *adresse incomplète* : je peux demander le quartier à chaque fois ? » |
| **Bilans** | Bilan du soir à **20 h 00** (dans l'application, et une version courte sur le WhatsApp de la vendeuse), revue de la semaine | « Aujourd'hui : 14 commandes, 2 086 DH, 3 actions à faire demain matin » |

---

## 3. Où vit chaque chose : backend ou web ?

**Règle : le cerveau est dans le backend. L'application (web et mobile) est la fenêtre et la télécommande.**

```
                 ┌──────────────────────────── Backend (NestJS) ────────────────────────────┐
WhatsApp ───────►│                                                                         │
Application ────►│  [1] Cœur métier ──► [2] Événements ──► [3] Agents ──► [4] Garde-fous   │
Horloge ────────►│        ▲                                                    │           │
Livreur ────────►│        └──────────────── exécute si autorisé ───────────────┘           │
                 │                                                     [5] Journal          │
                 └──────────────────────────────┬──────────────────────────────────────────┘
                                                │ écrit
                                                ▼
                                   Supabase (Postgres, temps réel)
                                                │ lit (RLS) + temps réel
                                                ▼
                              Application Flutter (web, Android, iOS)
                     voit ce que fait le gérant · valide ses propositions
                     annule une action · règle son autonomie
```

| Partie | Où | Pourquoi là |
|---|---|---|
| Décisions de l'agent superviseur | **Backend** | Il doit travailler **même quand l'application est fermée** (la nuit, le week-end) |
| Règles métier (statuts, prix, stock) | **Backend** | Une seule source de vérité : la vendeuse, l'agent de vente et le superviseur passent par les mêmes règles |
| Clés (OpenAI, Meta) | **Backend** | Ne doivent jamais sortir du serveur |
| Tâches planifiées (rondes, bilans) | **Backend** (pg-boss) | Exécutées une seule fois, avec nouvelles tentatives en cas d'erreur |
| Journal des actions, propositions, conseils | **Base** | Gardés, consultables, et poussés en temps réel vers l'application |
| Affichage, validation, annulation, réglages d'autonomie | **Application** | La vendeuse voit, décide et corrige ; l'application ne décide jamais seule |

Pourquoi pas dans l'application ? Une application web n'est pas allumée en permanence, on ne peut pas lui confier de clé secrète, et deux téléphones ouverts pourraient prendre deux décisions contraires.

---

## 4. Les cinq couches du cœur

### 4.1 Le cœur métier : une seule porte pour changer les données

Le backend est découpé en **modules NestJS**, un par domaine : `orders`, `catalog`, `customers`, `conversations`, `delivery`, `knowledge`, `costs`, `agents`.

Chaque module expose des **commandes** (par exemple `validateOrder`, `changeOrderStatus`, `adjustStock`, `assignCourier`) qui contiennent toutes les règles. **Tout le monde passe par elles** : la vendeuse (par l'API), l'agent de vente (par ses outils) et l'agent superviseur.

> **Règle d'or : l'IA n'a jamais plus de droits que la vendeuse, et passe par les mêmes portes.**

Les statuts d'une commande suivent une **machine à états** : la liste des passages autorisés est écrite une fois dans le code (et vérifiée en base). Exemple : on ne passe pas de *Nouvelle* à *Expédiée* sans *Confirmée* ; une commande *Payée* ne revient pas en arrière.

### 4.2 Les événements : tout ce qui se passe est noté

Chaque commande du cœur métier écrit un **événement** dans la même transaction que le changement (`OrderCreated`, `OrderStatusChanged`, `MessageReceived`, `StockLow`, `EscalationAnswered`…). Cette technique s'appelle *outbox* : un événement n'est jamais perdu, même si le serveur redémarre.

pg-boss distribue ensuite ces événements aux agents. Chaque événement porte **son auteur** (vendeuse, agent de vente, superviseur, système), ce qui évite qu'un agent réagisse en boucle à ses propres actions.

### 4.3 Les agents : des règles d'abord, l'IA pour juger

L'agent superviseur travaille à **trois rythmes** :

| Rythme | Quand | Exemples |
|---|---|---|
| **Réactif** | À chaque événement | Commande *À valider* → calcul du risque → validation ou alerte ; stock à 0 → variante retirée |
| **Rondes** | Toutes les 15 min environ | Conversations sans réponse, questions qui attendent, colis bloqués, budget du jour |
| **Bilans** | Chaque soir, chaque semaine | Bilan du soir, revue de la semaine, conseils du coach |

**Les règles d'abord, l'IA seulement quand il faut juger.** La plupart des décisions sont des règles simples, gratuites et prévisibles. Le modèle d'IA n'est appelé que pour ce qu'une règle ne sait pas faire :

| Par des règles (sans IA) | Avec l'IA |
|---|---|
| Score de risque d'une commande, doublons, statuts, livreur par ville, stock, budget, délais | Comprendre une réclamation, résumer une conversation, rédiger un conseil ou un bilan, trancher un cas ambigu, repérer une contradiction dans un texte |

### 4.4 Les garde-fous : la vendeuse règle l'autonomie

Avant d'agir, l'agent demande la permission aux **règles d'autonomie**. Chaque type d'action a un niveau, réglable par la vendeuse :

| Niveau | Ce qui se passe |
|---|---|
| **Automatique** | L'agent agit et l'écrit dans le journal |
| **Automatique, avec avertissement** | L'agent agit, prévient la vendeuse et lui laisse un délai pour annuler |
| **Proposition** | L'agent prépare l'action ; la vendeuse valide en un geste |
| **Interdit** | L'agent ne le fait jamais |

Réglages proposés au lancement (prudents) :

| Action | Niveau au départ | Plus tard (si la vendeuse est d'accord) |
|---|---|---|
| Valider une commande à faible risque, **jusqu'à 150 DH** (montant réglable, par exemple 200 DH) | Proposition | Automatique, avec avertissement |
| Valider une commande au-dessus de ce montant | Proposition | **Toujours** proposition : une erreur sur une grosse commande mange la marge |
| Marquer un doublon suspect | Automatique, avec avertissement | — |
| Choisir le livreur selon la ville | Automatique | — |
| Retirer de la vente une variante épuisée | Automatique, avec avertissement | — |
| Relancer une cliente injoignable (message payant) | Proposition : Le Patron choisit les clientes qui ont le plus de chances de répondre | Automatique, avec **5 relances par jour au maximum** (réglable) |
| Mettre l'IA en pause si le budget est dépassé | Automatique, avec avertissement | — |
| Annuler une commande | Proposition | Proposition |
| Changer un prix, une offre, un tarif de livraison | **Interdit** (conseil seulement) | Interdit |
| Envoyer un message publicitaire | **Interdit** | Interdit |

À ces niveaux s'ajoutent des **limites fixes** que personne ne règle depuis l'application : nombre maximum d'actions par heure, budget, aucun message aux clientes pendant les horaires calmes, aucune action sur une commande que la vendeuse est en train de modifier, et un **bouton d'arrêt** (la pause de l'IA existe déjà).

### 4.5 Le journal : tout est expliqué et annulable

Chaque action de l'agent est enregistrée avec : **quoi**, **pourquoi** (les signaux utilisés), **à quel niveau d'autonomie**, et **comment l'annuler**. L'application l'affiche avec des composants qui existent déjà dans le design system :

- « Ce que l'IA vient de faire » (accueil) devient le fil du gérant ;
- `WhyTrail` (« Pourquoi cette réponse ? ») explique chaque décision ;
- `UndoToast` permet d'annuler pendant quelques secondes ;
- `ActionQueue` présente les propositions à valider.

---

## 5. Comment il apprend, et comment il t'apprend

**Il apprend de toi.** Chaque fois que tu acceptes, refuses ou annules une de ses actions, c'est noté. Pour chaque type d'action, il calcule son **taux d'accord** avec toi. Quand ce taux est assez élevé, il te **propose** de lui donner plus d'autonomie, sans jamais se l'accorder seul :

> « Sur les 50 dernières validations que je t'ai proposées, tu en as accepté 48. Je peux valider seul les commandes à faible risque, avec 30 secondes pour annuler ? »

**Il t'apprend.** Le coach repère ce qui peut s'améliorer et le dit simplement, **avec la preuve et une proposition** :

| Il remarque | Il propose |
|---|---|
| Une réponse apprise contredit la fiche qualité | Corriger l'une des deux |
| Beaucoup de commandes refusées dans une ville | Demander une confirmation par téléphone dans cette ville |
| Une question revient souvent sans réponse apprise | Écrire la réponse une fois pour toutes |
| Une variante très demandée n'a pas de photo | Ajouter la photo (l'IA perd des ventes) |
| Des commandes validées alors que le stock était faux | Vérifier le stock avant la validation |

Le coach ne bloque rien (sauf les règles fixes). **Un seul conseil par jour au maximum**, sur un **ton direct et pragmatique** : une vendeuse en COD a déjà assez de problèmes, un conseil utile par jour suffit.

### Exemple : valider une commande intelligemment

| Signal | Effet sur le risque |
|---|---|
| Téléphone marocain valide, ville connue | Baisse |
| Récapitulatif confirmé par la cliente dans WhatsApp | Baisse |
| Cliente déjà livrée et payée | Baisse forte |
| Même numéro ou même adresse qu'une commande récente | Hausse forte (doublon) |
| Cliente avec des colis refusés | Hausse forte |
| Montant inhabituel pour la boutique | Hausse |
| Conversation tendue ou incohérente (jugé par l'IA) | Hausse |

Risque faible → validation (selon le niveau d'autonomie). Risque moyen → proposition avec les raisons. Risque fort → alerte, jamais d'action seule.

---

## 6. Choix techniques, et pourquoi

| # | Choix | Pourquoi |
|---|---|---|
| T-11 | **NestJS** à la place de Fastify (décision du 23/10), avec l'**adaptateur Fastify** | Les modules correspondent aux domaines du cœur métier ; l'injection de dépendances rend chaque module facile à tester et à remplacer ; les *guards* et *interceptors* centralisent la sécurité et le journal. L'adaptateur Fastify garde la vitesse de Fastify. Le backend actuel ne contient qu'une route `/health` : changer coûte presque rien |
| T-12 | **Vercel AI SDK** conservé | Outils décrits avec Zod (les mêmes schémas que le cœur métier), sorties structurées (`generateObject`) pour des décisions vérifiables, changement de fournisseur sans réécrire le code, **un modèle par rôle** (un modèle économique pour la routine, un plus fort pour les bilans et le coach) |
| T-13 | **Pas de framework d'agents lourd** (LangGraph, Mastra, OpenAI Agents SDK) | Ce qui compte ici, c'est que chaque action passe par **nos** règles d'autonomie et **notre** journal, et que rien ne se perde : la base et pg-boss le font déjà. Un framework ajouterait des abstractions sans régler ces points. À revoir si des enchaînements longs deviennent nécessaires (Mastra, écrit en TypeScript, serait le premier candidat) |
| T-14 | **pg-boss** pour les événements, les rondes et les bilans | Déjà retenu (T-03). Ses tâches planifiées ne tournent **qu'une fois** même avec plusieurs serveurs, contrairement à `@nestjs/schedule` qui tourne dans chaque serveur |
| T-15 | **Machine à états des commandes** écrite en TypeScript, vérifiée en base | Une simple table des passages autorisés, testée ; pas besoin d'une bibliothèque comme XState pour une douzaine de statuts |
| T-16 | **Nouvelles tables** : `domain_events` (événements), `agent_actions` (journal et annulation), `agent_policies` (niveaux d'autonomie), `agent_findings` (alertes et conseils), `agent_reports` (bilans) | L'application les lit en temps réel (RLS) ; elle ne modifie que `agent_policies` (réglages). Les décisions et les annulations passent par l'API. Ajoutées par une nouvelle migration au moment de l'étape A (§8) |
| T-17 | **Application Flutter** : un « centre de pilotage » (journal du gérant et propositions), un écran de réglage de l'autonomie, les cartes du coach sur l'accueil, le bilan du soir | Réutilise les composants existants (`ActionQueue`, `WhyTrail`, `UndoToast`, `AiPulse`) ; à faire dessiner d'abord dans le prototype |

---

## 7. Coût

Comme la plupart des décisions sont des règles, l'agent superviseur coûte très peu. Ordre de grandeur avec un modèle économique (type gpt-4o-mini) : une cinquantaine d'appels par jour pour juger, résumer et écrire les bilans, soit **environ 1 à 2 $ par mois**. Le chiffre réel sera mesuré dans `ai_runs`, et le budget de la boutique s'applique aussi au superviseur.

---

## 8. Mise en place par étapes

| Étape | Avec le jalon | Contenu |
|---|---|---|
| **A. Fondations** | M2 | Backend en NestJS ; cœur métier avec ses commandes ; machine à états des commandes ; table des événements ; journal des actions. Pas encore de superviseur, mais tout est prêt pour lui |
| **B. Mode observation** | M3 et M6 | Le superviseur tourne mais **ne fait que proposer**. On mesure le taux d'accord avec la vendeuse sur de vraies commandes |
| **C. Autonomie progressive** | M7 | Validation des commandes à faible risque, statuts, livreur, stock : passent en automatique quand la vendeuse le décide |
| **D. Coach et bilans** | Après M7 | Conseils, bilan du soir, revue de la semaine |

Le [plan de développement](../00-project/development-plan.md) sera mis à jour quand ce document sera validé.

---

## 9. Risques et parades

| Risque | Parade |
|---|---|
| L'agent prend une mauvaise décision | Niveaux d'autonomie prudents, mode observation d'abord, annulation, explication de chaque action |
| L'agent réagit à ses propres actions (boucle) | Chaque événement porte son auteur ; limite d'actions par heure |
| La vendeuse et l'agent modifient la même commande en même temps | Numéro de version sur la commande : la seconde modification est refusée et l'agent recommence plus tard |
| Le coût de l'IA grimpe | Les règles d'abord ; budget et alerte ; modèle économique pour la routine |
| La vendeuse ne fait pas confiance | Elle voit tout, comprend pourquoi, et décide elle-même de l'autonomie |

---

## 10. Décisions de la vendeuse (23/10/2026)

| # | Question | Décision | Pourquoi |
|---|---|---|---|
| S-01 | Validation seule des commandes à faible risque ? | **Oui, jusqu'à 150 DH au départ, montant réglable** (par exemple 200 DH). Au-dessus : toujours une proposition | Sous 150–200 DH (une pièce légère), un refus coûte peu et la validation automatique fait gagner beaucoup de temps ; sur les grosses commandes, une erreur mange la marge |
| S-02 | Relances des clientes injoignables ? | **Sur proposition**, ou automatiques avec **5 relances par jour au maximum** (réglable) | Chaque relance est un message WhatsApp payant : Le Patron propose les clientes qui ont le plus de chances de répondre plutôt que de dépenser le budget sur des clientes qui ne sont plus intéressées |
| S-03 | Bilan du soir ? | **20 h 00**, dans l'application, et une **version courte sur le WhatsApp** de la vendeuse | À 20 h la journée est finie ; le résumé WhatsApp se lit sans ouvrir l'application. Coût : un message *utility* par jour (≈ 0,023 $, environ 0,70 $ par mois) |
| S-04 | Le coach ? | **1 conseil par jour au maximum**, ton **direct et pragmatique** | Trop de conseils et la vendeuse arrête de les lire |
| S-05 | Nom de l'agent superviseur ? | **« Le Patron »** | — |
