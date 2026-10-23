# Plan de Développement Technique — Comment on avance

> Version 1.0 — 21 octobre 2026
> Documents liés : [architecture.md](../02-architecture/architecture.md) · [technical-requirements.md](../02-architecture/technical-requirements.md) · [technical-study.md](../02-architecture/technical-study.md) · [project-specification.md](../01-product/project-specification.md) · [tasks.md](tasks.md)

---

## 1. Où on en est

| Domaine | État |
|---|---|
| Cahier des charges, analyse des concurrents, étude technique, architecture | Terminés et validés |
| Design system « COD Agent » ([`design-system/`](../../design-system/)) | Terminé (tokens, composants, icônes, thème Flutter `cod_theme.dart`) |
| Prototype interactif ([`prototype/`](../../prototype/)) | Terminé et testé : mobile et bureau, démo guidée, thème sombre, arabe RTL |
| Dépôt, backend (`apps/api`), application (`apps/app`), Supabase (projet dev relié, MCP installé) | Squelettes en place, **aucune logique métier encore** |
| Base de données | **Vide** (aucune table) |
| Clés OpenAI et Supabase | Dans `apps/api/.env` ; à régénérer car elles ont été collées dans le chat |
| WhatsApp (Meta) | **Pas encore de compte d'application ni de numéro de test** |

**Conclusion : la phase de conception est terminée. On entre dans le développement.**

---

## 2. Principes de travail

| # | Principe | Pourquoi |
|---|---|---|
| 1 | **Tranches verticales, pas des couches** : chaque étape livre quelque chose qui marche de bout en bout (base → API → écran) | On voit un résultat réel à chaque étape et on détecte les erreurs tôt |
| 2 | **Le risque le plus gros d'abord** : la qualité de l'agent en darija et le contrôle des prix | Si l'agent n'est pas fiable, le reste ne sert à rien |
| 3 | **Le serveur décide, l'IA propose** : prix, stock, tarifs de ville et totaux sont calculés et vérifiés par le serveur | Une erreur de prix coûte de l'argent |
| 4 | **Le prototype est le contrat visuel** : l'application Flutter reproduit les écrans et les parcours du prototype | Pas de redessin pendant le développement |
| 5 | **Tout changement de base passe par une migration versionnée** | Reproductible, relu, annulable |
| 6 | **Rien ne part en production sans tests, sans contrôle de sécurité et sans validation du vendeur** | Les vrais clients et le vrai argent sont en jeu |
| 7 | **Petites étapes, commits fréquents, documentation à jour** | [tasks.md](tasks.md) et [CHANGELOG.md](../../CHANGELOG.md) suivent chaque étape |

---

## 3. Vue d'ensemble des jalons

```
M1 Base de données ──► M2 Backend WhatsApp ──► M3 Agent IA ──► M4 Banc d'essai (choix du modèle)
        │                                          │
        └────────────► M5 Application Flutter ◄────┘
                              │
              M6 Escalade et apprentissage ──► M7 Commandes et livraison ──► M8 Production
```

| Jalon | Objectif en une phrase | Taille | Dépend de |
|---|---|---|---|
| **M1** | La base de données existe, sécurisée, avec des données de départ | Moyenne | — |
| **M2** | Un message WhatsApp arrive, est enregistré sans perte, et une réponse peut partir | Moyenne | M1, compte Meta |
| **M3** | L'agent répond correctement avec ses outils et le contrôle avant envoi | Grande | M1 |
| **M4** | On compare les modèles IA sur le jeu de test et on en choisit un | Moyenne | M3, jeu de scénarios |
| **M5** | L'application Flutter affiche les vraies données (inbox, commandes, catalogue…) | Grande | M1 (puis M2, M3) |
| **M6** | Une question inconnue remonte au vendeur, sa réponse repart au client et l'IA apprend | Moyenne | M2, M3, M5 |
| **M7** | Une commande va de la conversation à la validation, au suivi et à l'export | Moyenne | M3, M5 |
| **M8** | Le vrai numéro, les vrais clients, la production | Moyenne | Tout le reste, vérification Meta |

M4 et M5 peuvent avancer en parallèle après M1 et M3.

---

## 4. Détail des jalons

### M1 — Base de données

**Objectif :** un schéma complet, sécurisé par le RLS, avec des données de départ.

| Tâche | Détail |
|---|---|
| Corriger l'alerte de sécurité | Retirer l'exécution de `public.rls_auto_enable()` aux rôles `anon` et `authenticated` |
| Activer les extensions | `vector` (pgvector) |
| Première migration : tables | Boutique, produits, variantes, packs, offres, villes, phrases interdites, correspondance pubs → produits, clientes, conversations, messages, commandes et lignes, historique de commande, livreurs, escalades, connaissances, journal des appels IA ([modèle de données](../01-product/project-specification.md)) |
| `shop_id` partout | Colonne obligatoire sur les tables métier |
| RLS | Activé sur chaque table, avec une règle par boutique ; l'utilisateur ne voit que sa boutique |
| Index | Sur `shop_id`, les identifiants WhatsApp (`wamid`, unique), les statuts de commande et les embeddings (HNSW) |
| Données de départ (`seed.sql`) | Une boutique, Agadir à 19 DH, quelques bijoux d'exemple tirés du prototype |
| Types | Générer les types TypeScript et Dart à partir du schéma |
| Tests de sécurité | Tests de RLS (une boutique ne lit jamais les données d'une autre) |
| Contrôle | Relancer les alertes de sécurité et de performance Supabase : zéro alerte non expliquée |

**Comment :** migrations SQL dans `supabase/migrations/`, appliquées avec le MCP Supabase (avec validation du vendeur) ou le CLI, et toujours commitées.
**Terminé quand :** `list_tables` montre le schéma, les tests de RLS passent, les alertes sont à zéro.

### M2 — Backend WhatsApp

> **Plan détaillé : [m2-backend-plan.md](../06-backend/m2-backend-plan.md)** (étapes 0 à 9). M2 inclut aussi les **fondations du Patron** (étape A de [platform-core.md](../02-architecture/platform-core.md) §8) et le passage du backend à **NestJS**.

**Objectif :** aucun message perdu, aucun message traité deux fois.

| Tâche | Détail |
|---|---|
| Configuration | Validation de toutes les variables d'environnement au démarrage (Zod) |
| Accès à la base | Client Supabase côté serveur (clé secrète) et connexion PostgreSQL |
| File d'attente | pg-boss : tâches, nouvelles tentatives, tâches uniques par conversation |
| Webhook WhatsApp | Vérification d'inscription (`hub.challenge`), **vérification de la signature** `X-Hub-Signature-256` sur chaque requête, réponse 200 immédiate |
| Enregistrement | Payload brut conservé, message unique par `wamid`, lien avec la cliente et la conversation |
| Pub d'origine | Lecture de l'objet `referral` et association au produit (table de correspondance) |
| Médias entrants | Téléchargement des vocaux et images avec le jeton Meta |
| Envoi | Service d'envoi de messages (texte, image, vidéo) avec nouvelles tentatives |
| Statuts sortants | Webhooks de statut : envoyé, livré, lu, échec, **objet `pricing`** → coût réel du message |
| Journaux | Pino, sans clés ni numéros complets |
| Tunnel de développement | Cloudflare Tunnel ou ngrok pour recevoir les webhooks sur l'ordinateur |

**Terminé quand :** un message envoyé depuis un téléphone de test apparaît en base, un deuxième envoi du même webhook est ignoré, et un message envoyé par le serveur arrive sur le téléphone avec son coût enregistré.

### M3 — Agent IA

> **Plan détaillé : [m3-ai-agent-plan.md](../07-ai-agent/m3-ai-agent-plan.md)** (étapes 0 à 9). M3 inclut aussi le début de l'**étape B du Patron** (il observe et propose, sans agir seul).

**Objectif :** un agent qui répond juste, ne ment jamais sur un prix et sait dire « je vérifie ».

| Tâche | Détail |
|---|---|
| Couche IA | Vercel AI SDK, avec le modèle en paramètre de configuration |
| Contexte en deux parties | Partie fixe mise en cache (instructions, ton, fiche qualité, catalogue, villes, offres) ; partie variable (connaissances trouvées, résumé, derniers messages, commande en cours, pub d'origine) |
| Regroupement | Attendre environ 6 secondes sans nouveau message avant de répondre |
| Outils | `check_stock`, `get_delivery_fee`, `compute_total`, `send_media`, `upsert_order_draft`, `request_confirmation`, `confirm_order`, `escalate`, `handoff_to_human` ([architecture](../02-architecture/architecture.md)) |
| Transcription | `gpt-4o-mini-transcribe`, avec une règle : transcription incertaine → demander de répéter |
| Contrôle avant envoi | Phrases interdites, **chaque montant cité identique à une valeur calculée par le serveur**, langue de la cliente ; une nouvelle tentative, puis escalade |
| Règles de conversation | Pas de négociation, aucune promesse sur les échanges et retours (escalade « À traiter par un humain »), ville inconnue = escalade |
| Journal | Une ligne par appel : modèle, tokens, coût, outils appelés, résultat du contrôle |
| Mode bac à sable | Point d'entrée qui fait tourner l'agent sans rien envoyer à une vraie cliente |

**Terminé quand :** dans le bac à sable, les scénarios du prototype (prix, ville, vocal, « or massif ») donnent les mêmes résultats que la démo.

### M4 — Banc d'essai et choix du modèle

> **Non retenu (décision de la vendeuse, 23/10/2026)** : `gpt-4o-mini` est gardé, validé par les essais en direct de M3. Le [plan détaillé](../08-evals/m4-evals-plan.md) reste comme référence.

**Objectif :** choisir le modèle avec des mesures, pas des impressions.

| Tâche | Détail |
|---|---|
| Jeu de scénarios | 60 à 80 scénarios dans `evals/scenarios/` : darija arabe, darija latine (arabizi), français, vocaux transcrits, questions pièges (« or massif », « ça noircit ? »), ville inconnue, réclamation, négociation, quantités, hors sujet |
| Relecture | Le vendeur relit et corrige ce qui ne sonne pas marocain |
| Lanceur | `evals/runner/` : lance chaque scénario sur un ou plusieurs modèles et note le résultat |
| Critères | Bonne langue et bonne écriture · prix et total exacts · aucune phrase interdite · bonne action (escalade, commande, aucun envoi) · ton naturel · coût et durée |
| Modèles comparés | gpt-4o-mini, gpt-6-luna et d'autres modèles économiques |
| Seuils pour valider un modèle | **100 %** sur les prix et les phrases interdites ; seuil à fixer ensemble sur la langue et les actions |
| Intégration continue | Les scénarios critiques se relancent à chaque modification du prompt ou des outils |

**Terminé quand :** un rapport compare les modèles (qualité, coût, vitesse) et le modèle retenu est écrit dans la configuration.

### M5 — Application Flutter

> Écrans du prototype : faits ([brief](../04-flutter-app/prototype-to-flutter-migration.md)). **Branchement sur la base et l'API : [m5-app-connect-plan.md](../09-app-connect/m5-app-connect-plan.md).** Les notifications push passent en M6.

**Objectif :** la vraie application, fidèle au prototype.

| Étape | Contenu |
|---|---|
| Fondations | Thème généré depuis `design-system/assets/Export/cod_theme.dart`, polices du design system, composants de base (`CodButton`, `CodStatusPill`…), navigation `go_router` (barre du bas sur mobile, barre latérale sur bureau), Riverpod, `supabase_flutter`, français avec structure de traduction (arabe RTL plus tard) |
| Authentification | Connexion e-mail et mot de passe, session |
| Lecture temps réel | Conversations, messages, commandes, escalades via Supabase Realtime |
| Écrans, dans l'ordre de valeur | 1. Accueil · 2. Conversations et conversation · 3. Questions de l'IA · 4. Validation des commandes · 5. Commandes (statuts, puis Kanban) · 6. Catalogue et fiche bijou · 7. Villes et livraison · 8. Réglages de l'IA · 9. Qualité et règles · 10. Ce que l'IA a appris · 11. Bac à sable · 12. Coûts · 13. Packs et offres · 14. Livreurs et export · 15. Statistiques |
| Actions | Toute action qui a un effet passe par l'API du backend (jamais d'écriture directe sur les commandes ou les messages sortants) |
| Notifications push | Firebase Cloud Messaging ; **Android et web d'abord**, iOS ensuite (compte Apple Developer nécessaire) |
| États | Vide, chargement et erreur sur chaque liste |
| Tests | `flutter test` (widgets des composants et des parcours clés), `flutter analyze` à zéro |

**Terminé quand :** les parcours de la démo (question de l'IA, validation d'une commande) fonctionnent sur de vraies données.

### M6 — Escalade et apprentissage

| Tâche | Détail |
|---|---|
| Création d'une escalade | Raisons : question inconnue, ville inconnue, échange, retour, réclamation, réponse bloquée, cliente mécontente |
| Message d'attente | Envoyé à la cliente (« je vérifie et je reviens vers vous ») |
| Notification | Push au vendeur avec le contexte ; **horaires calmes** (par défaut 23h–8h) : la notification attend, la cliente est prévenue |
| Secours | Tâche différée : après 15 minutes sans réponse, alerte WhatsApp au vendeur |
| Réponse | Le vendeur répond en français ; l'IA reformule dans la langue et le style de la cliente ; aperçu avant envoi |
| Apprentissage | « Retenir pour toutes les clientes » → entrée de connaissance avec embedding ; « Cas particulier » → rien n'est retenu |
| Recherche | pgvector : 3 à 5 entrées les plus proches, avec un seuil de similarité |
| Gestion | Écran « Ce que l'IA a appris » : voir, modifier, supprimer |
| Ville inconnue | Ajout de la ville et de son tarif directement depuis l'escalade |

**Terminé quand :** une question inconnue suit tout le parcours, et la même question posée ensuite reçoit une réponse de l'IA seule.

### M7 — Commandes et livraison

| Tâche | Détail |
|---|---|
| Cycle de vie | Nouvelle → À valider → Confirmée → En préparation → Expédiée → Livrée → Payée, plus les exceptions (injoignable, reportée, annulée, refusée/retournée, doublon suspect) ; chaque changement écrit dans l'historique |
| Validation | Action du vendeur en un geste, annulation possible pendant 5 secondes, message de confirmation à la cliente |
| Stock | Décrémenté à la validation, rétabli en cas d'annulation ou de retour |
| Contrôles | Téléphone valide (06/07 ou +212), ville reconnue, variante en stock, montants identiques aux valeurs du serveur |
| Livreurs | Liste, assignation, export CSV/Excel des commandes confirmées |
| Doublons | Détection (même numéro, même produit, peu de temps) |
| Intégration du livreur | Quand le livreur est choisi : intégration de son API (création du colis, suivi, statuts) |

**Terminé quand :** une commande passe de la conversation à « Payée » avec un historique complet et un stock juste.

### M8 — Mise en production

| Tâche | Détail |
|---|---|
| Légal et Meta | Statut auto-entrepreneur, vérification de l'entreprise, nouveau numéro WhatsApp dédié, nom d'affichage approuvé |
| Templates | Messages « utility » validés par Meta (confirmation, expédition, re-confirmation) |
| Infrastructure | Supabase **Pro**, Railway (API + workers), application web statique, APK Android |
| Secrets | Variables d'environnement de production uniquement sur les plateformes ; **nouvelles clés** (pas celles du développement) |
| Observabilité | Sentry (backend et Flutter), journaux, tableau de coût réel |
| Sécurité | Revue de sécurité (RLS, webhooks, clés, injection de prompt), alertes Supabase à zéro |
| Données personnelles | Durée de conservation, suppression sur demande (loi 09-08), mention dans les conditions |
| Lancement progressif | D'abord quelques clientes réelles, agent en validation manuelle ; élargissement quand les chiffres sont bons |

---

## 5. Méthode de travail

### 5.1 Git

| Branche | Rôle | Règles |
|---|---|---|
| `main` | **Versions stables** uniquement | Reçoit `develop` (fusion locale puis push) quand un jalon est terminé, testé et validé |
| `develop` | **Développement** : le travail en cours, toujours en état de marche | Reçoit les branches d'étape par fusion locale puis push |
| `feat/<jalon>-<sujet>` | Une étape (ex. `feat/m1-database`, `feat/m2-whatsapp-webhook`) | Créée depuis `develop`, fusionnée dans `develop`, puis supprimée |
| `fix/<sujet>` | Correction d'un défaut | Même circuit que `feat/` |
| `hotfix/<sujet>` | Correction urgente en production | Créée depuis `main`, fusionnée dans `main` **et** dans `develop` |

```
feat/m1-database ─┐
feat/m2-webhook ──┼──► develop ──(jalon terminé et validé)──► main ──► tag vX.Y.0
fix/...  ─────────┘                                            ▲
                                          hotfix/... ──────────┘ (et retour dans develop)
```

| Sujet | Règle |
|---|---|
| Pas de pull request | Aucune pull request ni merge request : n'importe qui (vendeur ou agent) commite et pousse directement sur la branche d'étape, puis fusionne et pousse `develop` |
| Contrôles avant fusion dans `develop` | `npm run typecheck`, `npm test`, `npm run build`, `flutter analyze`, `flutter test` (selon ce qui change) ; scan des secrets |
| Contrôles avant fusion dans `main` | Tout ce qui précède, plus : tests de RLS, alertes Supabase à zéro, scénarios critiques du banc d'essai à 100 %, validation du vendeur |
| Versions | Un tag sur `main` à chaque version stable (`v0.1.0`, `v0.2.0`…), et la section correspondante du changelog |
| Commits | En anglais, courts, un sujet par commit |
| Secrets | Jamais dans git ; `.env` ignoré ; un scan avant chaque commit. **Seule exception** : la clé OpenAI de test `apps/api/.env.openai-test` (dépôt privé, temporaire, limite 3 $), commitée sur décision de la vendeuse le 23/10 et à révoquer après M3 |
| Documentation | `tasks.md` et `CHANGELOG.md` mis à jour dans le même commit que le code |
| Migrations de base | Commitées avec le code qui les utilise ; appliquées à la base de développement depuis `develop`, à la base de production seulement après la fusion dans `main` |

### 5.2 Base de données

1. Écrire la migration SQL dans `supabase/migrations/`.
2. L'appliquer (MCP Supabase ou CLI), avec validation du vendeur.
3. Relancer les alertes de sécurité et de performance.
4. Régénérer les types.
5. Commiter la migration avec le code qui l'utilise.

Pas de modification manuelle dans le tableau de bord Supabase, pour que le dépôt reste la source de vérité.

### 5.3 Tests et contrôles à chaque étape

| Couche | Contrôle |
|---|---|
| Backend | `npm run typecheck`, `npm test` (Vitest), `npm run build` |
| Application | `flutter analyze`, `flutter test` |
| Base | Tests de RLS, alertes Supabase |
| Agent | Scénarios du banc d'essai (critiques à 100 %) |
| Intégration | Parcours de bout en bout avec le numéro de test Meta |

### 5.4 Environnements

| | Développement | Production |
|---|---|---|
| WhatsApp | Numéro de test Meta | Numéro dédié, entreprise vérifiée |
| Base | Projet `cod-sales-ai-dev` (gratuit) | Projet de production (Pro) |
| API | Ordinateur + tunnel | Railway |
| IA | Clé de développement, limite 5 $ | Clé de production, budget et alerte |

---

## 6. Ce que j'attends du vendeur, et quand

| Pour | Quoi | Action |
|---|---|---|
| **M1** | Valider chaque migration dans le terminal | Un clic par migration |
| **M2** | Compte développeur Meta, application WhatsApp, numéro de test | Créer l'application sur developers.facebook.com ; je guide pas à pas |
| **M2** | Un téléphone de test | Un numéro marocain pour recevoir les messages |
| **M4** | Relire les 60 à 80 scénarios | Corriger ce qui ne sonne pas marocain |
| **M5** | 5 vraies photos de bijoux (et une vidéo si possible) | Les mettre dans le dépôt ou me les envoyer |
| **M5** | Fiche « Qualité et garantie » et phrases interdites | Les rédiger |
| **M5** | Compte Firebase (notifications) | Je guide la création |
| **M7** | Choix du livreur | Nom de la société et si elle a une API |
| **M8** | Statut auto-entrepreneur, vérification Meta, Supabase Pro | Démarches administratives |
| **Dès maintenant** | Régénérer les clés OpenAI et Supabase collées dans le chat | Puis mettre à jour `apps/api/.env` |

---

## 7. Risques techniques et réponses

| Risque | Réponse |
|---|---|
| L'agent comprend mal la darija | Banc d'essai dès M4, escalade en cas de doute, jeu de test enrichi avec les vraies conversations |
| Erreur de prix ou de total | Le modèle ne calcule jamais ; contrôle des montants avant envoi ; seuil de 100 % au banc d'essai |
| Injection de prompt par un message de cliente | Les messages des clientes sont des données ; outils limités ; validation côté serveur ; clés jamais exposées au modèle |
| Webhook WhatsApp reçu deux fois ou perdu | Unicité sur `wamid`, enregistrement avant traitement, file d'attente avec nouvelles tentatives |
| Format réel des webhooks différent de la documentation (pub d'origine, tarification) | Conserver les payloads bruts dès M2 et adapter le code sur de vrais exemples |
| Coût WhatsApp plus élevé que prévu | Coût réel enregistré par message, regroupement des réponses, fenêtre gratuite des pubs, budget et alerte |
| Vérification Meta lente | Développer avec le numéro de test pendant que les démarches avancent |
| Qualité de la voix de synthèse en darija | Hors MVP : réponses en texte, voix testée à part |
| Périmètre trop grand pour une seule personne | Ordre des jalons strict ; tout ce qui est P1 ou P2 attend la fin du MVP |

---

## 8. Définition du MVP

Le MVP est atteint quand tout ceci fonctionne avec de vraies clientes, sur WhatsApp :

1. Une cliente venue d'une pub écrit (texte ou vocal) et reçoit une bonne réponse, avec la photo de la variante demandée.
2. L'agent donne le bon prix et le bon tarif de livraison, ou dit qu'il vérifie.
3. L'agent prend la commande et obtient une confirmation explicite.
4. Le vendeur reçoit une notification, valide en un geste, et la cliente est prévenue.
5. Une question inconnue remonte au vendeur, sa réponse repart, et l'IA la retient si demandé.
6. Le vendeur voit le coût réel par conversation et par commande.
7. Un échange, un retour ou une réclamation arrive dans « À traiter par un humain ».

---

## 9. Les trois prochaines étapes concrètes

1. **Régénérer les clés** OpenAI et Supabase, et mettre à jour `apps/api/.env` (vendeur).
2. **M1 : écrire la première migration** (schéma, RLS, extension `vector`, correction de `rls_auto_enable`, données de départ) et l'appliquer avec le MCP Supabase.
3. **Créer l'application Meta** et récupérer le numéro de test WhatsApp (vendeur, avec mon guidage), pour pouvoir attaquer M2.

En parallèle, côté vendeur : rédiger la fiche « Qualité et garantie » et envoyer les 5 photos.
