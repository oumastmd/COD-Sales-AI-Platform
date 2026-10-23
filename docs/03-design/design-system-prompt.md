# Prompt pour Claude Design — System Design de la plateforme COD

> Version 1.0 — 20 octobre 2026
> Utilisation : copier le texte de la section « Prompt » dans Claude Design et joindre le fichier [features-and-components.md](features-and-components.md).
> Résultat attendu : un system design complet, qui servira ensuite à construire le **prototype** et la **démo** de la plateforme.

---

## Prompt (à copier dans Claude Design)

````text
Tu es un directeur artistique et un concepteur de design systems de très haut niveau. Fais ton meilleur travail : je veux un résultat soigné, cohérent, moderne et prêt à être utilisé pour construire un prototype et une démo.

# Le projet

Je construis une plateforme personnelle pour vendre des bijoux fantaisie et du plaqué or en paiement à la livraison (COD) au Maroc.

Un agent IA répond aux clients sur WhatsApp, en darija, en français ou en anglais, prend les commandes et pose une question au vendeur quand il ne sait pas répondre. Le vendeur utilise une application (web, Android, iOS) pour superviser : répondre aux escalades, valider les commandes, gérer le catalogue, les villes de livraison et les réglages de l'agent.

Le vendeur travaille surtout sur son téléphone, souvent le soir, et doit pouvoir traiter une escalade ou valider une commande en quelques secondes.

Le fichier joint « features-and-components.md » contient toutes les fonctionnalités, les 21 écrans, la liste des composants, les relations entre eux, les statuts à illustrer et des données d'exemple. Lis-le en entier et suis-le : c'est la source de vérité.

# Ce que je veux : un system design complet

Livre un system design que je pourrai réutiliser tel quel pour construire le prototype. Il doit contenir :

1. **Direction artistique** : une phrase de positionnement, 3 mots-clés d'ambiance, et ce que la marque doit inspirer (confiance, clarté, chaleur, élégance sans prétention).
2. **Logo** : propose 3 pistes, puis choisis la meilleure et développe-la.
   - Un symbole simple et mémorable plus un nom de marque. Le nom est provisoire : utilise « COD Agent » comme nom de travail, et prévois que le nom de la boutique pourra être remplacé (marque blanche).
   - Versions : horizontale, verticale, symbole seul, icône d'application (arrondie), favicon, version monochrome, version sur fond clair et sur fond sombre.
   - Zone de protection et taille minimale.
3. **Couleurs** (thème clair et thème sombre) :
   - Palette moderne et premium pour une plateforme de e-commerce COD, qui évoque la confiance et l'univers des bijoux sans tomber dans le cliché.
   - Pistes que je trouve intéressantes (tu peux proposer mieux) : un bleu-nuit ou vert profond pour la structure, avec un accent or chaud ; des neutres légèrement chauds ; pas de violet générique.
   - Primaire, secondaire, accent, 10 niveaux de neutres, fonds, bordures, textes.
   - Couleurs d'état : succès, alerte, erreur, information.
   - Couleur « WhatsApp » (pour les éléments WhatsApp) et couleur « IA » (pour tout ce que fait l'agent).
   - **12 couleurs de statut de commande** distinctes et lisibles côte à côte : Nouvelle, À valider, Confirmée, Expédiée, Livrée, Payée, Injoignable, Annulée, Reportée, Refusée/Retournée (+ 2 autres si besoin). Chaque statut a aussi une icône (on ne distingue jamais par la couleur seule).
   - Couleurs des variantes de bijoux : doré, argenté, or rose.
   - Palette de graphiques (6 couleurs) accessible aux daltoniens.
   - Rapports de contraste vérifiés (AA minimum, AAA pour les textes courants).
4. **Typographie** : une famille principale lisible en français ET en arabe, éventuellement une seconde pour les titres ; échelle de tailles (mobile et bureau) ; chiffres tabulaires pour les prix en DH ; règles de césure et de longueur de ligne.
5. **Grille, espacement, rayons, ombres, élévations** : échelle de 4 px, grille mobile 4 colonnes, tablette 8, bureau 12, rayons, ombres.
6. **Icônes** : un jeu cohérent (un seul style) couvrant : conversation, vocal, commande, colis, bijou, ville, coût, IA, pause, alerte, notification, livraison, retour, photo, vidéo, validation.
7. **Mouvement** : durées, courbes, et 5 animations clés (arrivée d'un message, validation d'une commande, glisser-déposer d'une carte Kanban, ouverture d'une feuille du bas, indicateur « l'IA écrit »). Respect du réglage « réduire les animations ».
8. **Composants** (tous les états : normal, survol, focus, actif, désactivé, chargement, erreur, vide) :
   - Composants de base : boutons, champs, sélecteurs, interrupteurs, chips, badges, cartes, listes, onglets, barres de navigation, feuilles du bas, modales, toasts, bandeaux, squelettes, états vides, tableaux de données, avatars, sélecteur de photo.
   - Composants métier : bulle de message (client / IA / vendeur ; texte, vocal avec transcription, image, localisation ; états envoyé-livré-lu-échec ; étiquette « message gratuit »), carte d'escalade avec choix « Retenir pour tous / Cas particulier », carte de commande Kanban, colonne Kanban, pastille de statut, récapitulatif de commande, frise d'historique, bouton de validation, carte produit, éditeur de variantes avec indicateur « photo manquante », carte de pack et d'offre, ligne de ville, éditeur de phrases interdites, carte de connaissance apprise, jauge de coût, tuile de KPI, graphiques, interrupteur « Pause de l'IA », journal d'actions de l'IA, notification push.
9. **Écrans clés** : conçois et rends au moins ces 8 écrans, en version mobile ET bureau, avec des données d'exemple réalistes (texte en français ; extraits de conversation en darija) :
   - Tableau de bord
   - Liste des conversations
   - Conversation (avec un vocal, une pub d'origine et un récapitulatif de commande)
   - Escalades (carte d'escalade avec réponse rapide)
   - Commandes en Kanban
   - Validation rapide d'une commande
   - Fiche produit avec variantes et photos
   - Tableau des villes et tarifs (Agadir à 19 DH)
   Puis, si tu peux, ajoute : réglages de l'agent, bac à sable, coûts.
10. **Navigation** : barre du bas à 5 entrées sur mobile (Accueil, Conversations, Commandes, Catalogue, Plus), barre latérale sur bureau, même logique.
11. **Illustrations et états vides** : un style simple et cohérent pour les états vides, les erreurs et le premier lancement (par exemple « Aucune escalade en attente. L'IA gère tout. »).
12. **Accessibilité et internationalisation** :
    - Contraste AA minimum, cibles tactiles d'au moins 44 px, focus visible.
    - Mise en page qui fonctionne en **arabe de droite à gauche (RTL)** : montre au moins un écran en RTL.
    - Textes longs et courts : ne casse pas les composants.
13. **Principes d'usage** : 10 règles « à faire / à ne pas faire » qui gardent le design cohérent.
14. **Tokens** : exporte toutes les valeurs (couleurs, typographie, espacements, rayons, ombres, durées) sous forme de tokens nommés de manière claire et stable (par exemple `color.brand.primary`, `color.status.confirmed`, `space.4`), prêts à être transformés en thème Flutter et en CSS.

# Contraintes de style

- **Moderne, premium, chaleureux, lisible.** Un outil de travail qu'on utilise des heures par jour : calme, clair, sans surcharge.
- Pense « application de gestion moderne » (clarté, densité maîtrisée), avec une touche d'élégance liée aux bijoux (le doré en accent, jamais en grande surface).
- Le contenu passe avant la décoration : pas de dégradés criards, pas d'ombres lourdes, pas de effets inutiles.
- Cohérence stricte : mêmes espacements, mêmes rayons, mêmes icônes partout.
- Pense **mobile d'abord**. Les actions fréquentes doivent être faisables au pouce.
- Le français est la langue de l'interface ; l'arabe (RTL) doit être prévu.
- Ce n'est pas un site vitrine pour les clients : les clients n'ont aucun accès à l'application.
- Le système doit pouvoir être porté facilement en **Flutter** (Material 3 personnalisé) et en web.
- Évite les clichés d'IA (robots, cerveaux lumineux, étincelles partout). L'IA est un assistant discret et fiable : montre-la par une couleur, un avatar simple et des étiquettes claires.

# Ce que je ne veux pas

- Un design générique de tableau de bord SaaS interchangeable.
- Une palette violet/bleu néon « startup IA ».
- Des composants incohérents entre eux, ou des écrans sans les états vide, chargement et erreur.
- De l'or en grandes surfaces, ou une imitation de site de luxe.
- Des textes de remplissage en latin (« lorem ipsum ») : utilise les exemples du fichier joint.

# Livrables attendus (dans cet ordre)

1. Direction artistique et logo
2. Fondations (couleurs, typographie, grille, icônes, mouvement) et tokens
3. Bibliothèque de composants avec tous leurs états
4. Écrans clés en mobile et en bureau (dont un en RTL)
5. Principes d'usage
6. Un récapitulatif des choix que tu as faits et pourquoi, avec les points sur lesquels tu hésites et qui demandent mon avis

Si une information manque, fais le meilleur choix et dis-le. Ne me pose pas de questions avant d'avoir produit une première version complète.
````

---

## Fichier à joindre

| Fichier | Contenu |
|---|---|
| [features-and-components.md](features-and-components.md) | Fonctionnalités, 21 écrans, composants, relations, statuts, textes et données d'exemple |

## Fichiers complémentaires à joindre si Claude Design les accepte

| Fichier | Intérêt |
|---|---|
| [../project-specification.md](../01-product/project-specification.md) | Contexte métier complet et décisions validées |
| [../competitive-analysis.md](../01-product/competitive-analysis.md) | Ce que font les concurrents (Replyk, eGrow, Yanmo), pour s'en démarquer |

## Après le system design

1. Valider la direction artistique et le logo (choisir une piste, corriger si besoin).
2. Récupérer les **tokens** et les convertir en thème Flutter (`ThemeData`) et en CSS.
3. Construire le **prototype** (écrans E02 à E09 en priorité) avec des données d'exemple.
4. Préparer la **démo** : un scénario de 3 minutes (message client → escalade → réponse → validation de la commande → Kanban).
5. Ensuite seulement : première migration de la base de données et développement.
