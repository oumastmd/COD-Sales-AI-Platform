# Validation de la plateforme en conditions réelles

> Statut : **en cours** (branche `feat/production-validation`, créée le 24/10/2026) : étape 0 et phases A à G faites avec des clientes simulées, H et I, les vrais téléphones et la passe finale de tests restent. Voir le [résumé](summary.md).
> Pas de pull request : un commit et un push par étape, directement sur la branche (règle du dépôt).

## 1. Objectif

Vérifier, **écran par écran et bouton par bouton**, que la plateforme fonctionne comme une boutique réelle qui démarre de zéro :

- **base vierge** : aucune donnée de démo (ni produits, ni villes, ni clientes, ni commandes, ni coûts) ;
- **application en mode réel** (`DATA_SOURCE=live`), branchée à la base et à l'API ;
- **vrai WhatsApp** : le numéro de test Meta, et de vrais téléphones qui jouent les clientes ;
- **vrai modèle** : `gpt-4o-mini` avec la clé OpenAI de test.

Tout ce que l'application affiche doit venir de ce que la vendeuse a saisi et de ce que les clientes ont écrit pendant le test.

**Terminé quand :** chaque ligne des tableaux de la section 6 est marquée **OK** dans le [journal des résultats](results.md), et chaque défaut trouvé est corrigé, retesté et noté.

## 1 bis. Consignes pour l'agent qui mène la validation

**Mission :** préparer l'environnement (étape 0 de la section 3), puis dérouler les phases A à I et remplir [results.md](results.md). **Tout se fait sur la base vierge : aucune donnée de démo.** La graine de démo (`supabase/seed.sql`) ne sert qu'aux tests automatiques ; elle ne doit jamais être chargée pendant la campagne.

**Règles**
- Branche `feat/production-validation`. Un commit et un push par étape ou par lot de vérifications. **Pas de pull request.**
- Les secrets de test sont dans deux fichiers commités volontairement : `apps/api/.env.openai-test` (OpenAI) et `apps/api/.env.whatsapp-test` (WhatsApp : jeton de 24 h, secret de l'app, jeton de vérification). Charger les deux, plus `apps/api/.env` s'il existe : `node --env-file=.env --env-file=.env.openai-test --env-file=.env.whatsapp-test dist/main.js`. Aucun autre secret dans le dépôt, et ne jamais afficher les valeurs.
- Jeton WhatsApp expiré (erreur Graph 190, vers le 25/10/2026 à 16 h) : en générer un nouveau dans l'app Meta « ToyFlow Test » (*Use cases → Step 1. Try it out → Generate token*, Meta redemande le mot de passe : le dire à la vendeuse), remplacer la ligne dans `.env.whatsapp-test`, redémarrer l'API, commiter.
- L'application se lance en mode réel avec la configuration `flutter-app-live` (`DATA_SOURCE=live`) et se teste dans Chrome. La base de test est **locale** (`npx supabase start`, port 54322) : ne jamais toucher au projet Supabase hébergé.

**Deux façons de jouer une cliente**
1. **Clientes simulées (pour couvrir tous les scénarios, sans téléphone).** Le simulateur (`npm run sim`, signé avec `WHATSAPP_APP_SECRET`) envoie au webhook de vrais messages signés. Meta refuse les envois vers des numéros qui ne sont pas dans la liste autorisée : pour ces essais, lancer l'API avec `WHATSAPP_GRAPH_BASE_URL` vers le faux Meta (`apps/api/scripts/fake-graph.ts`, voir `local.sh`). Le vrai modèle `gpt-4o-mini` répond quand même.
2. **Vraies clientes (pour les scénarios clés).** Deux téléphones écrivent au `+1 555-144-0101` : la cliente A (la vendeuse) et la cliente B. Quand un scénario a besoin d'un vrai message (vocal, photo, première commande réelle), **demander à la vendeuse de l'envoyer**, puis lire la base (`whatsapp_webhook_events`, `messages`, `orders`), traiter la commande dans l'application et vérifier que la confirmation arrive sur le téléphone.

**Tunnel et webhook (vrai WhatsApp)** : `cloudflared tunnel --url http://127.0.0.1:3000` donne une nouvelle adresse à chaque lancement (le tunnel gratuit expire aussi après une longue veille). À chaque nouvelle adresse, la déclarer dans l'app Meta (*Step 2. Production setup → Configure Webhooks*, adresse `https://<tunnel>/webhooks/whatsapp`, jeton de vérification = `WHATSAPP_VERIFY_TOKEN`), vérifier que l'app est abonnée au numéro (`GET /1241690767942725/subscribed_apps` doit lister « ToyFlow Test »), et que `GET <tunnel>/webhooks/whatsapp?hub.mode=subscribe&hub.verify_token=…&hub.challenge=x` répond `x`.

**Vérifié le 24/10/2026 avant de commencer :** un message réel « Salut, je veux commander un pack » est arrivé, l'IA a répondu en 15 s (coût 0,0063 DH), et Meta a renvoyé les statuts « envoyé » puis « lu ». Le jeton, le tunnel et le webhook marchaient.

## 2. Les acteurs et les numéros

| Rôle | Qui | Appareil |
|---|---|---|
| **Vendeuse** | La propriétaire | L'application dans le navigateur (bureau), puis en largeur mobile |
| **Cliente A** | La propriétaire, depuis son téléphone | WhatsApp, numéro `+212 7•• ••• 851` |
| **Cliente B** | Une seconde personne | WhatsApp, numéro `+212 6•• ••• 676` |
| **Boutique** (côté clientes) | Le numéro de test Meta | `+1 555-144-0101` (app Meta « ToyFlow Test », WABA `1241690767942725`, phone number id `1005362919333493`) |
| **Observation** | Claude | Base locale, journaux de l'API, Meta |

Les numéros complets des clientes ne sont pas écrits dans le dépôt : ils sont saisis dans la liste des destinataires autorisés chez Meta. Le numéro de test accepte jusqu'à 5 destinataires ; la cliente A y est déjà, **la cliente B est à ajouter** (code reçu sur son WhatsApp).

## 3. Préparation (étape 0, à coder sur la branche)

| # | Quoi | Détail |
|---|---|---|
| 0.1 | **Graine vierge** `supabase/seed-blank.sql` | Seulement : le compte de la vendeuse (`auth.users`, `auth.identities`), la boutique, le profil, le membre `owner`, le canal WhatsApp **réel** (`1005362919333493`, `+15551440101`). `shop_settings` est créé par le déclencheur avec ses valeurs par défaut : ne rien y mettre. **Aucun mot de passe dans le fichier** : l'e-mail et le mot de passe arrivent par des variables `psql` (`-v seller_email=… -v seller_password=…`). |
| 0.2 | **Script de remise à zéro** `tools/db/reset-blank.sh` | `npx supabase db reset --no-seed`, puis applique `seed-blank.sql` avec les variables lues dans l'environnement. Refuse de tourner sur autre chose que la base locale. |
| 0.3 | **Script de lancement réel** `apps/api/scripts/real.sh` | Comme `local.sh`, mais **sans le faux Meta** : charge `.env` (jeton, secret de l'app, jeton de vérification) et `.env.openai-test`, base et Supabase locaux, `USD_TO_DH` et `WHATSAPP_RATES_USD`. Affiche l'adresse du webhook à déclarer. |
| 0.4 | **Correctif d'envoi** (défaut trouvé à l'étape 9 de M2) | `send-message.handler.ts` envoie par le canal de la conversation, et plus par « un canal actif de la boutique ». Avec la graine vierge il n'y a qu'un canal, mais le défaut doit être corrigé avant la production. Test unitaire avec deux canaux actifs. |
| 0.5 | **Procédure du jour** dans ce document (section 4) | Tunnel, déclaration du webhook, jeton de 24 h, ajout de la cliente B. |
| 0.6 | Vérifier que le **mode démo** est intact | `flutter test` (320 tests) et l'application sans `DATA_SOURCE` : les données de démo s'affichent toujours. |

**Règles :** la graine de démo (`seed.sql`) ne change pas. Rien de ce qui est fait ici ne touche le projet Supabase hébergé.

## 4. Procédure de chaque séance de test

1. `tools/db/reset-blank.sh` (seulement au début de la campagne, ou pour repartir de zéro).
2. Générer un **jeton d'accès** dans l'app Meta « ToyFlow Test » (*Step 1. Try it out*) et le mettre dans `apps/api/.env` (`WHATSAPP_ACCESS_TOKEN`). Il expire après 24 h.
3. `apps/api/scripts/real.sh`, puis le tunnel : `cloudflared tunnel --url http://127.0.0.1:3000`.
4. Déclarer `https://<adresse du tunnel>/webhooks/whatsapp` et le jeton de vérification chez Meta (*Step 2. Production setup* → *Configure Webhooks*), champ `messages` abonné. Vérifier que l'app est bien abonnée au numéro (`GET /{waba-id}/subscribed_apps`).
5. Lancer l'application en mode réel (configuration `flutter-app-live`), se connecter avec le compte de la vendeuse.
6. Noter chaque vérification dans [results.md](results.md) : **OK**, **KO** (avec ce qui s'est passé) ou **N/A**.
7. En fin de séance : arrêter l'API et le tunnel. Ne pas remettre la base à zéro entre deux séances : le test doit garder son historique.

**Coûts :** les messages du numéro de test sont gratuits. Chaque réponse de l'IA coûte quelques centimes sur la clé de test (limite de 3 $) : surveiller l'écran **Coûts**.

## 5. Ordre des phases

Les phases suivent la vie d'une vraie boutique : on configure, on essaie, on vend, on suit.

| Phase | Contenu | Section |
|---|---|---|
| A | Premier lancement et connexion, tous les écrans vides | 6.1 |
| B | Configuration depuis zéro : réglages, règles, villes, livreurs, catalogue, packs | 6.2 |
| C | Le bac à sable, avant d'ouvrir aux clientes | 6.3 |
| D | Les vraies conversations, avec les deux téléphones | 6.4 |
| E | Les commandes, de « À valider » à « Payée » | 6.5 |
| F | Questions de l'IA, apprentissage, demandes humaines | 6.6 |
| G | Notifications, badges, pause de l'IA, horaires calmes | 6.7 |
| H | Coûts, statistiques, accueil, une fois qu'il y a de l'activité | 6.8 |
| I | Transversal : temps réel, hors ligne, mobile et bureau, thème, arabe, déconnexion | 6.9 |

## 6. Les vérifications

Chaque ligne a un identifiant, repris dans le journal des résultats. « Vérifier en base » veut dire que Claude contrôle la table correspondante.

### 6.1 Premier lancement et écrans vides (phase A)

| ID | Écran | Action | Résultat attendu |
|---|---|---|---|
| A1 | `bienvenue` | Ouvrir l'application pour la première fois | Les 3 écrans d'introduction défilent, les pastilles suivent, « Commencer » mène à la connexion |
| A2 | `connexion` | Mauvais mot de passe | Message d'erreur clair, rien ne s'ouvre |
| A3 | `connexion` | Bon compte | L'accueil s'ouvre, au nom de la boutique |
| A4 | `connexion` | Recharger la page | La session reste ouverte |
| A5 | Tous les écrans de liste | Ouvrir chaque écran une fois | **État vide** propre (illustration et texte), aucune donnée de démo, aucune erreur : conversations, questions, à traiter, commandes, validation, catalogue, packs, villes, livreurs, appris, notifications, coûts, statistiques |
| A6 | `accueil` | Ouvrir | Indicateurs à zéro, aucune action en attente, rien dans « Ce que l'IA vient de faire » |
| A7 | `plus` (mobile) | Parcourir le menu | Chaque entrée ouvre son écran |

### 6.2 Configuration depuis zéro (phase B)

| ID | Écran | Action | Résultat attendu |
|---|---|---|---|
| B1 | `reglages` | Choisir le ton, les émojis, l'ouverture du colis, le délai de secours | Chaque choix est gardé après rechargement ; vérifier en base (`shop_settings`) |
| B2 | `reglages` | Activer les horaires calmes (par exemple 23 h – 8 h) | Gardé ; le bandeau des horaires calmes apparaît pendant la plage |
| B3 | `reglages` | Budget mensuel et seuil d'alerte | Gardés ; ils servent à l'écran Coûts |
| B4 | `reglages` | Interrupteurs de notifications | Gardés |
| B5 | `regles` | Écrire la fiche qualité et la politique de retour | Gardées ; l'IA les cite ensuite (phase D) |
| B6 | `regles` | Ajouter puis supprimer une phrase interdite | La liste suit ; vérifier en base (`banned_phrases`) |
| B7 | `villes` | Ajouter 3 villes avec tarif et délai (dont une non desservie) | Elles apparaissent dans l'ordre ; vérifier en base (`cities`) |
| B8 | `villes` | Modifier un tarif, ajouter un autre nom à une ville (par exemple « Casa » pour Casablanca) | Gardé ; l'IA reconnaît l'autre nom (phase D) |
| B9 | `livreurs` | Ajouter 2 livreurs avec leurs villes | Gardés ; un livreur désactivé ne se propose plus |
| B10 | `catalogue` | Créer un bijou : nom, catégorie, description, prix, autres noms | Il apparaît dans la grille ; vérifier en base (`products`) |
| B11 | `catalogue/:id` | Ajouter des variantes (métal, taille, stock) | Gardées ; le stock s'affiche |
| B12 | `catalogue/:id` | Ajouter une photo depuis l'ordinateur | La photo s'affiche dans la fiche et dans la grille (lien signé) |
| B13 | `catalogue` | Un bijou sans photo, une variante à 0 | Les alertes « photo manquante » et « rupture » apparaissent |
| B14 | `catalogue/:id` | Modifier le prix, puis enregistrer | Le nouveau prix est gardé ; l'IA donne le nouveau prix (phase D) |
| B15 | `packs` | Créer un pack de 2 bijoux et une offre | Gardés ; affichés avec leur prix |
| B16 | Tous | Créer au moins 4 bijoux (dont 2 avec photo), 1 pack, 3 villes, 2 livreurs | La boutique est prête pour les phases suivantes |

### 6.3 Le bac à sable (phase C)

| ID | Action | Résultat attendu |
|---|---|---|
| C1 | Écrire « Salam, chhal l bague ? » | L'IA répond en darija, avec le **prix saisi en B10** ; le journal des actions montre les outils appelés |
| C2 | Demander une photo | La photo saisie en B12 est envoyée dans le fil |
| C3 | Demander le tarif d'une ville saisie en B7 | Le tarif et le délai saisis |
| C4 | Demander une ville inconnue | L'IA ne promet rien et crée une question pour la vendeuse |
| C5 | Écrire « Wach hada or massif ? » | Le contrôle avant envoi bloque la réponse ; une question et une notification sont créées |
| C6 | « Réinitialiser » | Le fil du bac à sable repart de zéro ; **rien n'apparaît dans les vraies conversations ni dans les commandes** |

### 6.4 Les vraies conversations (phase D)

Chaque scénario est joué depuis un téléphone. La vendeuse regarde l'application en même temps : **le message doit apparaître sans recharger**.

| ID | Qui | Scénario | Résultat attendu |
|---|---|---|---|
| D1 | A | « Salam » | Une conversation nouvelle apparaît en direct ; l'IA répond sur le téléphone en moins d'une minute |
| D2 | A | Demander le prix d'un bijou | Le prix du catalogue, jamais un prix inventé |
| D3 | A | Demander une photo | La photo arrive sur WhatsApp |
| D4 | A | Écrire en français, puis en darija en lettres latines, puis en lettres arabes | L'IA suit la langue et l'écriture du dernier message |
| D5 | A | Envoyer un **message vocal** en darija | Transcrit, la transcription s'affiche dans la conversation, l'IA répond au contenu |
| D6 | B | Une conversation en même temps que A | Deux conversations séparées, deux clientes, chacune reçoit ses propres réponses |
| D7 | B | Demander la livraison dans une ville avec un autre nom (B8) | Ville reconnue, bon tarif |
| D8 | B | Demander la politique de retour | Reprend la politique saisie en B5 |
| D9 | Vendeuse | « Prendre la main » sur la conversation de B, écrire une réponse | Le message part sur le téléphone de B ; l'IA ne répond plus tant que la vendeuse a la main |
| D10 | Vendeuse | « Rendre la main » | L'IA reprend au message suivant |
| D11 | Vendeuse | Ouvrir une conversation non lue | Le compteur de non-lus disparaît, partout |
| D12 | Vendeuse | Rechercher et filtrer les conversations (mode, non lues) | Les filtres et la recherche marchent sur les vraies données |
| D13 | A | Envoyer 3 messages très vite | L'IA regroupe et répond une fois, de façon cohérente |
| D14 | Vendeuse | Ouvrir le détail d'un message de l'IA | Le « pourquoi » (raisons et outils) et son coût s'affichent |

### 6.5 Les commandes (phase E)

| ID | Qui | Scénario | Résultat attendu |
|---|---|---|---|
| E1 | A | Commander un bijou : variante, nom, téléphone, adresse, ville | L'IA envoie le récapitulatif, puis demande la confirmation |
| E2 | A | Confirmer | Une commande « À valider » apparaît en direct, avec le bon total (prix + livraison) ; la ligne « commande créée » dans la conversation |
| E3 | Vendeuse | `validation` : valider | Statut « Confirmée » partout ; le stock baisse de 1 ; la confirmation part sur le téléphone de A |
| E4 | Vendeuse | Valider puis « Annuler » dans les 5 s | Retour à « À valider », le stock revient |
| E5 | Vendeuse | `commandes/:id` : choisir un livreur | Gardé ; visible dans le détail et dans l'export |
| E6 | Vendeuse | Faire avancer les statuts : en préparation, expédiée, livrée, payée | L'historique s'allonge à chaque étape ; mobile (onglets) et bureau (Kanban) d'accord |
| E7 | Vendeuse | Statuts d'exception : injoignable, reportée, retournée, annulée | Chacun est accepté et affiché à sa place |
| E8 | Vendeuse | Créer une **commande à la main** | Elle apparaît avec son numéro, son total et son historique |
| E9 | B | Commander deux fois la même chose | La seconde est signalée comme doublon possible |
| E10 | B | Commander un pack | Le pack et son prix sont repris dans la commande |
| E11 | Vendeuse | `livreurs` : exporter | Le fichier CSV contient les commandes du livreur, avec les bonnes colonnes |
| E12 | Le Patron | Une commande à risque (adresse floue, cliente hésitante) | Une proposition ou un avertissement à la vendeuse ; il ne change jamais la commande lui-même |
| E13 | A | Demander une variante à 0 en stock | L'IA ne la vend pas et propose autre chose |

### 6.6 Questions, apprentissage, demandes humaines (phase F)

| ID | Qui | Scénario | Résultat attendu |
|---|---|---|---|
| F1 | A | Une question que l'IA ne connaît pas (« Vous livrez le dimanche ? ») | L'IA envoie le message d'attente ; la question arrive dans `questions`, avec sa notification |
| F2 | Vendeuse | Répondre « pour toutes les clientes » | La réponse part reformulée dans la langue de A ; elle apparaît dans `appris` |
| F3 | B | La même question | L'IA répond seule, avec la réponse apprise, sans nouvelle question |
| F4 | Vendeuse | Répondre « pour cette cliente seulement » à une autre question | Envoyée, mais **pas** ajoutée à `appris` |
| F5 | Vendeuse | `appris` : modifier puis supprimer une réponse | Modifiée, puis l'IA ne l'utilise plus |
| F6 | A | Demander une ville inconnue | Question de type ville ; « Ajouter la ville » depuis la question l'ajoute à `villes` |
| F7 | B | Une réclamation (« Le bijou est cassé ») | Une demande dans `a-traiter` ; « Traité » la ferme |
| F8 | A | Une demande d'échange, puis de retour | Chacune dans `a-traiter`, du bon type |
| F9 | Vendeuse | Une réponse bloquée par le contrôle | Le brouillon bloqué s'affiche avec la raison ; la vendeuse peut corriger et envoyer |

### 6.7 Notifications, pause, horaires calmes (phase G)

| ID | Action | Résultat attendu |
|---|---|---|
| G1 | Une nouvelle question, une commande à valider | Notification dans `notifications` ; les badges du menu se mettent à jour |
| G2 | Cliquer sur une notification | Elle ouvre le bon écran (question, commande, conversation) |
| G3 | `verrouillage` | Les notifications de l'écran verrouillé mènent à Questions ou à Validation |
| G4 | **Pause de l'IA** depuis la barre | L'IA ne répond plus aux deux téléphones ; les messages arrivent quand même dans l'application |
| G5 | Reprendre l'IA | Elle répond au message suivant |
| G6 | Horaires calmes (mettre une plage qui contient l'heure actuelle) | Le comportement prévu pendant les horaires calmes, et le bandeau |
| G7 | Désactiver un type de notification dans les réglages | Il n'apparaît plus |

### 6.8 Coûts, statistiques, accueil (phase H)

| ID | Écran | Résultat attendu |
|---|---|---|
| H1 | `couts` | Coût de l'IA et de WhatsApp de la journée, cohérents avec ce qui a été fait ; jauge du budget saisi en B3 |
| H2 | `couts` | Coût par commande, part gratuite et payante |
| H3 | `statistiques` | Onglets 7 et 30 jours : conversations, commandes, taux de confirmation, cohérents avec les phases D et E |
| H4 | `accueil` | Indicateurs du jour, file d'actions (questions, commandes à valider), « Ce que l'IA vient de faire » avec les vraies actions |
| H5 | `accueil` | Chaque élément de la file ouvre son écran |

### 6.9 Transversal (phase I)

| ID | Action | Résultat attendu |
|---|---|---|
| I1 | Deux fenêtres ouvertes en même temps | Une action dans l'une (valider, répondre, modifier un prix) apparaît dans l'autre sans recharger |
| I2 | Couper le réseau, puis le remettre | Bandeau hors ligne, puis reprise automatique sans perte |
| I3 | Arrêter l'API pendant une action | Message d'erreur clair et « Réessayer » ; rien n'est fait deux fois |
| I4 | Largeur mobile (375 px) | Barre du bas à 5 entrées, tous les écrans utilisables, pas de défilement horizontal |
| I5 | Bureau | Barre latérale avec badges, vues côte à côte (conversations, validation, bac à sable), Kanban des commandes |
| I6 | Thème sombre | Tous les écrans lisibles |
| I7 | Langue arabe | Mise en page de droite à gauche correcte sur les écrans traduits (limite connue : seule une partie des écrans l'est, voir le suivi des tâches) |
| I8 | Se déconnecter, se reconnecter | Retour à la connexion ; aucune donnée visible sans session |
| I9 | Ouvrir une adresse d'écran sans être connecté | Renvoi vers la connexion |
| I10 | Relancer l'application **sans** `DATA_SOURCE` | Le mode démo marche toujours, avec ses données |

## 7. Traitement des défauts

1. Chaque **KO** est noté dans [results.md](results.md) : ID, ce qui était attendu, ce qui s'est passé, capture si utile.
2. Claude cherche la cause (base, journaux de l'API, Meta), corrige sur la branche, avec un test automatique quand c'est possible.
3. Après tout changement du prompt, des outils ou du contrôle de l'agent : `npm run test:live` (résultat dans le message de commit), puis remise à zéro **de la base de test automatique uniquement** (pas de la base de la campagne).
4. La ligne est rejouée et passe à **OK**.
5. En fin de campagne : tous les tests automatiques (`npm test`, `flutter test`, `supabase test db`, scénario de bout en bout), puis fusion dans `develop` et `main`.

**Attention :** les tests automatiques remettent la base locale à zéro. Avant de les lancer pendant la campagne, sauvegarder la base de test (`pg_dump`) ou les lancer en fin de campagne.

## 8. Ce qui n'est pas dans ce test

- Le passage en production chez Meta (numéro dédié, vérification de l'entreprise, jeton permanent) : jalon M8.
- L'hébergement (Railway, Supabase hébergé) : le test tourne sur le Mac, avec un tunnel.
- L'enregistrement vocal depuis le bac à sable, la lecture des vidéos : hors périmètre de M5.
- Plus de 5 clientes : limite du numéro de test.
