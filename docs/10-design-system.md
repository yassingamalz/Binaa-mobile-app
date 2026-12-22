# 10 – UX/UI design system

- Backlog: BK-019 · Phase 1 · Batch 04 · Visual: yes (screenshots in `packages/design_system/test/goldens/`)
- Product: **Binaa – بناء** (D9), one modular app (D10); the child module **تنمية المهارات / Skill Building** is landscape on phone and tablet (D8)
- Sources: `docs/brief-center.md` section 12, `docs/09-non-functional-requirements.md` section 3 (NFR-A11Y), `CLAUDE.md` sections 6, 7, 9, 10, `docs/project/DECISIONS.md` (D8, D23, D24, D25, D33, D34 → D46, D35, D36), the user's references `design/references/BK-032/`, the raster logo `assets/brand/logo.jpg` and the delivered illustrations in `apps/binaa_app/assets/illustrations/`
- Code: `packages/design_system` (`binaa_design_system`) – the single source of every value in this document
- Status: **Draft for user review – awaiting visual approval**

Labels (CLAUDE.md section 10): **[Suggestion]** = Claude's proposal, not from the brief or a user decision. **[Unverified]** = a fact that could not be confirmed. **[Assumption – pending ARxxx/Dx]** = proceeds on an open item.

---

## 1. Principles

1. **Calm, premium, child-friendly** (brief section 12: "soft and balanced colors", "minimal distractions"). Soft pastels, rounded shapes, one diffuse shadow, generous white space – the look of the user's references BK-032_01–09.
2. **The logo palette is the brand**: purple, magenta, orange, blush (CLAUDE.md section 10). Saturated brand colours are used for small, meaningful areas (buttons, the selected rail item, icons); large areas are white or very light tints.
3. **Accessible by construction**: every text pair in the token tables meets WCAG 2.2 AA (high-contrast mode: AAA), every interactive boundary 3:1, targets ≥ 48 dp (child game elements ≥ 64 dp). The contrast numbers below are computed, and the same checks run as unit tests (`packages/design_system/test/bk019_golden_test.dart`, group `tokens`).
4. **Three token sets, one component set**: standard, low-stimulation and high-contrast modes swap tokens, never components or layouts, so the item count and difficulty never change with the mode (NFR-A11Y-06).
5. **No hex values in app code**: apps read `BinaaColors`, `BinaaSpacing`, `BinaaRadius`, `BinaaSizes`, `BinaaTypeScale`, `BinaaMotion` or – for mode-aware widgets – `BinaaTokens.of(context)`.

## 2. Colour

### 2.1 How the brand colours were obtained

**[Assumption – pending AR-001] All brand values are estimates** sampled from the raster logo `assets/brand/logo.jpg` (1312 × 1199 JPEG, black background). They are replaced when the vector logo (AR-001) arrives.

Method (BK-019, Python + Pillow, reproducible): image downscaled 2×; pixels with HSV value < 0.25 (black background) dropped; remaining pixels grouped by hue – purple 260–305°, magenta 305–345°, orange 15–50°, blush (saturation < 0.25, value > 0.8); per group the pixels sorted by brightness and the 10th / 50th / 90th percentile taken.

| Cluster | Pixels | 10th pct (shadow) | **Median** | 90th pct (highlight) | Most frequent 8-step bins | Token |
| --- | --- | --- | --- | --- | --- | --- |
| Purple (leaf, word mark) | 47 192 | `#68027C` | **`#7B0192`** | `#9403A8` | `#700088`, `#800090`, `#680080` | `primaryDark` / **`primary`** / `primaryLight` |
| Magenta (lower petals) | 13 227 | `#F40290` | **`#FA17A2`** | `#F830AB` | `#F820A0`, `#F828A8`, `#F818A0` | **`secondary`** |
| Orange (middle petal) | 21 128 | `#FA7701` | **`#FA9507`** | `#FCAA16` | `#F8A810`, `#F88000`, `#F88800` | **`tertiary`** |
| Blush (face silhouette) | 7 884 | `#F8D7D0` | **`#FCD6D5`** | `#FCDAD9` | `#F8D0D0`, `#F8D8D8` | **`brandBlush`** |

The results agree with the earlier quick 16-step sample (purples ~`#800090`/`#700080`/`#9000A0`, magenta ~`#F020A0`, orange ~`#F0A010`/`#F08000`, blush ~`#F0D0D0`). The logo uses gradients, so a vector file may define two stops per petal instead of one colour.

Derived tokens: `surfaceBlush` = `brandBlush` mixed 50 % with white; `secondaryDeep` = a darker magenta for fills that carry white text (the logo magenta reaches only 3.68:1 with white); `primaryDark` = the logo's own shadow purple.

Previous estimates (Batch 03) → refined values: primary `#8E24AA` → `#7B0192`, primaryDark `#6A1B9A` → `#68027C`, secondary `#E91E8C` → `#FA17A2`, tertiary `#F7941D` → `#FA9507`, surfaceBlush `#FBE3DE` → `#FDEAEA`, progress `#3DBE6C` → `#1A904D`, success `#34B36A` → `#1E8F4E` (the two greens failed 3:1 for graphics), world accents shapes & colours `#D9900B` → `#B87700` and learning `#CF8A0E` → `#B07400` (white arrow icons < 3:1).

### 2.2 Contrast method

Contrast ratio = (L1 + 0.05) / (L2 + 0.05) with the WCAG 2.x relative luminance (sRGB). Thresholds (WCAG 2.2): text AA 4.5:1, large text (≥ 18.66 px bold / 24 px regular) AA 3:1, AAA 7:1; non-text UI components and graphics (1.4.11) 3:1. Decorative elements need no ratio, provided the meaning is also carried by text, shape or audio.

### 2.3 Colour tokens with computed contrast

Each token is listed with the text or adjacent colour it is used with. Numbers computed by script from the hex values (same formula as the unit tests).

#### Standard mode (`BinaaColors`, `BinaaTokens.standard`)

| Token | Hex | Role | Paired with | Pair hex | Contrast | WCAG 2.2 check |
| --- | --- | --- | --- | --- | --- | --- |
| `primary` | `#7B0192` | Main fill: buttons, selected rail item | `onPrimary` | `#FFFFFF` | 9.29:1 | AAA (≥ 7:1) |
| `primaryDark` | `#68027C` | Headlines, pressed state, gradient end | `onPrimary` | `#FFFFFF` | 11.12:1 | AAA (≥ 7:1) |
| `primaryLight` | `#9403A8` | Leaf highlight, decoration | `onPrimary` | `#FFFFFF` | 7.40:1 | AAA (≥ 7:1) |
| `secondary` | `#FA17A2` | Magenta: waves, large shapes | `onPrimary` | `#FFFFFF` | 3.68:1 | AA large text only (≥ 3:1) – not for body text |
| `secondaryDeep` | `#C8077F` | Magenta fill with white text/icons | `onPrimary` | `#FFFFFF` | 5.54:1 | AA pass (≥ 4.5:1) |
| `tertiary` | `#FA9507` | Orange: rail icons, accents | `onTertiary (ink)` | `#3E1450` | 6.59:1 | AA pass (≥ 4.5:1) |
| `tertiaryLight` | `#FFC46B` | Wave highlight | `ink` | `#3E1450` | 9.40:1 | AAA (≥ 7:1) |
| `brandBlush` | `#FCD6D5` | Logo face; source of surfaceBlush | `ink` | `#3E1450` | 11.06:1 | AAA (≥ 7:1) |
| `surfaceBlush (surface)` | `#FDEAEA` | Scaffold background | `ink` | `#3E1450` | 12.76:1 | AAA (≥ 7:1) |
| `surfaceBlush (surface)` | `#FDEAEA` | Scaffold background | `inkMuted` | `#6E5F78` | 5.08:1 | AA pass (≥ 4.5:1) |
| `white (surfaceCard)` | `#FFFFFF` | Cards, tiles, rail, dialogs | `ink` | `#3E1450` | 14.78:1 | AAA (≥ 7:1) |
| `white (surfaceCard)` | `#FFFFFF` | Cards, tiles, rail, dialogs | `inkMuted` | `#6E5F78` | 5.88:1 | AA pass (≥ 4.5:1) |
| `white (surfaceCard)` | `#FFFFFF` | Cards, tiles, rail, dialogs | `primaryDark` | `#68027C` | 11.12:1 | AAA (≥ 7:1) |
| `surfaceLavender` | `#F7EFFA` | Background gradient top | `inkMuted` | `#6E5F78` | 5.23:1 | AA pass (≥ 4.5:1) |
| `surfaceWarm` | `#FDF5F3` | Background gradient bottom | `inkMuted` | `#6E5F78` | 5.47:1 | AA pass (≥ 4.5:1) |
| `surfaceLilac (surfaceTint)` | `#F0E4F6` | Selected chips, tip card | `ink` | `#3E1450` | 12.06:1 | AAA (≥ 7:1) |
| `surfaceLilac (surfaceTint)` | `#F0E4F6` | Selected chips, tip card | `inkMuted` | `#6E5F78` | 4.80:1 | AA pass (≥ 4.5:1) |
| `outlineSoft` | `#EADCEF` | Decorative card outline | `surfaceCard` | `#FFFFFF` | 1.31:1 | not required (decorative; meaning also carried by text or shape) |
| `outlineStrong` | `#8C6FA0` | Boundary of outlined buttons, chips | `surfaceCard` | `#FFFFFF` | 4.29:1 | UI/graphic ≥ 3:1: pass |
| `progress` | `#1A904D` | Progress fill | `progressTrack` | `#E6E0EA` | 3.15:1 | UI/graphic ≥ 3:1: pass |
| `progressTrack` | `#E6E0EA` | Progress track | `—` | `#FFFFFF` | 1.30:1 | not required (decorative; meaning also carried by text or shape) |
| `star` | `#FFC23D` | Stars (always with a number) | `surfaceCard` | `#FFFFFF` | 1.61:1 | not required (decorative; meaning also carried by text or shape) |
| `success` | `#1E8F4E` | Completed tick | `surfaceCard` | `#FFFFFF` | 4.12:1 | UI/graphic ≥ 3:1: pass |
| `error` | `#B3261E` | Adult form errors only | `surfaceCard` | `#FFFFFF` | 6.54:1 | AA pass (≥ 4.5:1) |
| `focus` | `#1D5FBF` | Focus ring (3 dp) | `surfaceCard` | `#FFFFFF` | 6.10:1 | UI/graphic ≥ 3:1: pass |
| `placeholder` | `#DCD8E0` | Asset placeholder box | `onPlaceholder` | `#55505C` | 5.56:1 | AA pass (≥ 4.5:1) |

#### Low-stimulation mode (`BinaaTokens.lowStimulation`) [Suggestion]

| Token | Hex | Role | Paired with | Pair hex | Contrast | WCAG 2.2 check |
| --- | --- | --- | --- | --- | --- | --- |
| `primary` | `#6D3A7E` | Main fill | `onPrimary` | `#FFFFFF` | 8.21:1 | AAA (≥ 7:1) |
| `primaryDark` | `#57305F` | Headlines | `onPrimary` | `#FFFFFF` | 10.54:1 | AAA (≥ 7:1) |
| `secondary` | `#B8689A` | Decoration | `onPrimary` | `#FFFFFF` | 3.83:1 | AA large text only (≥ 3:1) – not for body text |
| `secondaryDeep` | `#A04A7C` | Fill with white text | `onPrimary` | `#FFFFFF` | 5.58:1 | AA pass (≥ 4.5:1) |
| `tertiary` | `#D9A35B` | Accents, rail icons | `onTertiary` | `#3B2A45` | 5.83:1 | AA pass (≥ 4.5:1) |
| `surface` | `#F8F5F3` | Flat background (top = bottom) | `ink` | `#3B2A45` | 12.07:1 | AAA (≥ 7:1) |
| `surface` | `#F8F5F3` | Flat background | `inkMuted` | `#66596E` | 6.01:1 | AA pass (≥ 4.5:1) |
| `surfaceCard` | `#FFFFFF` | Cards, tiles | `inkMuted` | `#66596E` | 6.52:1 | AA pass (≥ 4.5:1) |
| `surfaceTint` | `#F1ECF2` | Selected chips | `ink` | `#3B2A45` | 11.24:1 | AAA (≥ 7:1) |
| `outline` | `#E6E0E8` | Decorative outline | `surfaceCard` | `#FFFFFF` | 1.30:1 | not required (decorative; meaning also carried by text or shape) |
| `outlineStrong` | `#8A7A94` | Component boundary | `surface` | `#F8F5F3` | 3.66:1 | UI/graphic ≥ 3:1: pass |
| `progress` | `#3F7F5A` | Progress fill | `progressTrack` | `#E4E0E6` | 3.66:1 | UI/graphic ≥ 3:1: pass |
| `star` | `#E3B65C` | Stars (with number) | `surfaceCard` | `#FFFFFF` | 1.89:1 | not required (decorative; meaning also carried by text or shape) |
| `success` | `#3F7F5A` | Completed tick | `surfaceCard` | `#FFFFFF` | 4.78:1 | UI/graphic ≥ 3:1: pass |
| `error` | `#A2423A` | Adult form errors | `surfaceCard` | `#FFFFFF` | 6.22:1 | AA pass (≥ 4.5:1) |
| `focus` | `#1D5FBF` | Focus ring | `surfaceCard` | `#FFFFFF` | 6.10:1 | UI/graphic ≥ 3:1: pass |

#### High-contrast mode (`BinaaTokens.highContrast`) [Suggestion]

| Token | Hex | Role | Paired with | Pair hex | Contrast | WCAG 2.2 check |
| --- | --- | --- | --- | --- | --- | --- |
| `primary` | `#4A0060` | Main fill | `onPrimary` | `#FFFFFF` | 14.38:1 | AAA (≥ 7:1) |
| `primaryDark` | `#2E003C` | Headlines | `onPrimary` | `#FFFFFF` | 17.78:1 | AAA (≥ 7:1) |
| `secondary / secondaryDeep` | `#8A0052` | Magenta fill | `onPrimary` | `#FFFFFF` | 9.53:1 | AAA (≥ 7:1) |
| `tertiary` | `#7A3E00` | Accent icons, fills | `onTertiary` | `#FFFFFF` | 8.34:1 | AAA (≥ 7:1) |
| `surface / surfaceCard` | `#FFFFFF` | All backgrounds | `ink` | `#000000` | 21.00:1 | AAA (≥ 7:1) |
| `surface / surfaceCard` | `#FFFFFF` | All backgrounds | `inkMuted` | `#1F1F1F` | 16.48:1 | AAA (≥ 7:1) |
| `surfaceTint` | `#F2E6F7` | Selected chips | `ink` | `#000000` | 17.44:1 | AAA (≥ 7:1) |
| `outline / outlineStrong` | `#000000` | 2 dp outlines of cards, tiles, buttons | `surfaceCard` | `#FFFFFF` | 21.00:1 | UI/graphic ≥ 3:1: pass |
| `progress` | `#00632B` | Progress fill | `progressTrack` | `#E0E0E0` | 5.64:1 | UI/graphic ≥ 3:1: pass |
| `star` | `#8A5300` | Stars | `surfaceCard` | `#FFFFFF` | 6.33:1 | UI/graphic ≥ 3:1: pass |
| `success` | `#00632B` | Completed tick | `surfaceCard` | `#FFFFFF` | 7.45:1 | UI/graphic ≥ 3:1: pass |
| `error` | `#8C0009` | Adult form errors | `surfaceCard` | `#FFFFFF` | 9.91:1 | AAA (≥ 7:1) |
| `focus` | `#000000` | Focus ring (4 dp) | `surfaceCard` | `#FFFFFF` | 21.00:1 | UI/graphic ≥ 3:1: pass |

Rules that follow from the tables:
- **White text only on** `primary`, `primaryDark`, `primaryLight`, `secondaryDeep` and the gradient `primary → primaryDark`. Never on `secondary` (logo magenta, 3.68:1) or `tertiary` (orange, 2.24:1); text on orange uses `ink`.
- `star` (`#FFC23D`, 1.61:1 on white) is decorative: a star always comes with a number or label, never alone.
- `outlineSoft` is decorative; any component recognised only by its outline (outlined button, unselected chip) uses `outlineStrong`.

#### Light tints, waves and sky as mode tokens (BK-097)

| `BinaaTokens` | Standard | Low-stimulation [Suggestion] | High-contrast [Suggestion] |
| --- | --- | --- | --- |
| `primaryLight` | `#9403A8` | `#85559A` | `#6A0088` |
| `tertiaryLight` | `#FFC46B` | `#EBCFA4` | `#7A3E00` (same as `tertiary`) |
| `wavePurple`, `waveOrange`, `waveLilac` | `BinaaGradients` | flat `#F8F5F3` (the background) | flat `#FFFFFF` (the background) |
| `paintedSky` | `BinaaGradients.paintedSky` | flat `#FFFFFF` (the card) | flat `#FFFFFF` (the card) |

The waves are painted only when `decorativeWaves` is on (standard mode). The flat values make a wave or sky painted by mistake in the other modes invisible. App code reads these tokens, never `BinaaColors` / `BinaaGradients` / `BinaaShadows` (checked by `bk039_states_test.dart`, no exceptions).

### 2.4 Skill-world colours (updated in BK-034)

One pastel per world tile, as in references BK-032_03/_05 (user choice "Colori pastello delle tessere", 2026-12-06) [Suggestion for the exact hex values]. Contrast is WCAG; ink is `#3E1450` (standard) and `#3B2A45` (low stimulation). White arrow icons on the accent must reach 3:1 (graphic).

| World (colour) | Standard bg / ink | Accent / white icon / accent vs bg | Low-stim bg / ink | Low-stim accent / white | High-contrast accent (60 % accent + 40 % black) / white |
| --- | --- | --- | --- | --- | --- |
| Thinking (pink) | `#FBD5EE` / 11.2 | `#C93A8C` / 4.70 / 3.55 | `#F2E5ED` / 10.7 | `#A95A87` / 4.67 | `#792354` / 9.6 |
| Focus (blue) | `#CDE5FD` / 11.4 | `#2C6FCC` / 4.94 / 3.81 | `#E2E9F1` / 10.7 | `#5075A8` / 4.72 | `#1A437A` / 9.9 |
| Shapes & colours (yellow) | `#FEEDB8` / 12.7 | `#A86B00` / 4.40 / 3.78 | `#EEE8D5` / 10.7 | `#826126` / 5.70 | `#654000` / 9.2 |
| Sounds (mint) | `#C8F1E4` / 12.1 | `#1A8A62` / 4.32 / 3.53 | `#DCEAE5` / 10.6 | `#33715B` / 5.75 | `#10533B` / 9.0 |
| Speech (peach) | `#FEDCCB` / 11.5 | `#D0502F` / 4.31 / 3.35 | `#F2E6E0` / 10.7 | `#AC6553` / 4.43 | `#7D301C` / 9.1 |
| Movement (lilac) | `#E9D5FB` / 10.8 | `#7E46CC` / 5.78 / 4.23 | `#ECE5F1` / 10.6 | `#8364AE` / 4.77 | `#4C2A7A` / 10.9 |
| Feelings (teal) | `#BFEDEA` / 11.6 | `#138A80` / 4.22 / 3.32 | `#D7E6E4` / 10.2 | `#2E6F6A` / 5.84 | `#0B534D` / 8.9 |
| Learning (sand) | `#F6E6C6` / 12.0 | `#9A6A1C` / 4.72 / 3.83 | `#EDE6DB` / 10.6 | `#7E6338` / 5.63 | `#5C4011` / 9.6 |
| Independence (rose) | `#FCD0DC` / 10.7 | `#CC3A62` / 4.83 / 3.49 | `#F2E2E6` / 10.5 | `#AB5B71` / 4.70 | `#7A233B` / 9.9 |

In low-stimulation mode tiles use the calm pair (`calmBackground`, `calmAccent`). In high-contrast mode the tile background is white with black ink (21:1) and a 2 dp black outline (`BinaaWorldColor.adaptTo(tokens)`); the illustration keeps its colours. Colour is never the only way to tell worlds apart: each has an illustration and a spoken name. Unit tests: `packages/design_system/test/bk034_world_tiles_test.dart`.

New gradient `BinaaGradients.paintedSky` (`#8FCBF4` → `#CDE8FA` → `#EAF5E2`) for the training card, standard mode only [Suggestion].

## 3. Typography

| Item | Value |
| --- | --- |
| Family | **Cairo** for Arabic and English (one family, consistent mixed text) [Suggestion] |
| Licence | SIL Open Font License 1.1 (`packages/design_system/fonts/cairo/OFL.txt`); source `ofl/cairo/Cairo[slnt,wght].ttf` in github.com/google/fonts; bundled as static instances (no network font loading) |
| Bundled weights | Regular 400, SemiBold 600, Bold 700 (`BinaaFonts.regular/semiBold/bold`). Other weights are not used – Material's default 500 for labels is mapped to 600 in the theme |
| Digits | Arabic UI may show Arabic-Indic (١٢٣) or Western (123) digits; Cairo renders both. Which one the child screens use is an open question (section 14) |
| Line height | From the font (no fixed `height`): Cairo's tall Arabic ascenders/descenders keep diacritics (ـًـّـ) unclipped (NFR-L10N-08) |
| Text scaling | Respected in adult screens up to 200 % (NFR-A11Y-03); child screens keep layout stable, text is secondary to audio (NFR-A11Y-08) |

### 3.1 Type scale (`BinaaTypeScale`, sizes in logical px) [Suggestion]

Sizes are the Material 3 defaults, so existing screens keep their metrics; colours come from the mode tokens.

| Style | Size | Weight | Colour token | Use |
| --- | --- | --- | --- | --- |
| displaySmall | 36 | 700 | primaryDark | Screen title on tablets (skills world) |
| headlineMedium | 28 | 700 | primaryDark | Greeting ("أهلًا بطل بناء") on tablets |
| headlineSmall | 24 | 700 | primaryDark | Greeting / titles on phones |
| titleLarge | 22 | 600 | primaryDark | Card titles |
| titleMedium | 16 | 600 | ink | Button labels, tile titles |
| titleSmall | 14 | 600 | ink | Small tile titles, chips |
| bodyLarge | 16 | 400 | inkMuted | Body text, subtitles |
| bodyMedium | 14 | 400 | inkMuted | Body on phones |
| bodySmall | 12 | 400 | inkMuted | Captions |
| labelLarge | 14 | 700 | — | Buttons (Material) |
| labelMedium | 12 | 600 | — | Rail labels on tablets |
| labelSmall | 11 | 600 | — | Rail labels on phones (minimum in child screens 11–12) |

Rules: adult body text ≥ 14 px [Suggestion]; no text in images (all text from ARB files, CLAUDE.md section 7); do not use letter-spacing on Arabic (it breaks joined letters); never italic for Arabic (Cairo's slant axis is not bundled).

Specimen: `BK-019_typography_<ar|en>_<device>_landscape.png`.

### 3.2 Child type scale (`BinaaChildTypeScale`, BK-097)

Font sizes of the child screens on the 393-dp phone. The screens multiply them by `BinaaFixedSizes.factor(size)` (D61: 1 on phones, a little less on phones narrower than 393 dp, 1.5 on tablets).

| Token | Size | Use |
| --- | --- | --- |
| splashWord | 48 | «قريبًا» on the coming-soon page (phones) |
| heroTitle | 38 | Title of the training card (C01) |
| pageTitle | 30 | Page titles, greeting |
| messageTitle | 26 | Title of a calm empty state |
| buttonLarge / button / buttonSmall | 24 / 22 / 18 | Main button / buttons on cards / two buttons side by side |
| counter | 22 | Stars and badges |
| cardTitle | 20 | Activity card |
| lead / body / hint / subtitle | 19 / 18 / 17 / 16 | Supporting lines |
| tileLabel | 15 | World tile names, small pills |
| railLabelPhone / railLabelTablet | 14 / 15 | Rail labels |

## 4. Spacing, radii, sizes

### 4.1 Spacing (`BinaaSpacing`, 4 dp grid) [Suggestion]

| Token | dp | Typical use |
| --- | --- | --- |
| xxs | 2 | Icon–label gap in dense rows |
| xs | 4 | Tight inner gaps |
| sm | 8 | Gaps between related items, chip padding |
| md | 16 | Card padding, gap between cards, page margin on phones |
| lg | 24 | Page margin on tablets, section gaps |
| xl | 32 | Large section gaps |
| xxl | 48 | Hero spacing |
| xxxl | 64 | Welcome / reward screens |

### 4.2 Radii (`BinaaRadius`) [Suggestion]

| Token | dp | Use |
| --- | --- | --- |
| xs | 4 | Small badges |
| sm | 8 | Progress bars, small controls |
| md | 16 | Rail item highlight, swatches, inner tiles |
| lg | 24 | Cards, world tiles, game targets |
| xl | 32 | Hero cards, dialogs; pill buttons use `StadiumBorder` |

### 4.3 Sizes (`BinaaSizes`)

| Token | dp | Rule |
| --- | --- | --- |
| minTouchTarget | 48 | Every interactive element (Material 48 dp; Apple 44 pt) – NFR-A11Y-01 |
| childTouchTarget | 64 | [Suggestion] Child game elements; never smaller on `phone_small` – engines reduce items per screen instead |
| childTargetGap | 16 | [Suggestion] Minimum gap between child targets (NFR-A11Y-02) |
| replayButton | 72 | [Suggestion] Always-visible audio replay control in play (NFR-A11Y-08) |
| buttonHeight | 56 | Primary and outlined buttons |
| icon / iconChild | 24 / 32 | Adult icons / child rail, tile and game icons |
| railWidthCompact / railWidth | 76 / 96 | Child navigation rail on phones / tablets |
| progressBarHeight | 8 | Progress bars |
| maxContentWidth | 960 | Readable width of text blocks on wide screens |

### 4.4 Child layout metrics (`BinaaChildSizes`, BK-097)

Dp on the 393-dp phone, multiplied by the same factor; the rail widths and page margins are final values.

| Token | dp | Use |
| --- | --- | --- |
| avatar | 72 | Greeting |
| cardRadius / tileRadius | 28 / 24 | Big cards / world tiles |
| tileMaxWidth / activityCardMaxWidth | 136 / 240 | Upper limits; the room left decides |
| cardGap / tileGap | 16 / 12 | Between cards and counters / between tiles |
| buttonHeight / backButton | 50 / 52 | Never below the touch targets of 4.3 |
| counterHeight / counterWidth / counterIcon | 44 / 132 / 30 | Counter pills |
| titleIcon / titleRays / titleRaysGap | 44 / 26 / 12 | Beside a page title |
| railIcon | 34 | Rail items |
| railWidthPhone / railWidthTablet | 84 / 126 | Child rail (D68 B); `BinaaSizes.railWidth*` is the Material rail of the theme |
| pageSide / pageVertical | 16 / 8 phone, 32 / 24 tablet | Page margins |

Portrait entry screens (splash, welcome, picker, choice, rotate) keep sizes in pixels of their reference picture, scaled by `BinaaFixedSizes.scale(referenceWidth, size)`, by height on the splash, or by the card width in the choice cards.

## 5. Elevation and shadows (`BinaaShadows`) [Suggestion]

| Level | Token | Value | Use |
| --- | --- | --- | --- |
| 0 | `none` | flat | Low-stimulation and high-contrast modes; Material cards (outline instead of shadow) |
| 1 | `soft` | `primaryDark` 8 %, blur 16, y 4 | Cards, tiles, rail |
| 2 | `button` | `primaryDark` 16 %, blur 12, y 4 | Primary button |

Shadows are tinted purple, never black. No other elevation levels; dialogs use Material elevation 6 in standard mode and a 2 dp black outline in high-contrast mode.

## 6. Iconography and illustrations

- **UI icons**: Material Icons, *rounded* variant (`Icons.*_rounded`), filled, 24 dp (adult) / 32 dp (child). Colour from tokens (`tertiary` unselected rail icons, `onPrimary` on fills). Directional icons (arrows, play) use `matchTextDirection` where the meaning follows reading direction; media "play" stays pointing right in both languages.
- **World icons**: PNG illustrations in `apps/binaa_app/assets/illustrations/worlds/` (`world_<id>.png`, 512 × 512, transparent, delivered as AR-005). Style: **soft 3D glossy** objects (rounded, shiny highlights, gentle shadows, saturated but soft colours), one object per world, no text.
- **Characters and scenes**: **2D soft illustration** (AR-003, AR-004, AR-006: `characters/`, `scenes/`, `decor/`), same family as the references; style block and fixed characters in `design/asset-style.md`.
- Illustrations are never placed as a picture of a screen; missing art uses the labelled grey placeholder (`placeholder` / `onPlaceholder`, D25) and never ships.
- High-contrast mode keeps the illustrations; low-stimulation mode uses them static (no idle animation) and – later – low-clutter variants where the request specifies them (NFR-A11Y-06) [Suggestion].

## 7. Components

All components come from the Material 3 theme built by `BinaaTheme.fromTokens` or are small custom widgets reading `BinaaTokens.of(context)`. Specimens: `BK-019_components*` and `BK-019_child_elements*`.

| Component | Spec [Suggestion] | Modes |
| --- | --- | --- |
| **Primary button** | Pill (`StadiumBorder`), height 56, gradient `primary → primaryDark`, `button` shadow, label titleMedium white, optional end icon | Low-stim: flat `primary`, no shadow. HC: flat `#4A0060` + 2 dp black outline |
| **Filled button** (`FilledButton`) | Pill, height 56, `primary` fill, white label | HC: 2 dp black outline |
| **Outlined button** | Pill, height 56, 1 dp `primary` outline (9.29:1), label `primaryDark` | HC: 2 dp black outline |
| **Text button** | Min 48 × 48, `primaryDark` label | — |
| **Card** | White, radius 24, 1 dp `outlineSoft`, no Material elevation; custom cards may add `soft` shadow | HC: 2 dp black outline |
| **World tile** | Pastel background, radius 24, 2 dp white border, illustration + title + accent arrow (28 dp circle inside a ≥ 64 dp tile, the whole tile is the target) | HC: white + 2 dp black outline, darkened accent |
| **Chip** (`FilterChip`) | Pill, white, 1 dp `outlineStrong` (4.29:1), selected = `surfaceTint` + check mark (state not by colour alone) | HC: 2 dp black outline |
| **Progress bar** | Height 8, radius 8, `progress` on `progressTrack` (3.15:1), fills from the start side, always with a text value for screen readers | HC: `#00632B` on `#E0E0E0` (5.64:1) |
| **Navigation rail (child)** | White panel, radius 24 on the inner side, `soft` shadow; items 72 dp tall (48 dp on phones), icon 32 dp + label; selected item = `primary` fill, radius 16, white icon/label; unselected icon `tertiary`, label `ink` | HC: selected item with 2 dp black outline |
| **Dialog** | White, radius 32, title titleLarge, body bodyLarge, actions at the end side; adult gate (D11) uses a non-reading challenge (NFR-A11Y-15) | HC: 2 dp black outline, no elevation |
| **Child game target** | ≥ 64 dp (specimen 80 dp), radius 24, white with outline, ≥ 16 dp gap; feedback by shape/animation/sound, never by colour alone; no red "wrong" flash (no punishment, CLAUDE.md section 10) | Low-stim: no bounce, softer feedback |
| **Replay control** | 72 dp circle, `primary`, speaker icon 36 dp, always visible in play | — |
| **Stats (stars, completed)** | Icon 32 dp + number titleLarge `ink`; star decorative | HC: star `#8A5300` |
| **Focus ring** | 3 dp `focus` (`#1D5FBF`, 6.10:1 on white) outside the component; HC: 4 dp black | All modes |

Touch targets: every control ≥ 48 × 48 dp (`MaterialTapTargetSize.padded`); child game elements ≥ 64 dp; verified by widget tests in the app (`touch targets meet 48 dp`, `child world tiles are at least 64 dp`).

## 8. Motion (`BinaaMotion`) [Suggestion]

| Token | Value | Use |
| --- | --- | --- |
| short | 150 ms | Pressed / selected / toggles |
| medium | 300 ms | Enter / exit, page transitions, answer feedback |
| long | 500 ms | Reward sequence (standard mode only) |
| fade | 200 ms | Low-stimulation mode: cross-fade only |
| standard / exit curve | easeOutCubic / easeInCubic | — |
| maxLoopsPerSecond | 0.5 | Upper bound for any idle loop (far below the 3 flashes/s limit of WCAG 2.3.1) |

Rules: animations are optional and short (brief section 12); nothing flashes; no auto-playing looping motion behind content in low-stimulation mode; every animation honours the OS reduced-motion setting (`MediaQuery.disableAnimationsOf`) and the mode flags `idleAnimations` / `celebrationEffects` (NFR-A11Y-06, -07); motion never carries information that is not also in sound or a static state.

## 9. Modes

Three token sets (`BinaaTokens.standard`, `.lowStimulation`, `.highContrast`), attached to the theme as a `ThemeExtension` (`BinaaTheme.light()`, `.lowStimulation()`, `.highContrast()`, `.forMode(mode)`). The two comfort settings are independent toggles that guardians may change (D33); `BinaaTheme.resolve(lowStimulation:, highContrast:)` combines them: **high contrast decides colours and outlines, low stimulation decides decoration and motion**.

| Aspect | Standard | Low-stimulation [Suggestion] | High-contrast [Suggestion] |
| --- | --- | --- | --- |
| Brand colours | Logo palette | Muted (plum `#6D3A7E`, rose `#A04A7C`, ochre `#D9A35B`) | Dark (`#4A0060`, `#8A0052`, `#7A3E00`) |
| Background | Lavender → warm gradient + soft waves | One flat warm grey `#F8F5F3`, no waves | Flat white, no waves |
| Text target | AA (≥ 4.5:1) | AA (lowest 5.58:1, white on `secondaryDeep`) | AAA (≥ 7:1; lowest 8.34:1, white on `tertiary`) |
| Outlines | 1 dp soft / strong | 1 dp | 2 dp black on cards, tiles, buttons, chips |
| Shadows / gradients | Yes | None | None |
| Idle animations, confetti/particles | Allowed (optional) | Off | Allowed (follow OS / settings) |
| Transitions | 150 / 300 ms | 200 ms cross-fade | 150 / 300 ms |
| Sound (not a token) | Normal | Softer feedback, no background music (NFR-A11Y-06) | Normal |
| Layout, item count, difficulty | — | Unchanged | Unchanged |

Screenshots: `BK-019_<colours|components|child_elements>_low_stimulation_*` and `..._high_contrast_*`.

## 10. RTL and LTR

- Arabic (default) is RTL, English LTR; text alignment, reading order, padding (`EdgeInsetsDirectional`), progress fill direction and the order of content inside cards follow the text direction.
- **Child screens follow full RTL mirroring (D46, supersedes D34, 2026-12-06)**: in Arabic the navigation rail is on the **right**, world tiles start from the **right**, arrows point left, the current page dot is on the right and the pointing mascot is mirrored. English is the exact mirror. (Specimen `BK-019_child_elements_ar_*` shows this order.)
- Icons with a direction (back, forward arrows) mirror with the text direction; media play, clocks and checkmarks do not mirror.
- Mixed text (English words or Western digits inside Arabic) is isolated correctly (NFR-L10N-07); specimen line "بناء Binaa ١٢٣ 123".
- No letter-spacing and no italics for Arabic; Arabic text is never truncated mid-word in child screens – layouts give it room instead.

## 11. Responsive layout

| Window class | Width (dp) | Child module (landscape, D8) | Adult screens |
| --- | --- | --- | --- |
| compact | < 600 | Not expected in landscape (the smallest matrix phone, `phone_small`, is 800 dp wide in landscape); layouts still must not break | Phones in portrait: one column |
| medium | 600–839 | Phones in landscape (e.g. `phone_small` 800 × 360): rail 76 dp, compact type (headlineSmall, bodyMedium), 2 rows of tiles may scroll | Small tablets portrait: one column, wider margins |
| expanded | ≥ 840 | Tablets in landscape (e.g. `ipad11` 1194 × 834): rail 96 dp, full type scale | Two panes where useful |

`WindowSizeClass.fromWidth(width)` and `BinaaBreakpoints` implement the classes. No layout depends on a device model; layouts also check the available **height** (landscape phones have only ~312–336 dp after insets). Safe areas are always respected. Device matrix and golden sizes: CLAUDE.md section 9 (verify against current device specs before freezing) [Unverified].

## 12. Golden specimen sheets (screenshots)

`cd packages/design_system && flutter test` (regenerate with `--update-goldens`). Files in `packages/design_system/test/goldens/`, named `BK-019_<sheet>_<ar|en>_<device>_landscape.png`, devices `ipad11` (1194 × 834) and `phone_small` (800 × 360), 2× pixel ratio, real Cairo font, tolerant comparator 0.05 %.

| Sheet | Modes |
| --- | --- |
| `colours` (swatch, hex, computed ratio, grade) | standard, `_low_stimulation`, `_high_contrast` |
| `typography` (type scale, mixed text) | standard |
| `components` (buttons, card, chips, progress, dialog) | standard, `_low_stimulation`, `_high_contrast` |
| `child_elements` (rail, world tiles with real icons, 64 dp game targets, replay, stats) | standard, `_low_stimulation`, `_high_contrast` |

40 PNGs (10 sheets × 2 languages × 2 devices). The sheets are scaled down to fit `phone_small`; on `ipad11` they are shown at true size. Captions in the sheets are test-only specimen labels, not app strings.

## 13. Implementation map (`packages/design_system/lib/src/`)

| File | Content |
| --- | --- |
| `colors.dart` | `BinaaColors` – standard-mode values (all previous names kept; new: `primaryLight`, `secondaryDeep`, `tertiaryLight`, `brandBlush`, `outlineStrong`, `error`, `focus`) |
| `tokens.dart` | `BinaaThemeMode`, `BinaaTokens` (`ThemeExtension`, three const sets, `resolve`, `of`, `cardDecoration`, `primaryButtonDecoration`) |
| `theme.dart` | `BinaaTheme.light()` (unchanged entry point), `lowStimulation()`, `highContrast()`, `forMode()`, `resolve()`, `fromTokens()` |
| `typography.dart` | `BinaaFonts`, `BinaaTypeScale` |
| `child.dart` | `BinaaFixedSizes` (D61 scale), `BinaaChildTypeScale`, `BinaaChildSizes` |
| `spacing.dart`, `sizes.dart`, `breakpoints.dart` | `BinaaSpacing`, `BinaaRadius`, `BinaaSizes`, `WindowSizeClass`, `BinaaBreakpoints` |
| `effects.dart`, `motion.dart` | `BinaaShadows` (+ `none`), `BinaaGradients`, `BinaaMotion` |
| `world_colors.dart` | `BinaaWorldColors` (+ `all`), `BinaaWorldColor.adaptTo` |
| `waves.dart` | `BinaaWaveBackground` – wave gradients from the mode tokens; paints only the flat background when `decorativeWaves` is off |

No app widget uses `BinaaColors` / `BinaaShadows` / `BinaaGradients` directly (BK-039, BK-097).

## 14. Open questions

1. Approve the refined brand palette (section 2.1) as the working palette until AR-001, or wait for the vector logo?
2. Approve the low-stimulation and high-contrast token sets (section 9)? Should the specialist be able to lock them (D33 lets guardians change comfort settings)?
3. Arabic digits in child screens: Arabic-Indic (١٢٣) or Western (123)? The references use Western digits.
4. Progress green darkened from `#3DBE6C` to `#1A904D` for 3:1 against the track – acceptable, or keep the brighter reference green and rely on the text value?
5. Cairo for both languages, or a separate Latin family for English?
