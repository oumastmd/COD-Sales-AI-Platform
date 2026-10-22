# Parité prototype ↔ application Flutter

Compare, écran par écran, le prototype (`prototype/`, servi par `tools/prototype-viewer`) et l'application Flutter (build web). Pour chaque écran, chaque disposition (mobile 390 × 844, bureau 1280 × 800) et chaque variante (clair, sombre, arabe, nuit simulée, listes en chargement, vides, en erreur) :

1. les deux pages sont amenées au même écran (le prototype par son composant `window.__dc`, Flutter par son adresse `#/…`) ;
2. des captures sont prises et comparées pixel à pixel (`pixelmatch`) : le pourcentage de pixels différents doit rester sous le seuil ;
3. le texte visible est comparé (DOM du prototype, arbre d'accessibilité de Flutter) : les mots manquants sont listés dans le rapport (et font échouer le test avec `MAX_WORDS=0`), car l'arbre d'accessibilité de Flutter ne porte pas tous les textes dessinés ;
4. les boîtes du même texte sont comparées (écart de position) : listées dans le rapport.

## Lancer

```bash
cd apps/app && flutter build web --release --no-web-resources-cdn   # le build à comparer
cd ../../tools/parity && npm install
npx playwright test                                   # clair, deux dispositions
VARIANTS=light,dark,arabic,night,loading,empty,error npx playwright test   # toutes les variantes (les trois états de liste ne portent que sur les écrans à liste)
ONLY=home,orders npx playwright test -g "mobile"       # quelques écrans
node report.mjs                                        # pires écarts d'abord
node report.mjs --moved                                # textes déplacés de plus de 2 px
node crop.mjs mobile-light-conv 0 440 390 300 2        # zoom prototype | Flutter
```

Les serveurs (prototype sur 4173, Flutter sur 4280, tous deux en 127.0.0.1) démarrent seuls. Les résultats sont dans `parity-results/` : `<clé>.proto.png`, `<clé>.flutter.png`, `<clé>.diff.png` et `<clé>.cmp.png` (prototype | Flutter | différence).

Flutter lit les mêmes propriétés que le prototype dans l'adresse (`?theme=sombre&langue=arabe&heure=nuit&etat=vide`). Seuils de pixels différents : 3 % partout, 6 % en arabe (`MAX_PIXELS` pour les changer).

Trois fichiers de tests : `parity.spec.js` (les écrans, avec leurs variantes), `overlays.spec.js` (feuilles du bas, formulaires et gestes d'un clic : 16 scénarios) et `demo.spec.js` (la démo guidée, pas à pas : les 32 étapes, la démo en pause entre deux étapes pour que les toasts et la frappe soient terminés).

Le prototype mobile est un cadre fixe de 390 × 844 : à une autre largeur il ne s'adapte pas, donc la comparaison mobile se fait à cette taille seulement.

## Écarts connus et acceptés

| Écart | Raison |
|---|---|
| Quelques dixièmes de pour cent de pixels | Lissage du texte du DOM (Chrome) et du canevas de Flutter |
| Retours à la ligne autour de « ? », « » », « 2 h », « 2 DH » | L'application garde les espaces insécables de la typographie française ; le prototype a des espaces simples |
| Menus déroulants (De / À) et interrupteur éteint | Le prototype dessine les contrôles natifs de Chrome |
| Retours à la ligne dans un champ de texte en arabe | Coupure des lignes mêlant arabe et latin |
| Libellés d'accessibilité en arabe (« Notifications », « Prendre la main ») | Le prototype ne les traduit pas ; l'application les traduit |
