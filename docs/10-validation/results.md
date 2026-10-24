# Journal des résultats de la validation

> Une ligne par vérification du [plan](production-validation-plan.md). Statut : **OK**, **KO** (dire ce qui s'est passé) ou **N/A**.
> Un KO corrigé garde sa trace : on écrit la date, la cause et le commit du correctif dans « Notes », puis on passe à OK.

| Séance | Date | Jeton Meta régénéré | Adresse du tunnel déclarée | Remarques |
|---|---|---|---|---|
| 1 | 24/10/2026 | non (jeton du 24/10 inchangé) | aucune : pas de tunnel, clientes simulées (faux Meta, vrai modèle) | Base vierge locale ; phases A à G faites, H et I par la seconde session, vrais téléphones à faire |

## 6.1 Premier lancement et écrans vides (phase A)

| ID | Statut | Date | Notes |
|---|---|---|---|
| A1 | OK | 24/10/2026 | Premier lancement : #/bienvenue, 3 écrans (Continuer, Commencer) puis connexion ; le deuxième lancement va droit à la connexion. KO corrigé : le mode réel sautait l’introduction (défaut 4). |
| A2 | OK | 24/10/2026 | Mauvais mot de passe : « Adresse e-mail ou mot de passe incorrect. », on reste sur la connexion. |
| A3 | OK | 24/10/2026 | Compte de la vendeuse : l’accueil s’ouvre, boutique « ToyFlow », « Bonjour Salma » (KO corrigé : salutation figée « Bonsoir Salma », défaut 5). |
| A4 | OK | 24/10/2026 | Rechargement de la page : session conservée, l’accueil revient. |
| A5 | OK | 24/10/2026 | 13 écrans de liste parcourus à vide (bureau). Trois KO corrigés : Notifications, Coûts et Statistiques plantaient sans donnée (défaut 1) ; « 1 parure · 1 offre active » à zéro (défaut 2) ; erreur 400 sur /conversations/c1/read (défaut 3). Notifications sans état vide ajouté (défaut 9). |
| A6 | OK | 24/10/2026 | Accueil à zéro : « Rien en attente », 0 commande, 0 DH, rien dans l’activité. Il restait vide (écran blanc) avant le défaut 1. |
| A7 | OK | 24/10/2026 | Largeur 375 px : les 13 entrées du menu Plus ouvrent leur écran ; pas de défilement horizontal. Démo guidée et « Simuler la nuit » masqués en mode réel (défaut 6). |

## 6.2 Configuration depuis zéro (phase B)

| ID | Statut | Date | Notes |
|---|---|---|---|
| B1 | OK | 24/10/2026 | Ton, émojis, ouverture du colis, délai de secours : gardés en base (shop_settings) et après rechargement. |
| B2 | OK | 24/10/2026 | Horaires calmes 15 h–17 h : gardés ; le bandeau « Horaires calmes… » n’apparaissait jamais en mode réel (défaut 11), il suit maintenant l’horloge. |
| B3 | OK | 24/10/2026 | Aucun champ pour le budget (défaut 10) : ajouté (budget mensuel + seuil 50/70/80/90 %), gardé en base, repris par l’écran Coûts (« sur un budget de 90 DH » vu en test). |
| B4 | OK | 24/10/2026 | Interrupteurs de notifications gardés en base. |
| B5 | OK | 24/10/2026 | Fiche qualité et politique de retour gardées (quality_sheet, return_policy). |
| B6 | OK | 24/10/2026 | Phrase interdite ajoutée puis retirée : banned_phrases suit. |
| B7 | OK | 24/10/2026 | 3 villes (Casablanca 25 DH, Agadir 19 DH, Tiznit 35 DH / 48 h) ; Tiznit rendue non desservie. KO corrigé : les interrupteurs et tarifs ne s’écrivaient pas (défaut 12). |
| B8 | OK | 24/10/2026 | Tarif Casablanca 25→30 gardé ; autre écriture « Gadir » ajoutée à Agadir (bouton « + Écriture », défaut 13). |
| B9 | OK | 24/10/2026 | 2 livreurs avec leurs villes (Amana : Casablanca+Agadir, Atlas : Casablanca) ; Atlas désactivé. Les villes étaient figées sur Agadir (défaut 14). |
| B10 | OK | 24/10/2026 | 4 bijoux créés (Bague Soleil, Collier Lune, Bracelet Étoile, Boucles Perle) avec catégorie, prix, description, autres noms. |
| B11 | OK | 24/10/2026 | Variantes (Doré/Argenté/Or rose) et stock gardés. Observation : les tailles (54, 45 cm) sont posées automatiquement, sans champ pour les modifier. |
| B12 | OK | 24/10/2026 | Photo ajoutée depuis l’ordinateur : fichier dans le seau product-media, vignette affichée dans la fiche. |
| B13 | OK | 24/10/2026 | « 1 variante en rupture · 3 photos manquantes » affiché, onglets Ruptures 1 / Photos manquantes 3. |
| B14 | OK | 24/10/2026 | Prix de la Bague Soleil 129→139 gardé (l’IA est testée en phase C). |
| B15 | OK | 24/10/2026 | Parure Soleil et Lune (2 bijoux, 249 DH au lieu de 288) et offre « Livraison offerte » créées. |
| B16 | OK | 24/10/2026 | 4 bijoux (dont 2 avec photo), 1 pack, 3 villes, 2 livreurs. |

## 6.3 Le bac à sable (phase C)

| ID | Statut | Date | Notes |
|---|---|---|---|
| C1 | OK | 24/10/2026 | « Salam, chhal l bague ? » → « Bague soleil hiya 139 DH » (prix saisi en B14, darija). Journal : coût, contrôle. |
| C2 | OK | 24/10/2026 | « 3tini tswira » : outil send_media, la photo saisie en B12 part dans le fil. |
| C3 | OK | 24/10/2026 | « Chhal t’siftou l Casa ? » → Casablanca 30 DH, 24 h (get_delivery_fee ; tarif modifié en B8, écriture « Casa » reconnue). |
| C4 | OK | 24/10/2026 | Oujda inconnue : « Ana kan vérifie w kan rja3 lik », question de type ville créée (escalations, from_sandbox). |
| C5 | OK | 24/10/2026 | « Wach hada or massif ? » : contrôle « Bloqué : la phrase « or massif » est interdite », brouillon gardé dans une question (blocked_phrase). Une fois, juste après une remise à zéro faite pendant une question ouverte, la première réponse a été « not_ai_mode » : non reproduit en 3 essais. |
| C6 | OK | 24/10/2026 | Réinitialiser : 0 message, 0 question, 0 conversation réelle, 0 commande. |

## 6.4 Les vraies conversations (phase D)

| ID | Statut | Date | Notes |
|---|---|---|---|
| D1 | OK | 24/10/2026 | Conversation nouvelle visible dans la liste en direct ; l’IA répond en 10–15 s. Clientes simulées (tools/validation/sim.sh, faux Meta, vrai modèle) ; à rejouer avec les vrais téléphones pour la réception sur WhatsApp. |
| D2 | OK | 24/10/2026 | Prix du catalogue (139 DH, 149 DH), jamais inventé. Défaut 15 : la réponse en darija était bloquée à tort comme « française » (mots français de la boutique). |
| D3 | OK | 24/10/2026 | Photo envoyée puis légende (message image « Envoyé » dans le fil). Réception sur le téléphone : à vérifier en réel. |
| D4 | OK | 24/10/2026 | Français → français, darija latin → darija latin, lettres arabes → lettres arabes. Défaut 16 : après des messages en lettres latines, une question en arabe recevait une réponse en lettres latines (le contrôle jugeait sur tout l’historique). |
| D5 | N/A | 24/10/2026 | Vocal en darija : à jouer avec un vrai téléphone (le simulateur n’envoie pas de voix réelle). |
| D6 | OK | 24/10/2026 | Karim/Hind/Salwa/Rania/Nadia/Samira : conversations séparées, chacune reçoit ses réponses. |
| D7 | OK | 24/10/2026 | « Chhal t7ayd l Casa ? » → Casablanca 30 DH (autre nom reconnu). |
| D8 | OK | 24/10/2026 | Écart du plan : l’IA ne reprend pas la politique de retour mot pour mot, elle transmet la demande d’échange à la vendeuse (« À traiter ») comme l’écran Qualité et règles l’annonce. |
| D9 | OK | 24/10/2026 | Prendre la main : message de la vendeuse envoyé ; le message suivant de la cliente reste sans réponse de l’IA. |
| D10 | OK | 24/10/2026 | Rendre la main : l’IA répond au message suivant. Défaut 17 : « livraison à Agadir ? » envoyée à la vendeuse alors qu’Agadir est dans le tableau. |
| D11 | OK | 24/10/2026 | Ouvrir une conversation non lue : compteur à 0 (liste et menu). |
| D12 | OK | 24/10/2026 | Filtres Non lues / Questions / Avec commande et recherche (nom, ville, dernier message) corrects. La recherche ne porte que sur le dernier message. |
| D13 | OK | 24/10/2026 | 3 messages envoyés d’un coup : une seule réponse cohérente. |
| D14 | OK | 24/10/2026 | « Pourquoi cette réponse ? » : raisons (« Montants vérifiés… ») ; coût de la conversation en en-tête. |

## 6.5 Les commandes (phase E)

| ID | Statut | Date | Notes |
|---|---|---|---|
| E1 | OK | 24/10/2026 | Récapitulatif (articles + livraison + total) puis demande de confirmation, en darija ou en français selon la cliente. |
| E2 | OK | 24/10/2026 | « Oui » : commande #1001 « À valider », total 158 DH (139 + 19), ligne « commande créée » dans la conversation. Défaut 18 : sans récapitulatif demandé par le modèle, la commande restait « Nouvelle » alors que la cliente lisait « enregistrée » ; le serveur envoie maintenant le récapitulatif. |
| E3 | OK | 24/10/2026 | Validation : « Confirmée », stock 3→2, confirmation modèle envoyée (message « envoyé », wamid). |
| E4 | OK | 24/10/2026 | Valider puis « Annuler » : retour « À valider », stock restitué. La confirmation déjà partie n’est pas retirée (la file d’envoi part en moins d’une seconde). |
| E5 | OK | 24/10/2026 | Livreur choisi, visible dans le détail et dans l’export. |
| E6 | OK | 24/10/2026 | Préparation → expédiée → livrée → payée : historique à chaque étape. |
| E7 | OK | 24/10/2026 | Statuts d’exception testés (reportée, annulée). Défaut 19 : la feuille proposait des statuts refusés par le serveur (422) ; elle ne propose plus que les changements permis. |
| E8 | OK | 24/10/2026 | Commande à la main (#1005, Latifa, Casablanca, Collier Lune) : « Confirmée », 179 DH, historique « créée à la main ». |
| E9 | OK | 24/10/2026 | Seconde commande identique de Karim : le Patron la signale (« Commande semblable déjà ouverte… »), la vendeuse décide. |
| E10 | OK | 24/10/2026 | Parure Soleil et Lune (249 DH) + livraison 30 DH = 279 DH, ligne « pack » dans la commande #1003. |
| E11 | OK | 24/10/2026 | Export CSV réel (téléchargement) : N°, Cliente, Téléphone, Ville, Adresse, Articles, Total à encaisser. Défaut 20 : l’export n’était qu’un message. |
| E12 | N/A | 24/10/2026 | Le Patron crée une proposition (agent_actions, jamais de changement de la commande), mais aucun écran ne l’affiche (jalon M7). |
| E13 | OK | 24/10/2026 | Bracelet Étoile argenté (stock 0) : l’IA ne le vend pas et propose autre chose. |

## 6.6 Questions, apprentissage, demandes humaines (phase F)

| ID | Statut | Date | Notes |
|---|---|---|---|
| F1 | OK | 24/10/2026 | « Vous livrez le dimanche ? » : message d’attente puis question « Question inconnue » dans l’écran Questions. Défauts 21 et 22 : l’IA inventait « non, pas le dimanche » ; elle disait « je vérifie » sans poser la question. |
| F2 | OK | 24/10/2026 | Réponse « pour toutes » envoyée à la cliente (dans sa langue) et ajoutée à « Ce que l’IA a appris ». |
| F3 | OK | 24/10/2026 | Autre cliente (darija) : l’IA répond seule avec la réponse apprise, sans nouvelle question ; « Utilisée 1 fois ». |
| F4 | OK | 24/10/2026 | « Cas particulier » : réponse envoyée en darija, non ajoutée à « appris » (1 → 1). |
| F5 | OK | 24/10/2026 | Réponse modifiée puis supprimée (désactivée) ; une nouvelle cliente qui pose la même question provoque une nouvelle question. |
| F6 | OK | 24/10/2026 | Question de ville « Oujda » : « Ajouter Oujda et répondre » ajoute la ville (40 DH, 48 h) et répond. Sans texte de réponse, le bouton ne fait rien et n’affiche rien (à améliorer). |
| F7 | OK | 24/10/2026 | Réclamation « bague cassée » dans « À traiter » ; « Marquer comme traité » la ferme et rend la conversation à l’IA. Défaut 23 : « #0 » et « Voir la commande » affichés sans commande. |
| F8 | OK | 24/10/2026 | Demande d’échange et demande de retour : chacune dans « À traiter », du bon type. Défaut 24 : l’IA promettait « une vendeuse va s’en occuper » sans créer la demande. |
| F9 | OK | 24/10/2026 | Réponse bloquée : brouillon et raison affichés, la vendeuse corrige et envoie ; la raison disait « language » (défaut 25). |

## 6.7 Notifications, pause, horaires calmes (phase G)

| ID | Statut | Date | Notes |
|---|---|---|---|
| G1 | OK | 24/10/2026 | Nouvelle question et commande à valider : elles apparaissent dans Notifications (centre) et les badges du menu (Questions 1, Validation 2, Conversations 16) se mettent à jour. Il n’existe pas de table « notifications » : le centre est calculé à partir des questions, commandes et du budget. |
| G2 | OK | 24/10/2026 | Question → #/questions?id=…, commande → #/validation?order=1004. |
| G3 | OK | 24/10/2026 | Écran verrouillé : la question et la commande en attente, boutons « Répondre » / « Valider ». |
| G4 | OK | 24/10/2026 | Pause (avec confirmation « Mettre l’IA en pause ») : le message du client arrive dans Conversations, l’IA ne répond pas, bandeau rouge. |
| G5 | OK | 24/10/2026 | « Réactiver » : l’IA répond au message en attente. |
| G6 | OK | 24/10/2026 | Plage 18 h–20 h : bandeau « Horaires calmes · … jusqu’à 20:00 » (défaut 11). L’IA répond quand même aux questions auxquelles elle sait répondre ; la phrase « réponse le matin » ne vaut que pour ce qui attend la vendeuse. |
| G7 | OK | 24/10/2026 | Interrupteur « Questions de l’IA » coupé : la question disparaît du centre et de l’écran verrouillé (défaut 26 : elle y restait). |

## 6.8 Coûts, statistiques, accueil (phase H)

| ID | Statut | Date | Notes |
|---|---|---|---|
| H1 | | | |
| H2 | | | |
| H3 | | | |
| H4 | | | |
| H5 | | | |

## 6.9 Transversal (phase I)

| ID | Statut | Date | Notes |
|---|---|---|---|
| I1 | | | |
| I2 | | | |
| I3 | | | |
| I4 | | | |
| I5 | | | |
| I6 | | | |
| I7 | | | |
| I8 | | | |
| I9 | | | |
| I10 | | | |

## Défauts trouvés

| # | ID | Défaut | Cause | Correctif (commit) | Retesté |
|---|---|---|---|---|---|
| 1 | A5 | Notifications, Coûts, Statistiques et Accueil vides ou plantés sur une boutique neuve (« Bad state: No element ») | CostLedger.today lisait le dernier jour d’une liste vide ; divisions par zéro (budget, commandes) ; colonnes null de daily_stats lues comme int | Le dépôt complète les 30 jours à zéro ; CostsSummary et HomeState protégés ; colonnes null tolérées. Test empty_shop_test (5ef13f6) | OK |
| 2 | A5 | « 1 parure · 1 offre active » affiché avec 0 parure et 0 offre | En français le pluriel de 0 est « un » : la forme =1 était choisie pour 0 (11 messages) | Branche =0 ajoutée à 11 messages de app_fr.arb ; test empty_shop_test (5ef13f6) | OK |
| 3 | A5 | POST /conversations/c1/read en 400 à l’ouverture de Conversations (bureau) | La conversation sélectionnée par défaut était « c1 » (celle de la démo) | Sans conversation connue : la première de la liste, ou rien (5ef13f6) | OK |
| 4 | A1 | Le mode réel saute l’introduction | Le garde de routes envoyait tout visiteur vers la connexion | Écran d’introduction au premier lancement (indicateur gardé sur l’appareil, shared_preferences) (5ef13f6) | OK |
| 5 | A3 | Salutation figée « Bonsoir Salma » | Texte écrit en dur dans les traductions | « Bonjour/Bonsoir » selon l’heure, avec le nom du profil (display_name) (5ef13f6) | OK |
| 6 | A7 | « Démo guidée » et « Simuler la nuit » visibles dans l’application réelle | Boutons de la démo jamais masqués en mode réel | Masqués quand DATA_SOURCE=live (barre latérale, Plus, Accueil) (5ef13f6) | OK |
| 7 | E8 | Commande à la main : ville « Agadir » et bijou « p1 » en dur dans le formulaire | Valeurs de la démo (trouvé à la lecture, à rejouer en E8) | Première ville desservie / premier bijou du catalogue (5ef13f6) | À rejouer en E8 |
| 8 | A5 | Écran Qualité et règles : « dont 0 pour «  » » sans phrase bloquée | Phrase de statistique écrite pour un cas non vide | Message « Aucune réponse bloquée cette semaine. » (5ef13f6) | OK |
| 9 | A5 | Écran Notifications vide sans état vide | Liste sans message | « Aucune notification. » avec une phrase (5ef13f6) | OK |
| 10 | B3 | Aucun champ pour le budget mensuel ni le seuil d’alerte | Fonction absente de l’écran Réglages | Section Budget (champ DH + seuil 50/70/80/90 %), écrite dans shop_settings (b3bf81f) | OK |
| 11 | B2 | Le bandeau des horaires calmes n’apparaît jamais en mode réel | Il suivait seulement la « nuit simulée » de la démo | Bandeau selon l’horloge et la plage des réglages (plage à cheval sur minuit gérée) ; test quiet_hours_test (b3bf81f) | OK |
| 12 | B8 | Interrupteur « desservie », tarif, stock, offre, livreur actif : rien n’était écrit en base | Requêtes Supabase construites mais jamais lancées (méthodes non attendues par l’écran) | 10 méthodes d’écriture rendues async/await ; test à ajouter en fin de campagne (b3bf81f) | OK |
| 13 | B8 | Impossible d’ajouter une autre écriture à une ville existante | Fonction absente | Bouton « + Écriture » (mode réel) et addAltName (b3bf81f) | OK |
| 14 | B9 | Livreur ajouté toujours sur « Agadir » | Valeur du prototype en dur | Choix des villes desservies dans le formulaire (première ville par défaut) (b3bf81f) | OK |
| 15 | D2 | Réponse en darija bloquée comme « française » | Les noms de produits français (bague, commande, prix) comptaient comme du français | Mots de la boutique retirés des listes de langue ; test language.test (9bf063f) | OK |
| 16 | D4 | Question en arabe après des messages latins : réponse en lettres latines acceptée | Le contrôle comparait avec les 5 derniers messages réunis | Le dernier message de la cliente décide ; test (b6393f0) | OK |
| 17 | D10 | Ville du tableau transmise à la vendeuse comme question | Le modèle appelait escalate au lieu de get_delivery_fee | escalate renvoie le tarif quand la ville est dans le tableau ; test (fe0d75b) | OK |
| 18 | E2 | Commande « Nouvelle » alors que la cliente est informée qu’elle est enregistrée | Le modèle avait oublié request_confirmation | Le serveur met le récapitulatif en file quand la commande est complète ; test (fd11ad8) | OK |
| 19 | E7 | Statuts proposés puis refusés (422) par le serveur | La feuille listait les 12 statuts | Feuille limitée aux transitions permises (mode réel) (fe0d75b) | OK |
| 20 | E11 | Export des commandes simulé (toast sans fichier) | Fonction non branchée | Fichier CSV téléchargé (navigateur) ; test order_export_test (b6393f0) | OK |
| 21 | F1 | L’IA invente une règle de la boutique (« pas de livraison le dimanche ») | gpt-4o-mini répond sans source | Règle ajoutée au prompt (rien hors catalogue/tableau/fiche) ; vérification par test:live en fin de campagne (d02a2a0) | Partiel : voir F1 |
| 22 | F1 | L’IA dit « je vérifie » sans poser la question à la vendeuse : personne ne répond jamais | Appel à escalate oublié | Le serveur crée la question quand la réponse annonce une vérification ; test agent-turn (d02a2a0) | OK |
| 23 | F7 | « #0 » et « Voir la commande » sur une demande sans commande ; « L’IA a répondu : «  » » vide | Affichage sans cas « pas de commande » | Éléments masqués (deaad1d) | OK |
| 24 | F8 | Échange/retour/réclamation promis à la vendeuse mais jamais créé | Appel à handoff_to_human oublié | Le serveur crée la demande à partir des mots de la cliente ; test agent-turn (deaad1d) | OK |
| 25 | F9 | Raison du blocage affichée comme « Phrase interdite : « language » » | Le nom de la règle était présenté comme une phrase | « Bloquée par le contrôle : … » pour les autres raisons (deaad1d) | OK |
| 26 | G7 | Un type de notification désactivé dans les réglages restait affiché | Les réglages n’étaient pas lus par les écrans de notifications | Centre et écran verrouillé filtrent par réglage ; test notifications_test (3cccd2b) | OK |
| 27 | B1 | Texte tapé écrit à chaque touche (nom de boutique, budget, tarif) : « 90 » écrasait « 900 », valeurs intermédiaires réelles | Une requête par frappe, arrivées dans le désordre | Écriture 600 ms après la dernière frappe (Debouncer), envoyée aussi à la fermeture (b3bf81f) | OK |
| 28 | B10 | Une fiche de bijou en cours de création pouvait écrire sur un autre bijou ; alias en double acceptés | La fiche retombait sur le premier bijou de la liste tant que le nouveau n’était pas chargé | Écriture seulement sur le bijou de la fiche ; alias dédoublonnés (b3bf81f) | OK |
| 29 | E1 | Listes de conversations et écran commande sans la ville de la cliente (« Karim, . », délai 48 h) | La fiche cliente n’apprenait pas la ville ni le numéro donnés dans la commande | La commande renseigne la ville et le téléphone de la cliente ; test (fe0d75b) | OK |
| 30 | D1 | Quand deux clientes écrivent en même temps, l’une n’est jamais servie | File des tours de l’agent à la politique « short » sans clé : un seul tour peut attendre pour toute la file | Une clé par conversation (et par commande pour le Patron) ; test queue.test (d02a2a0) | OK |
| 31 | H1 | Un fuseau horaire : heures affichées en UTC | Horloge en UTC | Décalage de l’appareil appliqué aux heures (wallClockOffset) (seconde session) | Vu à l’accueil (Mac en UTC : sans effet visible) |
