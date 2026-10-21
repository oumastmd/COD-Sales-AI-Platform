# Motion

Le mouvement confirme une action ou montre d’où vient un élément ; il ne décore jamais.

| Durée | Token | Usage |
| --- | --- | --- |
| 80 ms | `duration-instant` | retour de pression |
| 140 ms | `duration-fast` | survol, focus, interrupteur |
| 220 ms | `duration-base` | message, toast |
| 320 ms | `duration-slow` | feuille du bas, modale, validation |
| 480 ms | `duration-deliberate` | carte posée dans une colonne |

Courbes : `ease-standard` (déplacements), `ease-enter` (entrées), `ease-exit` (sorties), `ease-spring` (coche de validation uniquement).

Les 5 animations clés sont jouées en boucle ci-dessus. `prefers-reduced-motion: reduce` est respecté par `bundle.css` (et dans Flutter par `MediaQuery.disableAnimations`).
