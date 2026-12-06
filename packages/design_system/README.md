# design_system (`benaa_design_system`)

Provisional design tokens and the Material 3 theme for the Benaa apps. Apps take colours, spacing, sizes and fonts only from here; hex values never appear in app code (CLAUDE.md section 10).

| Token | File | Notes |
| --- | --- | --- |
| `BenaaColors` | `lib/src/colors.dart` | primary `#8E24AA`, primaryDark `#6A1B9A`, secondary `#E91E8C`, tertiary `#F7941D`, surface blush `#FBE3DE` – **[Assumption – pending BK-019 and AR-001]**: estimated from the raster logo |
| `BenaaSpacing`, `BenaaRadius` | `lib/src/spacing.dart` | 4 dp grid [Suggestion – pending BK-019] |
| `BenaaSizes` | `lib/src/sizes.dart` | min touch target 48 dp; child game elements 64 dp [Suggestion] |
| `WindowSizeClass`, `BenaaBreakpoints` | `lib/src/breakpoints.dart` | compact < 600, medium 600–839, expanded ≥ 840 |
| `BenaaFonts` | `lib/src/typography.dart` | Cairo, Arabic + Latin |
| `BenaaColors` (BK-032 additions) | `lib/src/colors.dart` | surfaces (lavender, warm, lilac), ink / inkMuted, outline, progress, star, success, placeholder – [Suggestion – pending BK-019], picked from the references in `design/references/BK-032/` |
| `BenaaWorldColors` | `lib/src/world_colors.dart` | pastel background + accent of the 9 skill worlds [Suggestion – pending BK-019] |
| `BenaaShadows`, `BenaaGradients` | `lib/src/effects.dart` | one soft shadow, button shadow; button, background and wave gradients |
| `BenaaWaveBackground` | `lib/src/waves.dart` | decorative waves drawn with `CustomPainter` from the gradient tokens; mirrors with the text direction |
| `BenaaTheme.light()` | `lib/src/theme.dart` | Material 3 theme built from the tokens |

## Font

**[Suggestion – pending BK-019]** Cairo, SIL Open Font License 1.1 (`fonts/cairo/OFL.txt`). Source: `ofl/cairo/Cairo[slnt,wght].ttf` from github.com/google/fonts. The bundled files are static instances (Regular 400, SemiBold 600, Bold 700, slant 0) generated from that variable font with `fonttools varLib.instancer`, as the OFL allows (no Reserved Font Name).

All values are provisional until the design system (BK-019) is approved and the vector logo (AR-001) is available.
