# Mouvement

Le mouvement confirme, oriente, ne décore pas. Voir la carte Motion (les 5 animations en boucle).

| Animation | Durée | Courbe | Détail |
| --- | --- | --- | --- |
| Arrivée d’un message | `duration-base` 220 ms | `ease-enter` | fondu + montée de 8 px + échelle 0,98 → 1 |
| Validation d’une commande | `duration-slow` 320 ms | `ease-spring` | coche qui apparaît avec un léger rebond, fond → `success`, barre d’annulation 5 s linéaire |
| Glisser-déposer Kanban | soulever 140 ms, poser 480 ms | `ease-standard` | rotation −2°, échelle 1,02, `shadow-2` ; fantôme à 40 % à l’origine ; colonne cible soulignée |
| Feuille du bas | 320 ms entrée, 220 ms sortie | `ease-enter` / `ease-exit` | translation depuis le bas + voile en fondu |
| « L’IA écrit » | 1,2 s en boucle | `ease-standard` | 3 points décalés de 150 ms |

Autres : survol / focus 140 ms, toast 220 ms, retour de pression 80 ms (échelle 0,98).

## Réduire les animations
CSS : `@media (prefers-reduced-motion: reduce)` dans `bundle.css` ramène tout à 1 ms, fige les points et le squelette. Flutter : `CodMotion.of(context, d)` renvoie `Duration.zero` si `MediaQuery.disableAnimations`. On garde les changements d’état (couleur, coche) et la barre d’annulation, qui informent.
