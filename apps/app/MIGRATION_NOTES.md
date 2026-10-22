# Notes de migration — prototype → Flutter (M5)

> Tenu à jour à chaque étape du [brief](../../docs/prototype-to-flutter-migration.md) (§9). Écarts, choix techniques non triviaux, erreurs trouvées dans les sources, questions pour le vendeur.

## Choix techniques

| Sujet | Choix | Raison |
|---|---|---|
| Polices | Fichiers de `design-system/fonts/` (`.woff2`) convertis en `.ttf` avec fonttools, rangés dans `assets/fonts/` sous les noms de famille de `CodText` | Embarqués, hors ligne, identiques au design system |
| Polices variables | Instrument Sans, Newsreader et Noto Naskh Arabic instanciées en graisses **statiques** (400, 500, 600, 700 ; Newsreader 400 à 600) | Flutter n'applique pas `fontWeight` à l'axe `wght` d'une police variable : sans instances statiques, les titres et libellés en 600 s'afficheraient en 400 |
| IBM Plex | Sans Arabic et Mono seulement décompressées (`.woff2` → `.ttf`), données inchangées | Licence OFL avec nom réservé « Plex » : pas de version modifiée |
| Licences | `assets/fonts/licenses/*-OFL.txt`, copiées du dépôt officiel google/fonts, embarquées comme assets | Exigence de la licence SIL OFL 1.1 |
| Thème | `lib/theme/cod_theme.dart` copié tel quel depuis `design-system/assets/Export/`, exclu de `flutter analyze` | Fichier généré, jamais édité à la main (voir « Sources » ci-dessous) |
| Thème au démarrage | Clair (`ThemeMode.light`) | Le prototype s'ouvre en clair ; la bascule viendra avec les états transverses (étape 7) |
| Traduction | ARB `lib/l10n/app_fr.arb` (modèle) et `app_ar.arb` (partiel) ; fichiers générés dans `lib/l10n/` et commités | Français d'abord, structure prête pour l'arabe |
| Web | Toujours construire avec `flutter build web --no-web-resources-cdn` | Sans cette option, CanvasKit est chargé depuis le CDN de Google : contraire à « aucun appel réseau ». Vérifié : 0 requête hors de l'application |
| Tokens manquants | `lib/theme/cod_tokens.dart` : ombres, anneau de focus, tailles, mise en page, points de rupture et opacités transcrits de `tokens.json` (absents de `cod_theme.dart`), plus `CodProto` pour les dimensions du prototype hors échelle | Aucune valeur en dur dans les écrans |
| Seuil mobile / bureau | **1024 px** (`CodBreakpoint.desktop`) | Largeur où le design system passe à la barre latérale (validé le 21/10) |
| Focus | Anneau or pour le focus clavier seulement (`:focus-visible`) ; les champs le montrent à chaque focus, comme `.inp:focus` du prototype | Fidèle au prototype |
| Chargement | `CodSpinner` (anneau 18 px, un quart ouvert, 700 ms, fixe si « réduire les animations ») plutôt que l'indicateur Material | Rendu du design system |
| Illustrations | Recolorées en sombre à l'affichage (`ColorMapper` de flutter_svg : chaque couleur du fichier → son token) | Les fichiers n'existent qu'en couleurs claires |
| Toasts | `codToastProvider` (Riverpod) : un seul à la fois, 3,8 s, 5 s avec la barre d'annulation ; `CodToastHost` au-dessus de l'application | Comme `toast()` du prototype |
| Galerie | Page interne `/galerie` : chaque composant dans tous ses états, clair et sombre côte à côte sur bureau | Contrôle de l'étape 1 ; à masquer avant la production (M8) |
| Données | 11 interfaces de dépôt (`lib/data/repositories/`) qui exposent des `Stream` ; une seule base en mémoire (`MockStore`) partagée par les implémentations `Mock…` ; injection par Riverpod (`lib/data/providers.dart`) | Les écrans ne connaissent que les interfaces ; Supabase et l'API les remplaceront sans toucher aux écrans |
| Port des données | Tableaux du prototype recopiés à l'identique ; `rnd`, `buildProducts`, `mkOrder`, `buildConvs` et `COSTS` portés comme fonctions | Vérifié valeur par valeur : `tools/prototype-viewer/export-data.mjs` exporte l'état initial du prototype, `test/data/prototype_parity_test.dart` le compare aux données simulées |
| Horloge | `clockProvider`, fixé au mercredi 21 octobre 2026 à 21:42 ; heures de la boutique stockées en UTC | Aucun décalage de fuseau ni d'heure d'été ; la démo avance l'horloge |
| Âges et heures | Calculés depuis l'horloge (« il y a 2 h 40 », « hier », « 21:33 ») au lieu des libellés écrits à la main | Les questions de l'IA et les demandes « À traiter » reçoivent l'heure qui redonne exactement leur libellé (« il y a 2 h » : 19:42) |
| Textes de l'application | Historique des commandes, lignes système des conversations, activité de l'accueil, statuts, métaux : **types** dans les données, phrases dans les ARB (`lib/ui/labels/`) | Traduisibles en arabe. Ce qu'écrivent la cliente, l'IA ou la vendeuse (messages, « pourquoi », résumés, fiches) reste une donnée |
| Séparateur de milliers | **U+00A0** (espace insécable) au lieu de U+202F | U+202F manque dans les sous-ensembles de polices : Flutter web irait chercher une police de secours sur Internet. Écart visuel de quelques dixièmes de pixel sur « 1 500 DH » |
| Espaces insécables | U+00A0 avant « : », dans « » et entre un nombre et son unité, dans les textes ARB | Typographie française ; le prototype met des espaces simples |
| Identifiants créés | Compteurs (`L8`, `p9`, `o4`, `cr3`, `km1`) au lieu de `Date.now()` | Données déterministes, tests reproductibles |
| Adresses | 24 écrans, une adresse chacun en français (`/commandes/1045`, `/catalogue/p1`, `/a-traiter`…) ; `AppScreen` (`lib/app/screens.dart`) les liste avec leur icône, leur libellé et leur entrée de barre | Retour du navigateur sur le web, liens directs |
| Aller / empiler | Barre latérale et barre du bas : `go` (nouvel historique, comme `tab()`) ; écrans ouverts depuis un autre (liste « Plus » sur mobile, « Tout voir »…) : `push`, avec la flèche de retour (comme `go()` et `canBack`) | Le retour ramène à l'écran précédent, y compris dans l'historique du navigateur (`optionURLReflectsImperativeAPIs`) |
| Barre latérale | 268 px ; 76 px (icônes seules, badges de 16 px, infobulle) sur « Commandes » comme `.rail` du prototype ; le pied (démo, thème, langue, nuit) reste en bas et la barre défile quand la fenêtre est basse | Fidèle au prototype ; carte « IA active » de 44 px (mesurée sur le prototype, un peu moins que son CSS) |
| Badges | `navBadgesProvider` : questions, à valider, conversations non lues, demandes « À traiter », alertes du catalogue (rupture ou photo manquante), réponses apprises ; calculés depuis les flux, donc à jour partout | Comme `renderVals()` ; rouge pour ce qui attend la vendeuse, gris sinon (`nb`) |
| Bandeaux globaux | `GlobalBanners` au-dessus de chaque écran : pause (avec « Réactiver »), horaires calmes (jusqu'à l'heure des réglages, 08:00), hors ligne (état « erreur » des listes) | Comme le prototype |
| Pause de l'IA | Réactiver : immédiat ; mettre en pause : feuille de confirmation puis bandeau et toast | Comme `togglePause()` |
| Préférences d'affichage | Thème, langue (arabe = tout l'interface en droite à gauche), nuit simulée et état des listes dans des fournisseurs (`app_state.dart`) | Sortent de la barre latérale et de « Plus » ; le thème et la langue s'appliquent à toute l'application |
| Icône « soleil » | Absente des 73 icônes du design system mais utilisée par le prototype (bascule de thème) : dessinée dans la même grille, rangée dans `assets/icons/extra/` | À proposer au design system |
| Icônes du prototype | `assets/icons/extra/` : neuf icônes absentes du design system (soleil, sac, grille, lecture dans un cercle, cadenas, pièce, flèches circulaires, document, moins), onze que le prototype dessine autrement (conversation, boîte, IA, double coche, étiquette, curseurs, graphique, mégaphone, téléphone barré, image, livre) et quatre pour plus tard (suivant, cadeau, tendance, WhatsApp), tracées dans la même grille | Le prototype gagne ; à signaler au design system |
| Sens du texte | `dir="auto"` du prototype : `CodAutoText` donne au texte écrit par une cliente ou par l'IA le sens de son premier caractère fort ; les montants et pourcentages sont isolés en gauche-à-droite seulement en arabe (`context.ltr`) | Un texte français reste à gauche dans l'interface arabe ; « 129 DH » garde son ordre |
| Chiffres du jour | Commandes = 14 + celles créées depuis le lancement (démo, saisie manuelle) ; chiffre du jour = 2 086 DH + leur total | Le prototype compte au plus une commande ajoutée (`id === 1049`) ; ici toutes |
| Conversations | Desktop : liste (380 px) et conversation côte à côte, `/conversations` montre celle de Khadija (comme `convId` du prototype) ; mobile : la liste, puis la conversation comme écran à part (flèche de retour) ; ouvrir une conversation depuis la liste la remplace (pas de pile), depuis l'accueil elle s'empile | Comme `openConv()` |
| Lecture | Afficher une conversation la marque lue (`markRead`), liste et compteurs se mettent à jour | Comme `openConv()` |
| Fil de messages | Liste inversée : la conversation s'ouvre sur le dernier message et reste collée en bas ; bulles à 84 % (mobile) ou 62 % (bureau) de la largeur du fil, chacune se rétrécit à son texte | Comme `.body.rev` et `.msg` |
| Photos | Dessins au trait du prototype (`CodJewelArt`) à la place des vraies photos, dans la couleur de la finition | À remplacer par les vraies photos (M5 suite) |
| Questions de l'IA | Adresse `/questions?id=e2` (la question à ouvrir, sinon la première) ; la rédaction (position, texte, choix de portée, tarif, délai) vit dans un fournisseur et repart à zéro à chaque ouverture ou envoi (`openEsc`) ; le délai tapé (« 48 h », « 2 jours ») est converti en heures | Comme `openEsc()` / `sendEsc()` ; le tarif vide ou nul retombe sur 25 DH comme le prototype |
| Validation | Adresse `/validation?order=1043` (la commande à montrer en premier, sinon la plus ancienne) ; la file est celle des commandes « À valider », de la plus ancienne à la plus récente, celles remises à plus tard à la fin (`validationQueueProvider`) ; « Valider » envoie la carte au loin en 380 ms (`CodProto.flyAway`), valide, puis propose « Annuler » pendant 5 s (retire la confirmation envoyée) ; un second appui pendant le vol est ignoré | Comme `vl`, `vskip`, `vfocus` et `fly` du prototype |
| Validation sur bureau | Carte et conversation côte à côte (conversation de 560 px de haut, 9 derniers messages en bulles compactes) ; le pied avec les boutons est limité à 640 px | Comme `.vwrap` du prototype |
| Adresse de livraison | `Order.address` : l'adresse donnée dans la conversation, vide tant que la cliente n'a donné que celle du récapitulatif (« Adresse complète dans le récapitulatif · Agadir ») | Seule la commande #1049 de la démo (étape 8) en aura une |
| Boutons | `CodButton.horizontalPadding` remplace la marge latérale de la taille (lien aligné sur le contenu voisin, libellé long dans une cellule étroite) | Besoin du prototype : « Plus tard », « Annuler la commande » |
| Commandes | Onglets « Bloquées » et 12 statuts (« À valider » à l'ouverture), tri par âge (les plus récentes d'abord, à égalité l'ordre des données) ; « Bloquées » = hors parcours (injoignable, reportée, doublon), à valider depuis plus de 2 h, expédiée depuis plus de 4 000 min ; mobile : liste de cartes ; bureau : tableau de 7 colonnes (`GROUPS`) | Comme `decoOrder`, `rvOrders` et `KB` du prototype |
| Glisser-déposer | `Draggable` à la souris, `LongPressDraggable` sur écran tactile (qui défile) ; la colonne reçoit la commande : statut du groupe (« Livrée · Payée » donne « Livrée »), « Exceptions » ouvre « Changer le statut » | Comme `drop` du prototype ; pas de surbrillance de la colonne, le prototype n'en a pas |
| Anneau doré | `CodHighlight` : anneau de 3 px `accent` qui tient 70 % de 2,6 s puis s'efface ; `highlightedOrderProvider` garde la dernière commande modifiée ou créée ; aucune animation avec « réduire les animations » | Comme `.hl` |
| Puces | 44 px de hauteur de mise en page (36 visibles et 4 px de zone tactile de chaque côté) ; les bandes d'une seule rangée enlèvent 4 px à leurs marges et `CodChipWrap` rapproche les rangées de 2 px | Le prototype ajoute la zone tactile par un pseudo-élément hors mise en page, ce que Flutter ne permet pas |
| Feuilles | Sur mobile, par-dessus la barre du bas (navigateur racine) ; sur bureau, 88 % de la hauteur au plus ; les marges défilent avec le contenu | Comme `.sheet` |
| Logo de la barre latérale | Le dessin du prototype (bulle pleine, anneau, gemme) au lieu du symbole du design système (contour) ; `CodAppMark` | Le prototype gagne |
| Catalogue | Filtres Tous, Ruptures, Photos manquantes, types (Bracelets = bracelets + joncs) avec compteurs ; grille de 2 colonnes (mobile) ou 4 (bureau) à 12 px d'écart, les tuiles d'une rangée prennent la hauteur de la plus haute ; « Packs et offres » compte les parures du catalogue et les offres actives non terminées | Comme `rvShop` ; états chargement (4 squelettes de 230 px), vide, erreur |
| Fiche bijou | Chaque modification (nom, type, prix, description, noms alternatifs, stock) est enregistrée aussitôt, « Enregistrer » ne fait que confirmer ; un prix vide vaut 0 DH ; les lignes de variantes passent à la ligne comme le `flex-wrap` du prototype (largeur du texte mesurée) | Comme `updProduct` ; le prototype enregistre à la sortie du champ, ici à chaque frappe |
| Packs et offres | Parures : prix, somme des bijoux séparés, économie en `accent` ; la première parure et une parure créée ont le contour doré ; offres : état Terminée, Programmée, Active ou Désactivée calculé depuis les dates et l'interrupteur ; « Créer une offre » prend deux dates jour/mois de l'année en cours (la fin avant le début passe à l'année suivante) | Comme `rvShop` ; le prototype garde le texte tapé |
| Villes et livraison | Le tarif se modifie sur place à chaque frappe (vide = 0 DH) ; le délai tapé (« 48 h », « 3 jours ») est converti en heures ; la demande d'une cliente (question « ville inconnue ») est en tête du tableau et ouvre le formulaire prérempli (25 DH) | Comme `CI` du prototype |
| Lignes qui passent à la ligne | `CodWrapRow` : comme un `flex-wrap` du prototype, une pièce « qui grandit » prend la place restante de sa ligne et les autres passent à la ligne suivante quand elles ne tiennent plus ; sert aux variantes et aux villes | `Wrap` de Flutter ne sait pas faire grandir un enfant |
| Réglages de l'IA | Chaque changement est enregistré aussitôt (nom de la boutique à chaque frappe) ; l'interrupteur du haut passe par la confirmation de pause de la barre latérale ; les heures des horaires calmes se choisissent dans une liste de 24 heures (`CodSelect`) | Comme `rvAI` du prototype |
| Qualité et règles | Les trois champs sont enregistrés à chaque frappe, « Enregistrer » ne fait que confirmer ; la fiche s'arrête à 1 000 caractères (compteur « n / 1 000 » avec séparateur de milliers) ; l'aperçu répond en darija quand la fiche promet « 6 mois », sinon il montre ses 90 premiers caractères ; une phrase interdite est coupée aux espaces avant d'être ajoutée (un texte vide n'ajoute rien, Entrée ajoute) ; retirer une phrase retire toutes ses copies ; la puce de la phrase d'une réponse bloquée a l'anneau doré ; deux colonnes 3 : 2 sur bureau, l'une sous l'autre sur mobile ; « Voir la file « À traiter » » ouvre l'écran « À traiter par un humain » (encore vide, étape 6) | Comme `RU` de `rvAI` |
| Ce que l'IA a appris | La recherche (dans la question et la réponse, sans tenir compte des majuscules) reste quand on quitte l'écran ; le compteur de la barre compte toutes les réponses ; une réponse se corrige sur place, une à la fois ; supprimer garde la réponse pour l'annulation de 5 s, qui la remet en tête de liste ; la dernière réponse retenue a l'anneau doré et « Nouveau » | Comme `LE` de `rvAI` |
| À traiter par un humain | Les demandes faites disparaissent de la file ; les compteurs des filtres, de la barre latérale et de l'accueil ne comptent que les demandes ouvertes ; « Prendre la main » ne rend pas à l'IA une conversation déjà en main (`toggleHand` partagé avec le pied de la conversation) ; « Marquer comme traité » remet la conversation à l'IA ; la file vide, quel que soit le filtre, affiche « Rien à traiter. » avec une coche verte ; l'ancienneté est calculée depuis l'horloge | Comme `HU` de `rvOrders` |
| Détail d'une commande | Une adresse qui ne désigne aucune commande montre la plus récente ; le parcours (6 barres) remplit les barres jusqu'à l'étape courante, une commande hors parcours en remplit autant que sa carte, dans la couleur de son statut, avec sa note ; les noms d'étape ne rétrécissent pas : un nom plus large que sa cellule déborde des deux côtés et ne passe à la ligne qu'à un espace (`fit-content`) ; « 2e commande · 1 livrée » compte les autres commandes de la cliente et ses commandes livrées ou payées ; le coût est réparti 30 % IA et 70 % WhatsApp, sauf une commande venue d'une pub (WhatsApp gratuit) ; choisir le livreur déjà choisi ne change rien ; la barre du bas propose « Valider la commande » (À valider) ou « Passer à … » (statut suivant) | Comme `OD` de `rvOrders` |
| Livreurs et export | Les colis en cours d'un livreur sont les commandes « En préparation » ou « Expédiée » qui lui sont confiées ; un nouveau livreur démarre sur Agadir avec son nom pour contact ; sans nom, le bouton ne fait rien (comme le prototype) ; le tableau montre les quatre premières commandes confirmées, ses colonnes se partagent la largeur au prorata de leur contenu comme la mise en page automatique d'un navigateur ; le fichier est simulé : un toast annonce `commandes-21-10.csv` ou `.xlsx` | Comme `CO` de `rvShop` |
| Bac à sable | La conversation de test reste quand on quitte l'écran, jusqu'à « Réinitialiser » ; la réponse arrive 1,1 s après l'envoi et un message envoyé pendant ce temps prend la place du précédent (seul le dernier reçoit une réponse) ; `answerInSandbox` suit les règles de `sbSend` dans l'ordre : or massif, échange, ville nommée (Tiznit, Guelmim, Essaouira), ville du tableau, prix de la bague, réponse apprise, sinon question inconnue ; les mots de l'IA (darija) sont écrits avec des espaces simples comme dans les données, le journal et les notes ont la typographie de l'application ; le journal liste le plus récent en haut ; sur mobile deux onglets « Discussion » et « Journal de l'IA · n » | Comme `sbSend` et `SB` du prototype |
| Notification (push) | `pushProvider` : une seule à la fois, 5,6 s, un appui l'ouvre et la ferme ; pendant les horaires calmes elle n'apparaît pas et un toast dit qu'elle est gardée jusqu'à l'heure de fin ; en haut à droite (380 px) sur bureau, sur toute la largeur en haut sur mobile ; servira à la démo (étape 8) | Comme `push()` du prototype |
| Coûts | Le mois est la somme des jours du mois en cours plus ce que les actions du jour ont ajouté (modèles WhatsApp de validation) ; la projection est le rythme des jours écoulés sur le mois entier, « sous le budget » ou « au-dessus du budget » selon le résultat ; les barres ont toutes la même échelle (le plus cher des 30 jours = 140 px) et montent depuis leur pied à l'apparition ; la barre choisie reste quand on quitte l'écran ; les trois conversations les plus coûteuses sont celles qui ne bénéficient pas d'une fenêtre gratuite | Comme `CS` de `rvTrack` |
| Statistiques | Les huit chiffres viennent des chiffres de la boutique (fixes dans le prototype) ; seuls le nombre de conversations et les courbes suivent la période de 7 ou 30 jours ; un changement est vert quand il est bon (temps de réponse et retours en baisse, autres en hausse), rouge sinon ; les courbes ont l'échelle du plus chargé des 30 jours | Comme `STA` de `rvTrack` |
| Notifications | La liste se déduit de l'état : une ligne par question en attente, par commande à valider, plus le budget ; ce qui est traité disparaît ; « Écran verrouillé » ouvre l'écran de verrouillage (étape 7) | Comme `NO` de `rvTrack` |
| Icônes | Les 56 glyphes de la table `IC` du prototype remplacent ceux du design système (fichiers dans `assets/icons/extra/`) ; `npm run icon-diff` dans `tools/prototype-viewer/` les compare un à un (pixels différents : 0) | Le prototype gagne |
| Champs de texte | `CodTextField` n'utilise plus le décorateur de champ de Flutter (`InputDecoration`) : il posait le texte 4 px plus haut qu'un navigateur dans une ligne de 22 px. Les marges, le texte du champ vide, la zone tactile (toute la boîte) et le curseur de texte sont dessinés par le composant ; une ligne seule est centrée dans la hauteur demandée (48 px, 44 px pour le tarif d'une ville) et descendue d'1 px comme le fait Chrome pour un `input` ; la limite de `maxLength` est appliquée | Lignes de pixels du texte identiques à celles du prototype (mesurées sur 4 champs) |
| Lignes de liste | `CodRowBox` : 56 px au moins, règle du bas comprise (`border-box`), dessinée par la ligne sauf la dernière de la liste (`CodListScope`) | Le séparateur ajouté entre deux lignes les faisait de 57 px |
| Tests de widgets | Lire un flux de dépôt avec `.first` dans un `testWidgets` bloque la fin du test : on passe par un fournisseur (`latest()` dans `test/helpers.dart`) | Piège de `FakeAsync` |
| Démo guidée | Les boutons existent (barre latérale, « Plus ») et affichent « La démo guidée arrive bientôt. » | Scénario à l'étape 8 |
| Chiffres en arabe | Seuls les textes que le prototype marque `.kpi`, `.price`, `.num` ou `.ltr` sont isolés de gauche à droite : `context.ltr` pour un texte entier, `context.ltrIn` pour le seul chiffre d'une phrase (« 86 % » dans « 86 % gratuites ») ; les autres suivent l'algorithme bidirectionnel comme dans le navigateur (« Alerte à 80 % » compris) ; en français aucune marque n'est ajoutée | Comme `[dir=rtl] .kpi, .price, .num, .ltr { direction: ltr; unicode-bidi: isolate }` du prototype |
| Dates | Formatées en français quelle que soit la langue (`textLocale`) : elles sont écrites dans des phrases qui restent en français en arabe | Le prototype écrit « mercredi 21 octobre » dans les deux langues |

## Composants : le prototype gagne sur le design system

Les composants portent les noms et les variantes du design system, mais reprennent les dimensions du prototype quand elles diffèrent de `bundle.css` (la parité de l'étape 9 se mesure sur le prototype).

| Composant | Prototype (appliqué) | Design system |
|---|---|---|
| Champ | 48 px, marge 14, anneau or au focus, libellé 14/600 | 44 px, marge 12, contour `brand-secondary`, libellé 13/600 |
| Puce | 36 px, contour `border`, compteur en texte (opacité 0,75), pas de survol | 32 px, contour `border-strong`, compteur en pastille |
| Bouton `small` | 44 px (texte 13, marge 12) | 32 px |
| Bouton `large` | 56 px, rayon 14, pleine largeur | 52 px, rayon 10 |
| Bouton `outline` (`btn-s`) | Survol `surface-sunken` | Voile `surface-hover` |
| Feuille du bas | Rayon 20, marges 8 / 16 / 28 ; sur bureau, modale de 520 px | Rayon 16 |
| Toast | Rayon 14, ombre 3, icône coche, action blanche soulignée | Rayon 10, ombre 2, icône d'état colorée, action or |
| Contrôle segmenté | Rayon 12, marge 4, boutons de 40 px | Rayon 10, marge 3, 38 px |
| Badge | Graisse 600 | 700 |
| Avatar | Texte 14 ; 7 teintes (une par cliente, comme les données du prototype) | 15 ; 5 teintes |
| Bandeau « pause » | `danger-soft` / `danger` | `warning-soft` + contour `warning` |
| États vide et erreur | Icône de 24 px (atténuée, `danger` pour l'erreur) ; l'illustration reste possible | Illustration |
| Carte | Ombre 1 même statique | Sans ombre si statique |

Non implémentés, car aucun écran du prototype ne s'en sert : onglets soulignés (Tabs), indicateur de connexion (States), tiroir latéral.

## À décider plus tard

| Étape | Sujet | Proposition |
|---|---|---|
| 6 | Bac à sable : la simulation des réponses (`sbSend`) | Portée avec l'écran, à l'étape 6 |
| 8 | Données de la démo (conversation de Rania `c0`, question `e0`, commande `#1049`) | Portées avec le scénario, à l'étape 8 |
| 9 | Alignement des chiffres en arabe | Dans le prototype, `direction: ltr` sur un bloc qui prend toute la largeur l'aligne aussi à gauche (contact d'un livreur, téléphone d'une cliente, heure du journal du bac à sable, ligne « #1045 · confirmée… » de la validation) ; seuls les `.kpi` sont remis à droite. L'application garde ces lignes à droite | Mesurer chaque cas dans le prototype à l'étape 9 et aligner de la même façon |
| 3 | Écrans d'accueil (bienvenue, connexion, verrouillage) | Hors du cadre de l'application (ni barre latérale ni barre du bas) ; pour l'instant un bouton « Ouvrir COD Agent » | Contenu aux étapes 4 et 7 |

## Écarts relevés dans les sources

Relevés en faisant tourner le prototype dans la visionneuse locale ([`tools/prototype-viewer/`](../../tools/prototype-viewer/)) : les 17 écrans du bureau, les 11 parcours et la démo guidée passent en tests Playwright.

| # | Où | Écart | Ce que je fais |
|---|---|---|---|
| 1 | Barre latérale | 268 px dans le prototype (`.side`), 248 px dans le design system (`sidebar-w`) et sur la capture `bureau-accueil.png` (les autres captures sont à 268 px) | Le prototype gagne (règle du brief) : 268 px, sauf avis contraire |
| 2 | Fiche bijou, bureau | La variante sans photo est signalée par le bouton « Ajouter la photo » ; le message « Photo manquante pour cette variante. L'IA ne peut pas l'envoyer. » du composant VariantEditor n'y apparaît pas | Reproduire le prototype |
| 3 | Bac à sable | « Bghit nbeddel l'bague » affiche « Conversation placée dans « À traiter par un humain » », mais la file « À traiter par un humain » ne change pas (le compteur reste à 3) | Reproduire le prototype ; question ci-dessous |
| 4 | Kanban, bureau | 7 colonnes dans le prototype (« Livrée · Payée » regroupées, « Exceptions »), 11 dans la fiche ScreenKanban du design system | Le prototype gagne |
| 5 | Plan de développement / brief | Le plan prévoit `supabase_flutter`, l'authentification et le temps réel en M5 ; le brief les exclut (données simulées, aucun réseau) | Le brief s'applique sur cette branche |
| 6 | Brief §6 | « 25 conversations » : le prototype en a **24** au départ ; la 25e (Rania, `k1`) n'existe que pendant la démo (« 24 au total » dans la liste) | Le prototype gagne : 24 |
| 7 | Libellés de temps | Écrits à la main et pas toujours cohérents avec les heures : la question de Sanaa « il y a 2 h » pour un message de 19:41 (2 h 01), la demande de Meryem « il y a 3 h » pour 18:37 (3 h 05) | Libellés du prototype conservés (heures choisies en conséquence) |
| 8 | Liste des conversations | La confirmation envoyée à la validation et la réponse relayée à une question ne font pas remonter la conversation ni changer son heure ; seuls les messages écrits dans la conversation et la prise de main le font | Reproduit ; question ci-dessous |
| 9 | Annulation d'une validation | La confirmation est retirée de la conversation, mais ses 0,21 DH restent dans le coût du jour | Reproduit ; question ci-dessous |
| 13 | Toast sur bureau | Il se pose en bas à droite et recouvre le bouton d'envoi du message pendant 3,8 s après « Prendre la main » | Comme le prototype |
| 14 | Récapitulatif de commande | La mention « Vous pourrez ouvrir le colis avant de payer. » est toujours affichée, l'interrupteur « Ouverture du colis autorisée » des réglages ne la commande pas | Comme le prototype ; question ci-dessous |
| 11 | Feuille du bas | La feuille du design system n'avait pas le bouton de fermeture que le prototype place à droite du titre | Ajouté à `CodSheet` (corrige l'étape 1) |
| 12 | Toast | Hors d'un `Material`, son texte prenait le soulignement de débogage de Flutter dans l'application complète (invisible dans la galerie) | `Material` transparent autour du toast ; test de non-régression |
| 10 | Livreur assigné automatiquement | Le prototype choisit Rapide Souss pour Agadir et Tiznit, Colis Atlas ailleurs (en dur) | Premier livreur qui dessert la ville, sinon le dernier : même résultat avec les données |
| 15 | Kanban | Déposer une commande « Payée » sur la colonne « Livrée · Payée » la repasse en « Livrée » (le prototype applique le premier statut du groupe) | Sans effet ici : une commande déjà dans la colonne y reste |
| 16 | Cartes du Kanban | `.kc` (marge 10, espacement 6) est écrasé par `.ocard`, déclaré plus bas : les cartes ont 12 et 8 comme celles de la liste | Reproduit ce qui s'affiche |
| 17 | Titres en Newsreader | Le navigateur applique la taille optique du texte (axe `opsz`), pas nos instances statiques : « Commandes » est 3 % plus large | À traiter à l'étape 9 (instances à 22 et 28 px) |
| 18 | Catalogue | « 2 parures · 2 offres actives » : le prototype écrit « 2 parures » en dur et met « offres actives » toujours au pluriel | Calculé (parures du catalogue, offres actives non terminées) avec le pluriel correct |
| 19 | Icônes | Onze glyphes du prototype diffèrent de ceux du design système (conversation, boîte, IA, double coche, étiquette, curseurs, graphique, mégaphone, téléphone barré, image, livre) | Le prototype gagne ; à signaler au design système |
| 20 | États d'erreur | Chaque liste du prototype a son état d'erreur : titre et « Réessayer » seulement, sauf les conversations (icône, aide, bouton avec icône) et les questions (icône) | `CodListStateView` prend ces options liste par liste |
| 21 | Barre latérale dépliée | Les titres de section font 42 px (la ligne de 22 px du texte hérité s'ajoute à 14 + 6 px de marge) | Reproduit ; corrige l'étape 3 |
| 22 | Segments | Les libellés des boutons d'un contrôle segmenté sont alignés au début (les boutons héritent du `text-align` de la page), pas centrés comme dans le design système | Le prototype gagne |
| 23 | Fiche bijou | Une variante sans photo ajoute le bouton « Ajouter la photo » à la ligne : sur la largeur de la colonne, le prototype écrase le libellé de la variante (7 px) sous le stepper | Les parties passent à la ligne suivante, rien n'est caché |
| 24 | Parures | Le prototype ne propose que les bijoux de départ dans « Créer une parure » | Tous les bijoux du catalogue sauf les parures, ceux créés aussi |
| 25 | Heures des horaires calmes | Le prototype utilise le `select` natif du navigateur | Liste déroulante de Flutter aux couleurs de l'application ; le menu ne ressemble pas à celui du système |
| 26 | Aide sous un champ | Le texte d'aide fait 12 px (`cap`), le design système le met à 13 px | Le prototype gagne ; les erreurs gardent 13 px |
| 27 | Textes longs | Le prototype donne à un champ multiligne sa hauteur minimale et coupe le texte (la 4e ligne de la politique d'échange est rognée, il faut défiler) | Le champ grandit avec son contenu, rien n'est caché |
| 28 | Qualité et règles, mobile | Les deux colonnes se suivent sans aucun espace (`.hgrid` : `gap: 0 28px`) : « Phrases interdites » colle à l'aperçu | Reproduit ce qui s'affiche ; 12 px suffiraient |
| 29 | Ce que l'IA a appris | Le compteur écrit toujours « réponses » (« 1 réponses ») | Le singulier est calculé (« 1 réponse ») |
| 30 | Corriger une réponse | Le prototype enregistre une réponse vidée : l'IA n'aurait plus rien à dire | « Enregistrer » est grisé tant que le texte est vide |
| 31 | Icônes | La poubelle, le crayon, le bouclier et la loupe du prototype sont tracés autrement que ceux du design système | Le prototype gagne (suite de l'écart 19) ; comparaison de tous les glyphes à l'étape 9 |
| 32 | Réponses bloquées | « 3 réponses bloquées cette semaine, dont 2 pour « or massif » » est un texte fixe du prototype | Reproduit tel quel ; il viendra des données avec l'API |
| 33 | Phrases interdites | Aucun contrôle de doublon : la même phrase peut être ajoutée deux fois et se retire en une fois | Reproduit ; chaque copie garde sa propre animation |
| 34 | « À traiter par un humain » | Le toast écrit toujours « marquée comme traitée » : « Échange marquée comme traitée. », « Retour marquée comme traitée. » | L'accord est calculé : « Échange marqué comme traité. », « Retour marqué comme traité. » |
| 35 | Livreur d'une commande | Choisir le livreur déjà choisi ajoute une ligne à l'historique et un toast de plus | Sans effet quand c'est déjà lui |
| 36 | Export | Le bouton propose « Exporter 0 commandes » quand rien n'est confirmé, et écrit « 1 commandes » au singulier | Le bouton est grisé sans commande, le singulier est calculé (« 1 commande confirmée prête à partir ») |
| 37 | Bac à sable | Entrée n'envoie pas le message (le champ ne déclenche que « change »), il faut appuyer sur le bouton | Entrée envoie, comme dans la conversation |
| 38 | Bac à sable | Le message sur l'or massif est toujours bloqué, même si « or massif » a été retiré des phrases interdites : la phrase est écrite en dur dans la simulation | Reproduit ; question ci-dessous |
| 39 | Bac à sable | Une ville inconnue ou une question inconnue dit « question envoyée à la vendeuse » et journalise « Question créée », mais aucune question n'arrive dans « Questions de l'IA » (seul le message bloqué en crée une) | Reproduit ; question ci-dessous |
| 40 | Icônes | Vingt-six glyphes du design système (maison, cloche, horloge, camion, etc.) sont tracés autrement que ceux du prototype | Le prototype gagne ; remplace l'écart 19 et 31 |
| 41 | Fils de messages | La ligne de l'expéditeur (« IA ») fait 22 px de haut (`line-height` de `.who`), l'avatar 18 ; le fil se termine par 16 px sur mobile (12 en haut) | Corrige l'étape 4b, qui avait 18 px et 12 px |
| 42 | Coûts | La projection dit toujours « sous le budget » | Elle dit « au-dessus du budget » quand c'est le cas |
| 43 | Phrases interdites | « 3 réponses bloquées cette semaine, dont 2 pour « or massif » » est un texte fixe | Calculé depuis les chiffres de la boutique (annule l'écart 32) |

## Sources (design system, prototype)

- `cod_theme.dart` : avec Flutter 3.47, `flutter analyze` signale `import 'dart:ui' show FontFeature;` comme inutile (`FontFeature` est déjà exporté par `material.dart`). À corriger dans le générateur des tokens, pas dans la copie.
- `flutter build web` avertit qu'une police `CupertinoIcons` est référencée par une dépendance ; sans effet (l'application n'utilise que les icônes SVG du design system).

## Questions pour le vendeur

1. Barre latérale : 268 px (prototype) retenu par défaut ; à confirmer.
2. Bac à sable : une demande d'échange doit-elle vraiment ajouter une entrée dans « À traiter par un humain » (le prototype l'annonce sans le faire) ?
3. ~~Priorité~~ : la plateforme web (bureau) d'abord, puis le mobile (validé le 21/10) ; le code reste unique et adaptatif.
4. Liste des conversations : une conversation doit-elle remonter en tête quand la confirmation de commande ou votre réponse à une question y est envoyée (le prototype la laisse à sa place) ?
5. Réglages de l'IA > « Ouverture du colis autorisée » : doit-il retirer la mention « Vous pourrez ouvrir le colis avant de payer. » du récapitulatif (le prototype l'affiche toujours) ?
6. Annuler une validation dans les 5 secondes : la confirmation n'est pas partie ; faut-il retirer ses 0,21 DH du coût du jour (le prototype les garde) ?
7. Bac à sable : « Wach hada or massif ? » doit-il rester bloqué quand « or massif » a été retiré des phrases interdites (le prototype le bloque toujours) ?
8. Bac à sable : une ville ou une question inconnue doit-elle créer une vraie question dans « Questions de l'IA » (le prototype l'annonce sans la créer) ?
