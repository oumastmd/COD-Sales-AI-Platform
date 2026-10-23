# Visionneuse locale du prototype

Fait tourner le prototype Claude Design (`prototype/canvas/*.dc.html`) dans Chrome, sans le canvas Claude, et le teste avec Playwright.

- `support.js` remplace le moteur du canvas (absent du dépôt) : liaisons `{{a.b}}`, `<sc-if>`, `<sc-for>`, `<helmet>`, `<dc-import>`, `onClick` / `onChange`, classe `Component extends DCLogic`. Ce n'est **pas** le moteur officiel : il ne couvre que ce que le prototype utilise.
- `server.mjs` sert `prototype/canvas/` et `prototype/screenshots/` en lecture seule, **uniquement sur 127.0.0.1**. `prototype/` n'est jamais modifié.

## Lancer

```bash
cd tools/prototype-viewer
npm install
npm start          # http://127.0.0.1:4173/
```

| Adresse | Contenu |
|---|---|
| `/` | Mobile et bureau côte à côte, avec les réglages (thème, langue, soir/nuit, état des listes) |
| `/canvas/Desktop.dc.html` | Plateforme web (bureau, 1280 × 800) |
| `/canvas/Main.dc.html?depart=accueil` | Mobile (390 × 844) ; paramètres : `theme`, `langue`, `heure`, `etat`, `depart`, `layout` |
| `/canvas/Map.dc.html`, `/canvas/Components.dc.html` | Carte de navigation, nouveaux composants |

## Tester

```bash
npm test           # Playwright, avec le Chrome installé (canal « chrome »)
```

- `tests/smoke.spec.js` : rendu mobile et bureau sans erreur.
- `tests/explore-desktop.spec.js` : les 17 écrans de la barre latérale, capture de chacun dans `test-results/shots/`.
- `tests/flows-desktop.spec.js` : les 11 parcours du [brief M5](../../docs/04-flutter-app/prototype-to-flutter-migration.md#7-les-11-parcours-à-faire-fonctionner-critères-de-réussite) et la démo guidée, sur le bureau.

## Exporter les données du prototype

```bash
npm run export-data   # écrit apps/app/test/fixtures/prototype_data.json
```

`export-data.mjs` exécute la partie « données » de `Main.dc.html` (tableaux, `rnd`, `mkOrder`, `buildConvs`, `COSTS`, `initState`) dans un bac à sable Node et enregistre l'état initial en JSON. Le test `apps/app/test/data/prototype_parity_test.dart` compare les données simulées de l'application à ce fichier, valeur par valeur. À relancer si le prototype change.

## Comparer les icônes

```bash
npm run icon-diff   # code de sortie 1 si un glyphe diffère
```

`icon-diff.mjs` dessine chaque glyphe de la table `IC` du prototype et le fichier SVG que l'application Flutter utilise à sa place (`apps/app/assets/icons/`), à 96 px, et compte les pixels qui diffèrent : `0.000` veut dire identiques. Les 56 glyphes sont à `0.000`.
