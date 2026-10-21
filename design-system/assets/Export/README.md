# Export

Tokens prêts à brancher, générés depuis `tokens.json`.

- `cod-tokens.css` — variables CSS (`--brand-primary`…), thème sombre sur `[data-theme="dark"]`, classes typographiques, `@font-face` vers `fonts/`.
- `cod-tokens.json` — format DTCG imbriqué : `color.brand.primary`, `color.status.confirmed`, `space.4`… ; valeur sombre dans `$extensions.cod.dark`.
- `cod_theme.dart` — thème Flutter Material 3 : `CodTheme.light()`, `CodTheme.dark()`, `CodColors` (ThemeExtension), `CodSpace`, `CodMotion`, `CodText`.
