# Choices

Cases à cocher, boutons radio, interrupteurs et sélecteur d'heure : les contrôles des réglages.

- Case à cocher (`.cod-check`) : choix indépendants (« Ouverture du colis autorisée »).
- Radio (`.cod-radio`) : un seul choix parmi 2 à 5 (ton de l'agent).
- Interrupteur (`.cod-switch`) : effet immédiat, sans bouton « Enregistrer » (ville desservie, notifications).
- Sélecteur d'heure (`.cod-time`) : 24 h, chiffres tabulaires ; segment actif en `brand-primary-soft`.

La ligne entière est cliquable (`label`), hauteur ≥ `touch-target`. États : coché (`is-checked`/`is-on` ou `:checked`), focus (anneau or), désactivé, erreur (case seulement). Le contour d'un contrôle vide utilise `border-strong` (≥ 3:1).
