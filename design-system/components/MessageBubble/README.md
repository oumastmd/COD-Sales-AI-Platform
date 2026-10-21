# MessageBubble

Bulle de message : on voit toujours qui parle — client à gauche (blanc, contour), IA à droite (`ai-soft`, avatar IA + « IA »), vendeur à droite (`brand-primary-soft`, « Vous »).

## Variantes de contenu
Texte (darija latin, darija arabe — `cod-msg--rtl` — ou français), image (`cod-msg__img`), vidéo (`cod-msg__video`), localisation (`cod-msg__map` + adresse), vocal (voir VoicePlayer), message système (`cod-sys`, pointillé, centré : « L’IA a posé une question au vendeur »).

## Méta
Heure en chiffres tabulaires + état d’envoi : horloge (en cours), ✓ envoyé, ✓✓ livré, ✓✓ `brand-secondary` lu, ⚠ `danger` échec + bouton « Réessayer ». Étiquette `cod-free` « Message gratuit » quand le message est dans la fenêtre Click-to-WhatsApp.

## Règles
- Texte des bulles en `body-lg` (16/24) : on lit le soir, sur téléphone.
- Largeur max 78 % (420 px sur bureau). Coin « queue » côté émetteur (4 px).
- Ne jamais afficher une bulle IA sans l’avatar IA au début d’une suite de messages.
- Arrivée : `cod-anim-msg` (220 ms, `ease-enter`).
