# Tokens et export

`tokens.json` est la source unique. Noms stables, en anglais, en minuscules avec tirets.

## Correspondance des noms
| tokens.json | CSS | Chemin (DTCG / Flutter) |
| --- | --- | --- |
| `brand-primary` | `--brand-primary` | `color.brand.primary` → `CodColors.brandPrimary` |
| `status-confirmed` | `--status-confirmed` | `color.status.confirmed` → `CodColors.statusConfirmed` |
| `status-confirmed-soft` | `--status-confirmed-soft` | `color.status.confirmed-soft` |
| `text-muted` | `--text-muted` | `color.text.muted` |
| `space-4` | `--space-4` | `space.4` → `CodSpace.space4` |
| `radius-md` | `--radius-md` | `radius.md` → `CodSpace.radiusMd` |
| `shadow-2` | `--shadow-2` | `shadow.2` |
| `duration-base` | `--duration-base` | `duration.base` → `CodMotion.durationBase` |
| `ease-enter` | `--ease-enter` | `easing.ease-enter` → `CodMotion.easeEnter` |
| style `price` | classe `.price` | `font.price` → `CodText.price` |

Familles : `color` (échelles brutes `sable`, `nuit`, `or` puis sémantiques), `type`, `spacing`, `radius`, `shadow`, `size`, `layout`, `breakpoint`, `zIndex`, `duration`, `easing`, `opacity`.

## Fichiers (groupe Export)
- `cod-tokens.css` — variables CSS, thème clair sur `:root`, sombre sur `[data-theme="dark"]`, classes de styles typographiques, `@font-face`.
- `cod-tokens.json` — format DTCG imbriqué (`$value`, `$type`, `$description`) ; la valeur sombre et le nom CSS sont dans `$extensions.cod`.
- `cod_theme.dart` — `CodTheme.light()` / `CodTheme.dark()` (Material 3 personnalisé : `ColorScheme` + `ThemeExtension<CodColors>`), `CodSpace`, `CodMotion`, `CodText`. Déclarer les polices du dossier `fonts/` dans `pubspec.yaml`.

Thème sombre : sur le web, `data-theme="dark"` sur `<html>` (ou suivre `prefers-color-scheme`) ; en Flutter, `darkTheme` + `ThemeMode.system`.
