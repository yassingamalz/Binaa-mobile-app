# Rotate-phone screen A-ROTATE: three looks (2026-12-08)

Examples asked by the user for BK-109, to choose one. Pictures of the real
screen (golden test renders with the app fonts), iPhone class 393 × 852 and
small Android 360 × 800, portrait, Arabic left and English right.

Same in all three looks:
- One sentence from the ARB files: «أدِر الهاتف لنبدأ اللعب» / "Turn your phone
  to start playing" (Arabic copy to be reviewed by the center).
- A phone drawn with the design tokens turns a quarter (3.6 s per cycle):
  upright with two orange arrows → slow turn → sideways for a moment → fades
  and comes back upright (`animation_frames_ar_iphone.png`).
- When the phone is in landscape the module opens by itself.
- «متابعة / Continue» appears after 3 s (for phones with rotation locked);
  it opens the module and the app turns to landscape.
- Back button in the corner (start side, D46) → picker.
- Low stimulation: the same turn, slower (6 s), colours softer, no wave
  movement; with the system "reduce motion" the phone stands still.
- Tablets already in landscape never see the screen.

| Look | Files | What it is |
|---|---|---|
| A – logo | `example_A_logo_*` | Welcome background and waves, logo at the usual place (same as welcome and picker), phone in the middle, sentence, outlined «Continue» |
| B – card | `example_B_card_*` | Welcome background and waves, no logo; one white card with phone, sentence and a filled «Continue» |
| C – plain | `example_C_plain_*` | Plain soft background, no waves, no logo; bigger phone, sentence, «Continue» as a small underlined link |

`*_modes_ar_iphone.png`: low-stimulation (left) and high-contrast (right).
`examples_preview_test.dart.txt`: the temporary test that made the pictures
(copy to `apps/benaa_app/test/` and run with `--update-goldens`).

Status: the user chose A on 2026-12-08 (D63); implemented in BK-109. Looks B and C and the preview switch were removed from the code; `examples_preview_test.dart.txt` works only with commit 0786657 or earlier.
