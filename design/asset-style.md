# Asset style guide – final proposal (pending user approval)

Status: proposed in BK-019 (design system, Batch 04), 2026-12-06. Replaces the draft used for AR-003 – AR-006. **Pending user approval** (CLAUDE.md section 7). Full design system: `docs/10-design-system.md`.

Colours: refined in BK-019 by sampling the raster logo `assets/brand/logo.jpg` (median of each colour cluster). **Still estimates until the vector logo AR-001 arrives** [Assumption – pending AR-001].

| Role | Hex | Draft value (AR-003 – AR-006) |
| --- | --- | --- |
| Deep purple (leaf, word mark) | `#7B0192` | `#8E24AA` |
| Magenta (lower petals) | `#FA17A2` | `#E91E8C` |
| Orange (middle petal) | `#FA9507` | `#F7941D` |
| Blush (face silhouette) | `#FCD6D5` | `#FBE3DE` |

The delivered assets AR-003 – AR-006 were generated with the draft hex values. They match the refined palette closely enough to keep [Suggestion]; new assets use the values above.

## 1. Two illustration families

The delivered assets show two styles. Each asset request says which family it belongs to.

| Family | Used for | Look (from the delivered files) |
| --- | --- | --- |
| **A – 2D soft illustration** | Characters, scenes, decorations (AR-003 `scenes/welcome_hero.png`, AR-004 `characters/boy_*.png`, AR-006 `decor/*.png`), later rewards and badges with characters | Flat-to-soft 2D digital painting, rounded shapes, gentle gradients and soft shading, warm calm light, no hard outlines or thin dark outlines only |
| **B – soft 3D glossy icon** | Skill-world icons (AR-005 `worlds/world_*.png`), later object icons (rewards, activity objects) | One rounded object per icon, "clay / toy" 3D look, glossy highlights, soft contact shadow, saturated but soft colours, transparent background, no outline, readable at 64–128 px |

## 2. Style blocks (paste at the start of every ChatGPT prompt)

**Block A – characters, scenes, decorations**
> Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark.

**Block B – icons and objects**
> Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background.

## 3. Fixed character descriptions (paste in place of the placeholders)

- **<MASCOT BOY>**: a cheerful boy about 5 years old with curly brown hair, big brown eyes and rosy cheeks, wearing a mustard-yellow hoodie, blue trousers and a purple backpack.
- **<GIRL>**: a cheerful girl about 5 years old with curly brown hair in two puffs tied with orange hair ties, big brown eyes and rosy cheeks, wearing a pink hoodie with white drawstrings and a purple backpack (as `apps/binaa_app/assets/illustrations/characters/girl_avatar.png`; user 2026-12-19).
- **<SPECIALIST>**: a friendly young female specialist with a purple hijab and a white lab coat, warm smile.
- **<PARENTS>**: a friendly father with a short beard and a grey sweater, and a mother with a purple hijab.

## 4. Formats

| Asset type | Format | Notes |
| --- | --- | --- |
| Character pose | PNG, transparent, 1024 × 1024, centred, 10 % padding | Same character description in every pose; full body unless the request says avatar |
| Avatar | PNG, transparent, 1024 × 1024, head and shoulders in a circle-safe area (central 80 %) | Shown in a circular frame |
| Scene | PNG, 1600 × 1200 (landscape), with background | Calm empty area for text added in Flutter |
| World / object icon | PNG, transparent, 512 × 512 minimum (1024 preferred), centred, 8–10 % padding | Family B; one object; readable at 64 px |
| Decoration | PNG, transparent, size per request | Low contrast against the app background |

## 5. Rules

- One asset per prompt; keep the same character description for every pose.
- Things with a standard shape (fridge, cooker, washing machine, vehicles…) keep their real-life proportions, parts and usual colours, so that a child recognises them; only the material is soft and glossy (user, 2026-12-23: "خلينا قريبين من الشكل بتاعها علشان الطفل ميبقاش مش قادر يحدد").
- Transparent background PNG unless the request says otherwise.
- No text in images: all text is added in Flutter from ARB files.
- Calm colours; no flashing, strobing or high-contrast stripes / patterns; no busy backgrounds behind characters (low-stimulation mode).
- Large brand-colour areas use the soft tints; the saturated purple / magenta / orange appear in details (clothes, objects, accents), as in the references.
- Never use colour as the only difference between two answer options in an exercise image (high-contrast mode, NFR-A11Y-05), except in colour-recognition tasks.
- Original characters only; no known characters, brands or copyrighted designs.
- High-contrast and low-clutter variants are requested per asset only when the request says so [Suggestion].
- The user confirms usage rights of generated images under the ChatGPT/OpenAI terms of their account.
