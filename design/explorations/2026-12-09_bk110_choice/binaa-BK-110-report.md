# Binaa – BK-110 report (2026-12-09)

Boy / girl choice A-GENDER before Skill Building. Branch `ccr-059853c4-27sm4l`, from `main` at `b1b8af0`.

## Decisions used (D70, interactive answers of 2026-12-09, word for word)
- Scope: "OK, go (Recommended)"
- When: "Every time, last marked (Recommended)"
- Arabic text: "Text and voice (Recommended)"
- Card scene: "Drawn in Flutter (Recommended)"

## Done
1. **Girl poses AR-018 cleaned**: halo removed, figure fully opaque, 1024 × 1024 framed like `boy_*.png` (`tool/assets/clean_ar018.py`). The delivered files are unchanged in `design/references/BK-110/`. Before/after: `design/explorations/2026-12-09_bk110_girl_cleanup/`.
2. **Screen A-GENDER** «من سيلعب اليوم؟ / Who's playing today?», using the picker layout (now shared as `EntryCardsScreen`): logo, back button and title with rays at the picker's place (D62). Picker goldens unchanged. Two cards «ولد / Boy» and «بنت / Girl»: character waving, scene drawn in Flutter with the same colours for both (new `BenaaChoicePalette`), word in a white pill, Cairo 800.
3. **Last choice**: kept only on this device (`shared_preferences`, one word "boy"/"girl", never logged), marked with a purple frame and a tick badge; screen readers hear "selected – Last choice".
4. **Flow**: picker → «تنمية المهارات» → choice → turn phone (phones in portrait) → C01. Tablets in landscape go straight to C01. Back from the turn-phone screen returns to the choice.
5. **Voice and text for a girl**: on-screen «أديري الهاتف لنبدأ اللعب»; voice «يلّا يا بطلة! لِفّي التليفون علشان نبدأ نلعب!» (Laomedeia, same prompt as the boy clip). English stays the same words and clip.

## Checks
- `flutter analyze`: no issues.
- `flutter test`: app 764 (the 24 new goldens and 32 new tests included; 707 before), design system 63, core models 57 – all pass.
- New: `test/bk110_golden_test.dart` (24 goldens), `test/bk110_choice_test.dart` (32 tests: flow, last choice, voice/text per gender, layout on the 5 devices, system font 2.0).
- Voice: the Arabic transcript writes «بطل» for every take (the transcriber normalises); a phonetic check heard «batala … liffi» on the chosen take three times out of three. **Final check: your ear.**
- APK: `binaa-BK-110-2026-12-09.apk` (release, `config/dev.json`, built with Google's Maven mirror).
- Not verified: CI on GitHub, iOS build, the app on a real phone.

## Screenshots awaiting your approval
`design/explorations/2026-12-09_bk110_choice/`
- `BK-110_choice_reference_vs_app.png` – reference vs app, Arabic and English (iPhone)
- `BK-110_last_choice_modes_rotate_iphone.png` – last choice marked, low stimulation, high contrast, turn-phone for a girl (ar/en)
- `BK-110_devices_portrait.png` – phone_small, tablet_android, ipad11, ipad13
- `BK-110_tablets_landscape.png` – tablets in landscape (cards side by side)
- All 24 PNGs: `apps/benaa_app/test/goldens/BK-110_*.png`

## Differences from the reference (kept as approved, only reported – L27)
- Back button and logo as on the approved picker (D62, D67): light button on the start side, the real logo.
- The boy is the AR-004 boy (the reference boy has eyelashes); his hand rays are drawn in Flutter so both cards look alike.
- The scene is drawn (D70): hills, cloud and leaves are simpler shapes than in the picture.
- The last-choice mark (frame + badge) is not in the reference; it comes from D70.

## Notes
- New dependency `shared_preferences` (BSD-3, flutter.dev, local storage only), added to `tool/checks/allowed_dependencies.txt`.
- `DeviceChildGenderStore` (real device storage) is not covered by a unit test; tests use the in-memory store. To check on the phone: choose «بنت», close the app, open it again → «بنت» is marked.
- Next in the agreed order: voices on C01/C02 (Laomedeia ar / Puck en, D64).
