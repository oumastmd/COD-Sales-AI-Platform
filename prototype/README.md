# Prototype interactif « COD Agent »

Prototype de démo de l'application vendeuse : mobile (390 × 844) et bureau (1280 × 800), avec données simulées et mode démo guidé de 3 minutes. Construit sur le [design system v1.0](../design-system/).

## Contenu

```
canvas/
  canvas.json          Index du canvas (planches, positions, design system)
  Main.dc.html         Prototype mobile interactif — tous les écrans, toute la logique, la démo
  Desktop.dc.html      Version bureau : importe Main.dc.html en mise en page « desktop »
  Map.dc.html          Carte de navigation (écrans, liens, 11 relations)
  Components.dc.html   13 nouveaux composants documentés, à ajouter au design system
screenshots/           Captures de référence
```

Les fichiers `.dc.html` sont au format « Design Component » de Claude Design : ils s'ouvrent dans le canvas Claude, qui fournit le runtime (`support.js`). Ils ne s'ouvrent pas directement dans un navigateur.

## Écrans

Premier lancement, connexion, écran verrouillé, accueil, conversations, conversation, questions de l'IA, à traiter par un humain, commandes (statuts sur mobile, Kanban glisser-déposer sur bureau), détail de commande, validation, nouvelle commande, catalogue, fiche bijou (création, variantes, photos), packs et offres (parures, offres datées), villes et livraison, livreurs et export, réglages de l'IA, qualité et règles, ce que l'IA a appris, bac à sable, coûts, statistiques, notifications, menu Plus.

## Données simulées

8 bijoux et leurs variantes (une rupture, une photo manquante), 6 villes + Tiznit demandée, 25 clientes, 25 conversations (darija latine et arabe, français, 3 vocaux), 4 questions de l'IA, 30 commandes sur 12 statuts, 2 livreurs, 7 réponses apprises, 30 jours de coûts et de statistiques.

## Réglages (panneau Tweaks)

Thème clair / sombre · interface français / arabe (RTL) · soir / nuit (horaires calmes) · état des listes (normal, chargement, vide, erreur) · écran de départ.

## Mode démo

Bouton lecture sur l'accueil (ou « Démo guidée » dans Plus) : la cliente arrive par une pub, vocal en darija, l'IA répond ; question inconnue → réponse retenue pour toutes ; commande confirmée → validée en un geste → suivi ; accueil et coûts.

## Limites connues

- Interface arabe : menus, titres et boutons principaux traduits ; le reste reste en français.
- Logo et icônes redessinés au style du design system (à remplacer par les fichiers officiels).
