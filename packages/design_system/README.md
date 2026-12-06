# design_system (`benaa_design_system`)

Design tokens, the bundled font and the Material 3 themes of the Benaa apps. Apps take colours, spacing, sizes and fonts only from here; hex values never appear in app code (CLAUDE.md section 10). Full specification: `docs/10-design-system.md` (BK-019).

| Token | File | Notes |
| --- | --- | --- |
| `BenaaColors` | `lib/src/colors.dart` | Standard-mode colours. Brand: primary `#7B0192`, primaryDark `#68027C`, primaryLight `#9403A8`, secondary `#FA17A2`, secondaryDeep `#C8077F`, tertiary `#FA9507`, brandBlush `#FCD6D5` – sampled from the raster logo in BK-019, **[Assumption – pending AR-001]** estimates until the vector logo arrives |
| `BenaaThemeMode`, `BenaaTokens` | `lib/src/tokens.dart` | Token sets for standard, low-stimulation and high-contrast mode (`ThemeExtension`); `BenaaTokens.of(context)`, `BenaaTokens.resolve(...)` |
| `BenaaTheme` | `lib/src/theme.dart` | `light()` (standard), `lowStimulation()`, `highContrast()`, `forMode()`, `resolve()`, `fromTokens()` |
| `BenaaFonts`, `BenaaTypeScale` | `lib/src/typography.dart` | Cairo 400/600/700, Arabic + Latin; Material 3 sizes |
| `BenaaSpacing`, `BenaaRadius` | `lib/src/spacing.dart` | 4 dp grid [Suggestion] |
| `BenaaSizes` | `lib/src/sizes.dart` | touch target 48 dp, child game elements 64 dp, child target gap 16 dp [Suggestion] |
| `WindowSizeClass`, `BenaaBreakpoints` | `lib/src/breakpoints.dart` | compact < 600, medium 600–839, expanded ≥ 840 |
| `BenaaShadows`, `BenaaGradients` | `lib/src/effects.dart` | `none` / `soft` / `button`; button, background and wave gradients |
| `BenaaMotion` | `lib/src/motion.dart` | durations and curves [Suggestion] |
| `BenaaWorldColors` | `lib/src/world_colors.dart` | 9 skill worlds; `adaptTo(tokens)` for high contrast |
| `BenaaWaveBackground` | `lib/src/waves.dart` | decorative waves; flat background when the mode turns waves off |

## Tests and screenshots

```
cd packages/design_system
flutter test                    # token contrast checks + golden specimen sheets
flutter test --update-goldens   # regenerate test/goldens/BK-019_*.png
```

## Font

**[Suggestion – pending BK-019 approval]** Cairo, SIL Open Font License 1.1 (`fonts/cairo/OFL.txt`). Source: `ofl/cairo/Cairo[slnt,wght].ttf` from github.com/google/fonts. The bundled files are static instances (Regular 400, SemiBold 600, Bold 700, slant 0) generated from that variable font with `fonttools varLib.instancer`, as the OFL allows (no Reserved Font Name).

All values are provisional until the design system (BK-019) is approved and the vector logo (AR-001) is available.
