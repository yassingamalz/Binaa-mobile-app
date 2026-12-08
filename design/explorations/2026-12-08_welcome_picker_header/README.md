# Welcome and picker: same logo place and background (2026-12-08)

Examples asked by the user after the phone test, to choose one. Screenshots of
the real app (web build), phone 412 × 915, Arabic and English.

- `current_before_examples.png` – before: logo and background differ.
- Example A (`example_A_*`): the picker takes the welcome background; logo at the
  welcome's size and place on both screens.
- Example B (`example_B_*`): the welcome takes the picker background (clouds and
  leaves); logo at the picker's size and place; the welcome scene without its
  background, from the user's green-screen picture
  (`design/references/BK-103/BK-103_01d_welcome_scene_green_background.png`).
- In both: the text under the logo moved down (about 20 dp gap).
- `welcome_scene_transparent_from_green.png` – green key removed (used in B);
  `..._from_magenta.png` – the earlier magenta version (hijab colour close to
  the key).
- `header_variants_code.patch` – the temporary preview code
  (`--dart-define=HEADER_VARIANT=1|2`); not in the app. Apply with
  `git apply` from the repository root.

Status: the user chose A on 2026-12-08 (D62); implemented in BK-108. D61 still open.
