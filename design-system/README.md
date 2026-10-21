# System design — COD Agent

> Version 1.0 — 21 octobre 2026. Version interactive (aperçus vivants, thèmes clair/sombre) : artefact Design System « COD Agent » sur claude.ai.
> Contenu : `README.md` (livre de marque) · `guide/` (14 sections) · `tokens.json` (source des tokens) · `components/` (`bundle.css` + aperçu et guide de chaque composant et écran) · `assets/` (logos, icônes, illustrations, exports CSS / JSON / Flutter) · `fonts/` (polices OFL).
> Les aperçus `components/*/preview.html` attendent `tokens.css` : en local, ajouter `<link rel="stylesheet" href="../../assets/Export/cod-tokens.css">` et `<link rel="stylesheet" href="../bundle.css">`.

COD Agent est l’outil du soir d’une vendeuse de bijoux en paiement à la livraison : un agent IA répond sur WhatsApp, elle supervise depuis son téléphone. Le système doit inspirer **confiance, clarté, chaleur** et une **élégance sans prétention** : un outil de gestion calme, avec une touche d’or, jamais une imitation de site de luxe.

> Positionnement : « Votre boutique répond toute seule, vous gardez la main. »
> Trois mots : **calme · net · précieux**.

## Avant tout
- Lire les composants dans `components/<Nom>/README.md` ; les classes sont dans `components/bundle.css` (préfixe `cod-`), à charger après `tokens.css`.
- Utiliser uniquement les tokens sémantiques (`text`, `surface`, `brand-primary`, `status-confirmed`…). Les échelles brutes `sable-*`, `nuit-*`, `or-*` servent à définir les tokens, pas les écrans.
- Exports prêts à l’emploi : groupe d’assets **Export** (`cod-tokens.css`, `cod-tokens.json` au format DTCG avec chemins `color.brand.primary`, `cod_theme.dart` pour Flutter / Material 3).

## Contenu et ton
- Interface en **français**, phrases courtes, vouvoiement, verbe d’action sur les boutons (« Valider la commande », « Envoyer au client », jamais « OK »).
- Les textes du client restent dans sa langue (darija latine, darija arabe, français) et sont traduits dessous en `text-muted` quand l’IA escalade.
- Dire qui agit : « L’IA a créé la commande », « Vous avez validé ». L’IA est appelée « l’IA », jamais « le robot » ni un prénom.
- Rassurer avant d’alerter : « Aucune escalade en attente. L’IA gère tout. » ; « Notifications suspendues jusqu’à 8h00. »
- Typographie française : espace insécable avant `? ! :` et dans « … », « 189 DH ». Prix toujours suivis de « DH ». Heures en 24 h (« 21:42 »).
- Pas d’emoji dans l’interface ; pas de lorem ipsum : utiliser les données de démo (Bague Soleil, Collier Étoile, Bracelet Chaîne Fine, Boucles d’oreilles Perle, Parure Lune ; Agadir 19 DH, 24 h).

## Fondations visuelles
- **Couleur** : 80 % de neutres chauds (`bg` sable, `surface` blanc), le **bleu nuit** `brand-primary` pour la structure et l’action principale, l’**or** `accent` en petites touches (pierre du logo, « Meilleure vente », filet d’un pack mis en avant, anneau de focus). Jamais d’or en grande surface ni pour du texte courant (`accent-ink` seulement pour un prix d’offre).
- **IA** = `ai` / `ai-soft` (bleu lagon) : avatar, bulle, pastille, journal. **WhatsApp** = `whatsapp` pour la pastille de canal seulement, `whatsapp-ink` pour le texte (« Message gratuit »).
- **Statuts** : 12 couleurs `status-*` toujours avec leur icône et leur mot (voir StatusPill). Jamais la couleur seule.
- **Typo** : Newsreader pour les titres de page et états vides (`display-*`, `title-*`), Instrument Sans pour tout le reste, chiffres tabulaires (`cod-num`) pour prix et compteurs. Arabe : IBM Plex Sans Arabic / Noto Naskh Arabic.
- **Espace** : échelle de 4 px (`space-1`…`space-16`), grille 4 / 8 / 12 colonnes, marges 16 / 24 / 32.
- **Formes** : `radius-sm` (chips), `radius-md` (boutons, champs), `radius-lg` (cartes, feuilles) ; ombres légères `shadow-1/2/3` ; pas de dégradé, pas de filet coloré sur le côté des cartes.
- **Focus** : `focus-ring` partout (2 px de fond + 2 px d’or plein), jamais supprimé.
- **Mouvement** : 80 à 480 ms, `ease-enter` pour ce qui arrive ; `prefers-reduced-motion` respecté.
- **Thèmes** : clair (par défaut) et sombre (bleu nuit presque noir, pour le travail du soir). Tous les couples texte/fond sont vérifiés dans les deux (voir la section Couleurs).

## Iconographie
Jeu d’icônes maison (groupe **Icônes**) : 24 px, trait 1,75, arrondi, `currentColor`, un seul style. Insérer le SVG en ligne pour hériter de la couleur ; les fichiers sont en encre `#1a2f56`. Icônes directionnelles avec `cod-ic--dir` (retournées en RTL). Pas d’emoji, pas de robot, pas d’étincelles « IA » : l’IA est représentée par le symbole bague-bulle dans un disque `ai`.

## Logo
Symbole « bague-bulle » + nom (groupe **Logos**). Marque blanche : le symbole reste, le nom de la boutique remplace « COD Agent », avec « propulsé par COD Agent » en petit. Détails dans la section Logo.

## Écrans
Les cartes « Écrans » montrent chaque écran clé en mobile (390 × 844) et bureau (1280 × 800), plus un écran en arabe RTL. Mobile d’abord : action principale en bas, à portée de pouce ; le bureau étend la mise en page (barre latérale, volets), il ne la remplace pas.
