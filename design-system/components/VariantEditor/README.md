# VariantEditor

Éditeur de variantes : une ligne par variante (couleur × taille de bague ou longueur de chaîne) avec photo, référence, stock (stepper).

- Photo réelle obligatoire : sans photo, la ligne passe en `is-missing` (fond `danger-soft`, étiquette « Hors ligne », message « Photo manquante pour cette variante. L’IA ne peut pas l’envoyer. » + bouton « Ajouter »). La variante n’est pas proposée aux clients.
- Stock faible (≤ 5) : `cod-stock--low`.
- Tailles de bague 52 à 58 ; chaînes 40, 45, 50 cm.
