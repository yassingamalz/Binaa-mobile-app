# Asset requests

Images and references the user provides. ChatGPT prompts start with the style block from `design/asset-style.md` (created in Batch 04).

Content pictures in the app (BK-117, 2026-12-21): the 1024 px PNGs of AR-028 – AR-034 and the AR-030 faces are bundled as 512 px WebP (`content/shared/images/…/*.webp`, ffmpeg, quality 90, alpha kept); the originals stay in `design/originals/content-images/` with the same folders. New content pictures follow the same rule: generate at 1024 px, keep the original there, bundle the WebP.

### AR-001 – Logo vector file
- For: BK-019 (design system) · Status: Requested – still missing; current file `assets/brand/logo.jpg` is a JPG with a black background (cause of "Logo su riquadro nero"). Provisional `apps/binaa_app/assets/brand/logo_transparent.png` derived from it on 2026-12-06 (D36). 2026-12-21: not generated with Codex CLI (raster only, and it would change the Center's real logo); user answer "Chiedo il file al Centro (Recommended)": the original vector comes from the Center
- Files needed: original Binaa logo as SVG or AI (or PDF/EPS)
- Format: vector; if possible also the official colour codes
- Destination: assets/brand/
- ChatGPT prompt: not applicable – original file from Binaa Center, not to be generated.
- Acceptance: confirms or corrects the estimated hex values (#8E24AA, #6A1B9A, #E91E8C, #F7941D, #FBE3DE)

### AR-002 – Home screen reference (ChatGPT)
- For: BK-032 (home redesign) · Status: Received (2026-12-06, 9 images in design/references/BK-032/)
- Files needed: one or more images of the Binaa home screen, Arabic version first; ideally phone landscape and tablet landscape (D8: Skill Building in landscape)
- Format: PNG or JPG, any size
- Destination: design/references/BK-032/
- ChatGPT prompt (paste as is; style guide `design/asset-style.md` does not exist yet, so the style is written out):
  "Design a mobile app home screen for 'Binaa' (بناء), an Arabic-first app of a center for children with developmental, learning and communication difficulties. Arabic right-to-left layout, tablet landscape. Colours from the logo: deep purple #8E24AA, magenta #E91E8C, orange #F7941D, soft blush #FBE3DE background, white cards. Calm, premium, friendly and child-oriented but professional; soft colours, minimal distractions, large touch targets, rounded shapes, original flat 2D illustration style. Show: the Binaa logo area, a greeting, one large main card for the module 'تنمية المهارات' (Skill Building) and a small language switch. No real photos, no known characters or brands."
- Acceptance: shows layout and style; text in the image is only a guide (all UI text comes from ARB files, CLAUDE.md section 7)

> AR-003 – AR-006: every prompt starts with the **style block** from `design/asset-style.md` (draft, pending your approval). Paste the style block first, then the asset text. Generate one file per prompt; ask ChatGPT for a **transparent background PNG**.

### AR-003 – Welcome hero scene
- For: BK-032 (welcome, reference BK-032_01) · Status: Integrated in BK-033 – (2026-12-06) – delivered 1448 × 1086 (same 4:3 ratio, smaller than 1600 × 1200, not upscaled); includes purple/orange wave corners in the image
- Files needed: welcome_hero.png
- Format: PNG, 1600 × 1200, soft room background included, characters on the left two thirds, calm empty space at the top
- Destination: assets/illustrations/scenes/
- ChatGPT prompt (paste as is): "<STYLE BLOCK> Scene: <MASCOT BOY> sitting at a small table stacking colourful wooden blocks, next to <SPECIALIST> who smiles and helps him. Bright calm therapy room with a large arched window, a plant and a shelf with books and a teddy bear, soft lilac and blush tones. No text, no letters, no numbers, no logos. Plain, uncluttered."
- Acceptance: matches asset-style.md, same characters as AR-004, no text, readable at phone size

### AR-004 – Mascot boy, 3 poses + avatar
- For: BK-032 (child home, skills world; references BK-032_03, _05) · Status: Integrated in BK-033 – (2026-12-06) – 4 poses, resized 1254 → 1024, alpha OK (avatar sent twice, identical)
- Files needed: boy_cheer.png (fist raised, happy), boy_point.png (pointing to the side, excited), boy_wave.png (waving hello), boy_avatar.png (head and shoulders, smiling, for a round avatar)
- Format: PNG, transparent background, 1024 × 1024, centred, 10% padding
- Destination: assets/illustrations/characters/
- ChatGPT prompt (one per pose, paste as is and change only the pose): "<STYLE BLOCK> Character: <MASCOT BOY>. Pose: <POSE>. Full body (avatar: head and shoulders only). Transparent background. No text, no letters, no logos. Plain, uncluttered."
- Acceptance: same face, hair, hoodie and backpack in every pose; readable at 128 px

### AR-005 – Icons of the 9 skill worlds
- For: BK-032 (child home, skills world) · Status: Integrated in BK-033 – (2026-12-06) – 9/9 icons, resized 1254 → 512, alpha OK, no letters or numbers
- Files needed (one prompt each): world_thinking.png (pink brain with a small blue puzzle piece), world_focus.png (target with an arrow in the centre), world_shapes_colors.png (blue cube, orange cone, pink sphere), world_sounds.png (blue headphones with a sound wave), world_speech.png (purple and orange speech bubbles with three dots), world_motor.png (hand stacking colourful blocks), world_emotions.png (three round faces: happy yellow, sad blue, cross pink), world_learning.png (open book with colourful blank pages and an abacus – no letters or numbers), world_independence.png (toothbrush in a cup and a folded towel)
- Format: PNG, transparent background, 512 × 512, centred, 10% padding
- Destination: assets/illustrations/worlds/
- ChatGPT prompt (paste as is, change only the object): "<STYLE BLOCK> A single friendly 3D-looking icon of <OBJECT>, soft glossy shading, rounded shapes. Transparent background. No text, no letters, no numbers, no logos. Plain, uncluttered."
- Acceptance: all 9 look like one family; readable at 96 px; no letters or numbers

### AR-006 – Soft nature decorations
- For: BK-032 (backgrounds of child screens) · Status: Integrated in BK-033 – (2026-12-06) – plants resized 1254 → 1024; hills delivered 2172 × 724 (3:1 instead of 4:1, kept as is)
- Files needed: deco_plants_corner.png (a cluster of soft green leaves for a bottom corner), deco_hills.png (wide gentle green-yellow hills strip with a few small plants)
- Format: PNG, transparent background; deco_plants_corner 1024 × 1024, deco_hills 2400 × 600
- Destination: assets/illustrations/decor/
- ChatGPT prompt (paste as is): "<STYLE BLOCK> Decorative element: <ELEMENT>. Soft, low contrast, calm, suitable as a background detail. Transparent background. No text, no letters, no logos. Plain, uncluttered."
- Acceptance: does not distract; works in low-stimulation mode at reduced opacity

### AR-007 – Pointing boy, bent arm (optional)
- For: BK-034 (skills world) · Status: Proposed – optional, nothing blocked
- Files needed: boy_point_bent.png
- Format: PNG, transparent background, 1024 × 1024, centred, 10% padding
- Destination: assets/illustrations/characters/
- ChatGPT prompt (paste as is): "<STYLE BLOCK> <MASCOT BOY>, three-quarter view, upper body to mid-thigh, pointing with the index finger of a bent arm close to his cheek, happy open smile. No text, no letters, no logos. Transparent background. Plain, uncluttered."
- Acceptance: same character as AR-004; lets the mascot keep the reference size without covering tiles

### AR-008 – Leaf sprigs for tile corners (optional)
- For: BK-034 (child home tiles) · Status: Proposed – optional
- Files needed: deco_tile_leaves.png
- Format: PNG, transparent background, 512 × 256
- Destination: assets/illustrations/decor/
- ChatGPT prompt (paste as is): "<STYLE BLOCK> A pair of small soft green leaf sprigs, one curving left and one curving right, gentle pastel greens, for the lower corners of a rounded card. No text, no letters, no logos. Transparent background. Plain, uncluttered."
- Acceptance: matches AR-006 style

### AR-009 – Training card sky scene (optional)
- For: BK-034 (child home training card) · Status: Proposed – optional (today drawn in code)
- Files needed: training_sky_scene.png
- Format: PNG, opaque, 1600 × 480
- Destination: assets/illustrations/scenes/
- ChatGPT prompt (paste as is): "<STYLE BLOCK> A wide calm painted landscape: soft blue sky with a few round white clouds, gentle green hills and small bushes at the bottom, detail on one third, the rest fading to very pale sky. No characters, no text, no letters, no logos. Plain, uncluttered."
- Acceptance: matches asset-style.md

> AR-010 – AR-012 (BK-099): screen references, not app assets. AR-010/011 prompts replaced on 2026-12-08 (below); the old ones are in git history. Paste the prompt as is (style block A is already included). Text in the images is only a guide: all UI text comes from ARB files. Ask ChatGPT for **landscape, 20:9 (phone)**; if possible a second image in **4:3 (tablet)**.

### AR-010 – Child home (C01) reference, landscape – new family
- For: BK-099 · Status: Integrated (2026-12-08) – received: BK-099_01 phone, BK-099_01b tablet, BK-099_01c without text (design/references/BK-099/). Card picture cropped from 01c, blank button painted over → apps/binaa_app/assets/illustrations/scenes/child_home_training.jpg (1200 × 390). Note: 01c still had a blank button and two blank counter pills (not fully text-free)
- Files needed: BK-099_01_child_home_reference.png (phone 20:9); BK-099_01b_child_home_tablet_reference.png (tablet 4:3); BK-099_01c_child_home_no_text.png (phone, no text – I crop the card picture from it)
- Format: PNG or JPG, any size, landscape
- Destination: design/references/BK-099/
- Attach in ChatGPT: design/references/BK-103/BK-103_01_welcome_portrait_reference.png; design/references/BK-103/BK-103_02_picker_portrait_reference.png; design/references/BK-101/BK-101_01_rail_and_coming_soon_reference.png; apps/binaa_app/assets/illustrations/characters/boy_cheer.png
- ChatGPT prompt 1/3 (paste as is):
  "Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs.

  Same family as the attached app screens: light blush-to-lilac background; soft flowing waves in the corners – purple-to-magenta on the top-left and bottom-left, orange on the top-right and bottom-right – that frame the screen and never cover content; white rounded cards with a very soft purple shadow; deep purple #7B0192 pill buttons with white text; dark purple titles. The same cheerful boy as in the attached pictures: about 5 years old, curly brown hair, big brown eyes, rosy cheeks, mustard-yellow hoodie with white drawstrings, blue trousers, purple backpack. Real app proportions: normal readable text, one clearly dominant button about 56 px tall on a phone, touch areas at least 48 px, nothing oversized, lots of calm space. Keep any text short; it is only a guide.

  Design the CHILD HOME screen of this app for a phone in LANDSCAPE (20:9, like 852 × 393 points), Arabic right-to-left. Very simple, only 4 groups:
  1) a white rounded side menu on the RIGHT edge, as in the attached rail picture: a plain rounded area at its top for the logo (do not draw a logo), then 6 items, each a simple icon with a short label (home, skills, my progress, achievements, rewards, settings); the selected item is a filled deep purple pill with a white icon and label – home selected;
  2) top: a short greeting «أهلًا يا بطل» next to a small round avatar of the boy;
  3) centre: ONE wide white card «تدريب اليوم» with a soft outdoor picture of the boy cheering with a raised fist on the left part of the card, one short line of subtitle, and ONE large deep purple pill button «ابدأ» with a play icon – the main action of the screen;
  4) a small row with only two counters: stars and medals, western digits.
  No grid of skill tiles, no progress bars, no percentages, no level, no extra text, no busy decorations. Full screen, no phone status bar."
- ChatGPT prompt 2/3 (paste as is, same chat):
  "Now the same screen for a TABLET in LANDSCAPE (4:3, like 1194 × 834 points): the same elements and places, a little larger, more calm space. Full screen, no status bar."
- ChatGPT prompt 3/3 (paste as is, same chat):
  "Now the phone image again, identical, but without any text, letters, numbers, icons or logo area: keep only the background, the waves, the cards, the button shapes and the picture of the boy."
- Acceptance: Max 4 groups; the start button clearly dominant; rail on the right; same waves, palette and boy as the welcome/picker; nothing oversized (D61).

### AR-011 – Skills world (C02) reference, landscape – new family
- For: BK-099 · Status: Integrated as reference (2026-12-08) – received 4 variants (rail, rail pills, hamburger, no rail; design/references/BK-099/BK-099_02*); rail chosen by the user: D68 B. C02 is built in Flutter (AR-005 icons); world names stay the taxonomy names (ARB), not the reference labels. Tablet version: not delivered (not needed, the layout adapts)
- Files needed: BK-099_02_skills_world_reference.png (phone 20:9); BK-099_02b_skills_world_tablet_reference.png (tablet 4:3)
- Format: PNG or JPG, any size, landscape
- Destination: design/references/BK-099/
- Attach in ChatGPT: design/references/BK-103/BK-103_01_welcome_portrait_reference.png; design/references/BK-101/BK-101_01_rail_and_coming_soon_reference.png; design/references/BK-032/BK-032_05_skills_world_reference.png (for the 9 icons)
- ChatGPT prompt 1/2 (paste as is):
  "Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs.

  Same family as the attached app screens: light blush-to-lilac background; soft flowing waves in the corners – purple-to-magenta on the top-left and bottom-left, orange on the top-right and bottom-right – that frame the screen and never cover content; white rounded cards with a very soft purple shadow; deep purple #7B0192 pill buttons with white text; dark purple titles. The same cheerful boy as in the attached pictures: about 5 years old, curly brown hair, big brown eyes, rosy cheeks, mustard-yellow hoodie with white drawstrings, blue trousers, purple backpack. Real app proportions: normal readable text, one clearly dominant button about 56 px tall on a phone, touch areas at least 48 px, nothing oversized, lots of calm space. Keep any text short; it is only a guide.

  Design the SKILLS WORLD screen of this app for a phone in LANDSCAPE (20:9, like 852 × 393 points), Arabic right-to-left.
  1) a white rounded side menu on the RIGHT edge, as in the attached rail picture: a plain rounded area at its top for the logo (do not draw a logo), then 6 items, each a simple icon with a short label (home, skills, my progress, achievements, rewards, settings); the selected item is a filled deep purple pill with a white icon and label – skills selected;
  2) a short title «عالم المهارات» with one short subtitle line at the top;
  3) 9 large rounded tiles in two rows (5 on top, 4 below, the second row centred), generous equal spacing; each tile one soft pastel colour with ONE soft 3D glossy icon – the same 9 icons as in the attached skills world picture (brain with puzzle piece, target, cube-cone-sphere, headphones, speech bubbles, hand stacking blocks, three faces, open book with abacus, toothbrush cup and towel) – and a one- or two-word label under it. The learning icon has NO letters or numbers.
  No mascot, no progress bars, no percentages, no stars on tiles, no extra decorations inside the tiles. Full screen, no phone status bar."
- ChatGPT prompt 2/2 (paste as is, same chat):
  "Now the same screen for a TABLET in LANDSCAPE (4:3, like 1194 × 834 points): same elements, tiles a little larger, more space. Full screen, no status bar."
- Acceptance: Tiles large and evenly spaced; little decoration; same icons as AR-005 (already in the app); rail on the right; same family as the welcome.

### AR-012 – Welcome reference, simplified
- For: BK-099 · Status: Closed (2026-12-08) – superseded by AR-015 (portrait welcome, D53); user answer on the review page «Binaa – screens and pictures to generate», word for word: "agree" (close proposal)
- Files needed: BK-099_03_welcome_reference.png (phone landscape), optional tablet version
- Format: PNG or JPG, any size
- Destination: design/references/BK-099/
- ChatGPT prompt (paste as is):
  "<same Style paragraph as AR-010>
  Design the WELCOME screen of the same children's app, phone in LANDSCAPE (20:9), Arabic right-to-left layout. Only: a logo area (leave a plain rounded placeholder, do not draw a logo), one short tagline, ONE big rounded purple 'start' button, a small pill language switch (Arabic / English) in the top corner, and on the other side a calm illustration of the same boy (curly brown hair, mustard-yellow hoodie, blue trousers, purple backpack) waving. Lots of empty space, calm pale background, no extra text, no busy decorations. Full screen, no phone status bar."
- Acceptance: one main action; language switch never overlaps other elements; RTL; matches asset-style.md


### AR-013 – Coming-soon scene and laurel branches
- For: BK-101 · Status: Received (2026-12-06), integrated in BK-101
- Files: assets/illustrations/scenes/coming_soon_scene.png (transparent, 1448 × 1062); assets/illustrations/decor/laurel_left.png, laurel_right.png (white background removed and split by Claude Code from the delivered image)
- Note: the scene has Arabic text «قريباً» on the sign and the logo on the flag (CLAUDE.md §7: no text inside images). In English the sign stays Arabic.
- Optional follow-up [Suggestion] – same scene with an EMPTY sign, prompt (paste with the image attached):
  "Same illustration, identical in every detail, but the wooden sign is blank: no letters, no text. Keep the transparent background."

> AR-014 – AR-016 (D53: portrait on phone). Screen references, not app assets. Paste the prompt as is. Ask for **portrait 9:19.5 (phone)**. The style paragraph is the same as in AR-010. Text in the image is only a guide.

### AR-014 – Splash screen reference (lively)
- For: BK-102 · Status: Received 2026-12-07 (design/references/BK-102/BK-102_01_splash_reference.png); used as the splash picture, cropped above the bar (assets/illustrations/scenes/splash_scene.png)
- Files needed: BK-102_01_splash_reference.png
- Destination: design/references/BK-102/
- ChatGPT prompt (paste as is):
  "<same Style paragraph as AR-010>
  Design the SPLASH screen of the same children's app 'Binaa', phone in PORTRAIT (9:19.5). Lively and playful but in the app style: light blush-to-lilac gradient background, soft purple–magenta and orange waves in the corners, a large plain rounded area in the centre for the logo (do not draw a logo, leave it empty), a few soft clouds, stars and plants around, the cheerful boy (curly brown hair, mustard-yellow hoodie, blue trousers, purple backpack) jumping happily near the bottom, a small soft loading indicator. No text, no letters. Full screen, no phone status bar."
- Acceptance: lively, brand colours, empty logo area, matches docs/21

### AR-015 – Welcome reference, portrait
- For: BK-103 · Status: Received 2026-12-07 (BK-103_01 full screen, BK-103_01b background without text); scene cropped to assets/illustrations/scenes/welcome_portrait_scene.png · Replaces AR-012 (landscape)
- Files needed: BK-103_01_welcome_portrait_reference.png
- Destination: design/references/BK-103/
- ChatGPT prompt (paste as is; attach BK-032_01_welcome_reference.png as style reference):
  "<same Style paragraph as AR-010>
  Redesign the attached WELCOME screen for a phone in PORTRAIT (9:19.5), same style, colours and characters, Arabic right-to-left. From top to bottom: a plain rounded logo area (do not draw a logo), a short title and subtitle area, the illustration of the boy building blocks with the friendly specialist in a purple hijab, page dots, one big purple pill button 'start now', one white outlined pill button 'sign in', a small pill language switch in the top corner. Corner waves purple–magenta and orange. Playful and lively but not crowded. Full screen, no phone status bar."
- Acceptance: same style as BK-032_01; portrait; RTL

### AR-016 – Picker reference, portrait (Skill Building / Parent)
- For: BK-103 · Status: Received 2026-12-07 (BK-103_02 full screen, BK-103_02b without text); card pictures cropped to assets/illustrations/scenes/picker_card_skills.png and picker_card_parent.png
- Files needed: BK-103_02_picker_portrait_reference.png
- Destination: design/references/BK-103/
- ChatGPT prompt (paste as is; attach BK-032_02_role_selection_reference.png as style reference):
  "<same Style paragraph as AR-010>
  Redesign the attached ROLE SELECTION screen for a phone in PORTRAIT (9:19.5), same style, Arabic right-to-left. Only TWO big rounded cards, one above the other: card 1 'Skill Building' with the cheerful boy and a few glossy toy icons (blocks, puzzle piece, star); card 2 'Parent' with the friendly father with a short beard and grey sweater and the mother with a purple hijab. Logo area at the top (plain, do not draw a logo), short title, a back button. Corner waves purple–magenta and orange, light blush background. Playful and lively, large touch areas. Full screen, no phone status bar."
- Acceptance: two cards only (D54); portrait; RTL

### AR-017 – Specialist card picture and specialist character
- For: BK-103 (A04 third card «الأخصائي»), later S01 · Status: Received 2026-12-07
- Files: design/references/BK-103/BK-103_03_specialist_card_reference.png → cropped to assets/illustrations/scenes/picker_card_specialist.png; transparent character → assets/illustrations/characters/specialist_desk.png
- Also received: BK-103_02c_picker_portrait_background_no_waves.png (picker background without waves)

> AR-018 – AR-027 (proposed 2026-12-08, review page «Binaa – screens and pictures to generate»): order of need 1–12 together with AR-010/011. AR-018 – AR-020 are needed now (BK-110, BK-101); AR-021 – AR-027 are for later screens (C03–C09). Status stays Proposed until the user ticks «will generate / later / skip».

### AR-018 – Girl character matching the boy – 3 poses + avatar
- For: BK-110 (boy/girl choice), later every child screen · Status: Integrated (2026-12-09) – cleaned by tool/assets/clean_ar018.py (halo removed, opaque, 1024² framed like boy_*.png) into apps/binaa_app/assets/illustrations/characters/girl_*.png; delivered files kept in design/references/BK-110/; before/after in design/explorations/2026-12-09_bk110_girl_cleanup/. (Received 2026-12-08: avatar 1254² RGBA; the 3 poses 1024 × 1536 with a glow halo and no fully opaque alpha.)
- Files needed: girl_wave.png (waving hello); girl_cheer.png (fist raised, happy); girl_point.png (pointing to the side, excited); girl_avatar.png (head and shoulders, smiling)
- Format: PNG, transparent background, 1024 × 1024, centred, 10 % padding
- Destination: apps/binaa_app/assets/illustrations/characters/
- Attach in ChatGPT: apps/binaa_app/assets/illustrations/characters/boy_wave.png; apps/binaa_app/assets/illustrations/characters/boy_cheer.png
- ChatGPT prompt 1/4 (paste as is):
  "Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark.

  Character: a cheerful girl about 5 years old, the same age, size and drawing style as the attached boy, dark brown curly hair in two soft puffs tied with orange hair ties, big brown eyes, rosy cheeks, wearing a soft pink hoodie with white drawstrings, blue trousers and a purple backpack. Pose: waving hello with one hand, happy open smile. Full body, three-quarter front view, the same framing and size as the attached boy. Transparent background. Plain, uncluttered."
- ChatGPT prompt 2/4 (paste as is, same chat):
  "Same girl, identical face, hair and clothes. Pose: both fists raised, cheering, very happy. Full body. Transparent background. No text."
- ChatGPT prompt 3/4 (paste as is, same chat):
  "Same girl, identical face, hair and clothes. Pose: pointing to the side with one hand, excited. Full body. Transparent background. No text."
- ChatGPT prompt 4/4 (paste as is, same chat):
  "Same girl, identical face, hair and clothes. Head and shoulders only, smiling, centred so it fits inside a circle. Transparent background. No text."
- Acceptance: Same family and proportions as boy_*.png; same face/hair/clothes in every pose; readable at 128 px. Hair and clothes are my proposal – change them in your note.

### AR-019 – Boy / girl choice screen (A-GENDER) reference, portrait
- For: BK-110 – only if D66 is A or C · Status: Integrated (2026-12-09) – layout and scene colours from BK-110_01/01b; the scene is drawn in Flutter (D70), not cropped. Note: the boy there has eyelashes and does not look like boy_wave (AR-004); the app uses the AR-004 boy
- Files needed: BK-110_01_gender_choice_reference.png; BK-110_01b_gender_choice_no_text.png (I crop the two card pictures from it)
- Format: PNG or JPG, portrait 9:19.5
- Destination: design/references/BK-110/
- Attach in ChatGPT: design/references/BK-103/BK-103_02_picker_portrait_reference.png; apps/binaa_app/assets/illustrations/characters/boy_wave.png; girl_wave.png (from AR-018)
- ChatGPT prompt 1/2 (paste as is):
  "Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs.

  Same family as the attached app screens: light blush-to-lilac background; soft flowing waves in the corners – purple-to-magenta on the top-left and bottom-left, orange on the top-right and bottom-right – that frame the screen and never cover content; white rounded cards with a very soft purple shadow; deep purple #7B0192 pill buttons with white text; dark purple titles. The same cheerful boy as in the attached pictures: about 5 years old, curly brown hair, big brown eyes, rosy cheeks, mustard-yellow hoodie with white drawstrings, blue trousers, purple backpack. Real app proportions: normal readable text, one clearly dominant button about 56 px tall on a phone, touch areas at least 48 px, nothing oversized, lots of calm space. Keep any text short; it is only a guide.

  Redesign the attached PICKER screen as a CHOICE screen for a phone in PORTRAIT (9:19.5), Arabic right-to-left: same background, waves, plain rounded logo area at the top (do not draw a logo) and the same back button. A short title «من سيلعب اليوم؟». Two big rounded cards one above the other, the same size and style as the attached picker cards: card 1 «ولد» with the attached boy happily waving in a soft outdoor scene; card 2 «بنت» with the attached girl happily waving in the same kind of scene. Both cards use the SAME soft colours (no blue-for-boys / pink-for-girls backgrounds). Full screen, no phone status bar."
- ChatGPT prompt 2/2 (paste as is, same chat):
  "Now the same image, identical, without any text, letters or logo area: keep the background, waves, cards and both characters."
- Acceptance: Two cards only, same size as the picker cards; logo place as welcome/picker (D62); neutral card colours.

### AR-020 – Coming-soon scene with an EMPTY sign
- For: BK-101 (English shows the Arabic word «قريباً» today) – follow-up of AR-013 · Status: Closed (2026-12-09, user, interactive answer word for word: "Close AR-020 (Recommended)"). Not delivered; workaround 2026-12-09: the sign was painted out in code (coming_soon_scene_blank.png) and the word is written in Flutter; the flag keeps the Binaa logo. The user decides whether AR-020 is still needed
- Files needed: coming_soon_scene.png (replaces the current file)
- Format: PNG, transparent background, same size as today (1448 × 1062)
- Destination: apps/binaa_app/assets/illustrations/scenes/
- Attach in ChatGPT: apps/binaa_app/assets/illustrations/scenes/coming_soon_scene.png
- ChatGPT prompt 1/1 (paste as is):
  "Same illustration as the attached one, identical in every detail, but the wooden sign is blank (no letters, no text) and the purple flag is plain (no logo). Keep the transparent background."
- Acceptance: Identical scene; empty sign and plain flag; I place «قريبًا / Soon» on the sign in Flutter.

### AR-021 – Today's activities (C03) reference, landscape
- For: after BK-099 – what «ابدأ» opens · Status: Received (2026-12-08) – design/references/C03/
- Files needed: C03_01_today_activities_reference.png (phone 20:9)
- Format: PNG or JPG, landscape
- Destination: design/references/C03/
- Attach in ChatGPT: BK-099_01_child_home_reference.png (from AR-010)
- ChatGPT prompt 1/1 (paste as is):
  "Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs.

  Same family as the attached app screens: light blush-to-lilac background; soft flowing waves in the corners – purple-to-magenta on the top-left and bottom-left, orange on the top-right and bottom-right – that frame the screen and never cover content; white rounded cards with a very soft purple shadow; deep purple #7B0192 pill buttons with white text; dark purple titles. The same cheerful boy as in the attached pictures: about 5 years old, curly brown hair, big brown eyes, rosy cheeks, mustard-yellow hoodie with white drawstrings, blue trousers, purple backpack. Real app proportions: normal readable text, one clearly dominant button about 56 px tall on a phone, touch areas at least 48 px, nothing oversized, lots of calm space. Keep any text short; it is only a guide.

  Design the TODAY'S TRAINING screen that opens after «ابدأ» on the attached home, phone in LANDSCAPE (20:9), Arabic right-to-left, same side menu on the right (home selected). A short title «تدريب اليوم» and THREE big rounded activity cards in one row; each card: one soft 3D glossy picture of the activity (memory cards, odd one out with fruits, sounds with headphones), a two-word name, and a small check mark when done (first card done). The next card to play has a deep purple «العب» pill button. No percentages, no levels, no timers. Full screen, no phone status bar."
- Acceptance: 3 cards, one clear next action, same family.

### AR-022 – Activity details (C04) – redo in the new family
- For: engines phase (BK-032_04 has the rail on the left, level and duration chips, much text) · Status: Requested – not delivered yet (2026-12-08)
- Files needed: C04_01_activity_details_reference.png
- Format: PNG or JPG, landscape 20:9
- Destination: design/references/C04/
- Attach in ChatGPT: BK-099_01_child_home_reference.png (from AR-010); design/references/BK-032/BK-032_04_activity_details_memory_reference.png
- ChatGPT prompt 1/1 (paste as is):
  "Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs.

  Same family as the attached app screens: light blush-to-lilac background; soft flowing waves in the corners – purple-to-magenta on the top-left and bottom-left, orange on the top-right and bottom-right – that frame the screen and never cover content; white rounded cards with a very soft purple shadow; deep purple #7B0192 pill buttons with white text; dark purple titles. The same cheerful boy as in the attached pictures: about 5 years old, curly brown hair, big brown eyes, rosy cheeks, mustard-yellow hoodie with white drawstrings, blue trousers, purple backpack. Real app proportions: normal readable text, one clearly dominant button about 56 px tall on a phone, touch areas at least 48 px, nothing oversized, lots of calm space. Keep any text short; it is only a guide.

  Simplify the attached ACTIVITY DETAILS screen in the family of the attached home, phone in LANDSCAPE (20:9), Arabic right-to-left, side menu on the RIGHT. Only: the activity name at the top; one big preview of the game (8 face-down cards with cute animals, two turned); next to it the boy with a small speech bubble and a round speaker button; ONE big purple pill button «ابدأ». No level, no duration, no goal chips, no steps list. Full screen, no phone status bar."
- Acceptance: One action; speaker button for the voice (D64); same family.

### AR-023 – Activity player (C05) – full screen, with feedback state
- For: engines phase (BK-032_06 shows the rail, level, 4/10 bar and three buttons) · Status: Received (2026-12-08) – design/references/C05/ (player and correct-answer state). Note: the child has eyelashes (a mix of boy and girl); the app keeps the AR-004 boy and AR-018 girl
- Files needed: C05_01_player_reference.png; C05_01b_player_correct_reference.png
- Format: PNG or JPG, landscape 20:9
- Destination: design/references/C05/
- Attach in ChatGPT: BK-099_01_child_home_reference.png (from AR-010); design/references/BK-032/BK-032_06_activity_play_odd_one_out_reference.png
- ChatGPT prompt 1/2 (paste as is):
  "Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs.

  Same family as the attached app screens: light blush-to-lilac background; soft flowing waves in the corners – purple-to-magenta on the top-left and bottom-left, orange on the top-right and bottom-right – that frame the screen and never cover content; white rounded cards with a very soft purple shadow; deep purple #7B0192 pill buttons with white text; dark purple titles. The same cheerful boy as in the attached pictures: about 5 years old, curly brown hair, big brown eyes, rosy cheeks, mustard-yellow hoodie with white drawstrings, blue trousers, purple backpack. Real app proportions: normal readable text, one clearly dominant button about 56 px tall on a phone, touch areas at least 48 px, nothing oversized, lots of calm space. Keep any text short; it is only a guide.

  Redesign the attached ODD ONE OUT game screen in the family of the attached home, phone in LANDSCAPE (20:9), Arabic right-to-left, FULL SCREEN WITHOUT the side menu so the child can focus. Top: a small round pause button in the right corner and a row of 10 small dots for progress (4 filled). Centre: one instruction pill «اختر المختلف» with a round speaker button, under it 4 big rounded white answer cards (3 apples and 1 banana), each at least 120 px. The boy pointing, small, on the left edge. No points, no level, no timer. Full screen, no phone status bar."
- ChatGPT prompt 2/2 (paste as is, same chat):
  "Now the same screen right after the correct answer: the banana card with a soft green border and a small check mark, a calm green pill «أحسنت!» under the cards, two or three small stars around it. Nothing else changes."
- Acceptance: No rail, big answer cards, calm feedback (no punishment), same family.

### AR-024 – Activity completed (C06) – new family (optional)
- For: engines phase (BK-032_07 is close; mainly the rail side and the time card) · Status: Received (2026-12-08) – design/references/C06/. Note: the child has eyelashes (a mix of boy and girl); the app keeps the AR-004 boy and AR-018 girl
- Files needed: C06_01_completed_reference.png
- Format: PNG or JPG, landscape 20:9
- Destination: design/references/C06/
- Attach in ChatGPT: design/references/BK-032/BK-032_07_activity_completed_reference.png; BK-099_01_child_home_reference.png (from AR-010)
- ChatGPT prompt 1/1 (paste as is):
  "Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs.

  Same family as the attached app screens: light blush-to-lilac background; soft flowing waves in the corners – purple-to-magenta on the top-left and bottom-left, orange on the top-right and bottom-right – that frame the screen and never cover content; white rounded cards with a very soft purple shadow; deep purple #7B0192 pill buttons with white text; dark purple titles. The same cheerful boy as in the attached pictures: about 5 years old, curly brown hair, big brown eyes, rosy cheeks, mustard-yellow hoodie with white drawstrings, blue trousers, purple backpack. Real app proportions: normal readable text, one clearly dominant button about 56 px tall on a phone, touch areas at least 48 px, nothing oversized, lots of calm space. Keep any text short; it is only a guide.

  Redesign the attached ACTIVITY COMPLETED screen in the family of the attached home, phone in LANDSCAPE (20:9), Arabic right-to-left, no side menu. A big golden star with a purple ribbon «أحسنت!», under it three big stars earned (3 of 3), the boy cheering on the left, and two pill buttons: «نشاط جديد» (filled purple) and «العودة» (white outlined). No timer, no score table. Full screen, no phone status bar."
- Acceptance: Calm celebration; no time pressure; same family.

### AR-025 – Achievements (C07) – simplified, new family
- For: later (BK-032_08 shows 65 % – D23 – and text inside badges) · Status: Received (2026-12-08) – design/references/C07/. Note: the child has eyelashes (a mix of boy and girl); the app keeps the AR-004 boy and AR-018 girl
- Files needed: C07_01_achievements_reference.png
- Format: PNG or JPG, landscape 20:9
- Destination: design/references/C07/
- Attach in ChatGPT: BK-099_01_child_home_reference.png (from AR-010); design/references/BK-032/BK-032_08_achievements_reference.png
- ChatGPT prompt 1/1 (paste as is):
  "Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs.

  Same family as the attached app screens: light blush-to-lilac background; soft flowing waves in the corners – purple-to-magenta on the top-left and bottom-left, orange on the top-right and bottom-right – that frame the screen and never cover content; white rounded cards with a very soft purple shadow; deep purple #7B0192 pill buttons with white text; dark purple titles. The same cheerful boy as in the attached pictures: about 5 years old, curly brown hair, big brown eyes, rosy cheeks, mustard-yellow hoodie with white drawstrings, blue trousers, purple backpack. Real app proportions: normal readable text, one clearly dominant button about 56 px tall on a phone, touch areas at least 48 px, nothing oversized, lots of calm space. Keep any text short; it is only a guide.

  Simplify the attached ACHIEVEMENTS screen in the family of the attached home, phone in LANDSCAPE (20:9), Arabic right-to-left, side menu on the RIGHT (achievements selected). Title «إنجازاتي», then a calm grid of 8 round soft 3D medals (6 earned in colour, 2 locked in soft grey with a small lock), each with a one-word label UNDER it (not on the medal). No percentages, no progress bars, no tabs. Full screen, no phone status bar."
- Acceptance: No percentage (D23); labels outside the art; same family.

### AR-026 – Rewards (C08) – simplified, new family
- For: later (BK-032_09 shows 65 % and three tabs) · Status: Received (2026-12-08) – design/references/C08/. Note: the child has eyelashes (a mix of boy and girl); the app keeps the AR-004 boy and AR-018 girl
- Files needed: C08_01_rewards_reference.png
- Format: PNG or JPG, landscape 20:9
- Destination: design/references/C08/
- Attach in ChatGPT: BK-099_01_child_home_reference.png (from AR-010); design/references/BK-032/BK-032_09_rewards_reference.png
- ChatGPT prompt 1/1 (paste as is):
  "Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs.

  Same family as the attached app screens: light blush-to-lilac background; soft flowing waves in the corners – purple-to-magenta on the top-left and bottom-left, orange on the top-right and bottom-right – that frame the screen and never cover content; white rounded cards with a very soft purple shadow; deep purple #7B0192 pill buttons with white text; dark purple titles. The same cheerful boy as in the attached pictures: about 5 years old, curly brown hair, big brown eyes, rosy cheeks, mustard-yellow hoodie with white drawstrings, blue trousers, purple backpack. Real app proportions: normal readable text, one clearly dominant button about 56 px tall on a phone, touch areas at least 48 px, nothing oversized, lots of calm space. Keep any text short; it is only a guide.

  Simplify the attached REWARDS screen in the family of the attached home, phone in LANDSCAPE (20:9), Arabic right-to-left, side menu on the RIGHT (rewards selected). Title «مكافآتي», one small pill with a star and «320», then 4 big rounded reward cards in one row (headphones, books, puzzle, trophy as soft 3D glossy objects) each with a small star price. No tabs, no level, no percentage. Full screen, no phone status bar."
- Acceptance: No percentage (D23); one row of rewards; same family.

### AR-027 – My progress (C09) – first reference
- For: later (no reference yet; today shows coming soon) · Status: Received (2026-12-08) – design/references/C09/. Note: the child has eyelashes (a mix of boy and girl); the app keeps the AR-004 boy and AR-018 girl
- Files needed: C09_01_progress_reference.png
- Format: PNG or JPG, landscape 20:9
- Destination: design/references/C09/
- Attach in ChatGPT: BK-099_01_child_home_reference.png (from AR-010)
- ChatGPT prompt 1/1 (paste as is):
  "Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs.

  Same family as the attached app screens: light blush-to-lilac background; soft flowing waves in the corners – purple-to-magenta on the top-left and bottom-left, orange on the top-right and bottom-right – that frame the screen and never cover content; white rounded cards with a very soft purple shadow; deep purple #7B0192 pill buttons with white text; dark purple titles. The same cheerful boy as in the attached pictures: about 5 years old, curly brown hair, big brown eyes, rosy cheeks, mustard-yellow hoodie with white drawstrings, blue trousers, purple backpack. Real app proportions: normal readable text, one clearly dominant button about 56 px tall on a phone, touch areas at least 48 px, nothing oversized, lots of calm space. Keep any text short; it is only a guide.

  Design a child-friendly MY PROGRESS screen in the family of the attached home, phone in LANDSCAPE (20:9), Arabic right-to-left, side menu on the RIGHT (progress selected). Title «تطوري». A gentle winding path across the screen with 9 round stops, one per skill world (same soft 3D icons), the stops already visited in colour with a small star, the next one glowing softly, the rest pale; the boy standing on the current stop. No numbers, no percentages, no charts, no scores. Full screen, no phone status bar."
- Acceptance: No numbers or percentages (D23, no diagnosis); same family.

### AR-028 – Real objects for the first game: fruit and animals (12 icons)
- For: BK-055 (Find the odd one out with real objects, D71 "Both": drawn shapes now, real objects later) · Status: Integrated (2026-12-19, generated by Claude with Codex CLI, D73; files in content/shared/images/fruit/ and animals/, bundled in the app; used by CS-OBJECTS-01 since BK-061, 2026-12-19) · Requested 2026-12-09 – user (2026-12-09): "Sì, le genero (Recommended)"
- Files needed: fruit: apple_red.png, banana.png, orange.png, grapes.png, strawberry.png, pear.png; animals: cat.png, dog.png, fish.png, bird.png, rabbit.png, cow.png
- Format: PNG, transparent background, 1024 × 1024, centred, 10% padding, family B (soft 3D glossy icon)
- Destination: content/shared/images/fruit/ and content/shared/images/animals/ (the content set CS-OBJECTS-01 will use them; until then the cards show the drawn shapes)
- Attach in ChatGPT: apps/binaa_app/assets/illustrations/worlds/ (any two world icons, so the family matches; Codex run used world_learning.png and world_emotions.png)
- ChatGPT prompts (one per file, paste as is; ask for the next one in the same chat so they stay one family):
  1. `apple_red.png` – "Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background. a shiny red apple with one green leaf."
  2. `banana.png` – "Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background. a single ripe yellow banana."
  3. `orange.png` – "Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background. a round orange fruit with a small leaf."
  4. `grapes.png` – "Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background. a small bunch of purple grapes."
  5. `strawberry.png` – "Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background. a red strawberry with green top."
  6. `pear.png` – "Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background. a green pear."
  7. `cat.png` – "Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background. a friendly sitting orange cat."
  8. `dog.png` – "Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background. a friendly sitting brown puppy."
  9. `fish.png` – "Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background. a round blue fish."
  10. `bird.png` – "Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background. a small yellow bird."
  11. `rabbit.png` – "Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background. a white rabbit with long ears."
  12. `cow.png` – "Style: soft 3D glossy icon for an Arabic children's development app. One single rounded object, toy-like clay look with smooth glossy highlights and a soft shadow, saturated but soft colours that harmonise with deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5 plus soft pastels (mint, sky blue, butter yellow, lilac). Three-quarter front view, centred, no outline, no background scene. Child-appropriate, calm, readable at small size. Original design: no known characters, brands or copyrighted designs. No text, no letters, no numbers, no logos, no watermark. Transparent background. a friendly cow with soft spots." – Codex run, second attempt (the first had pink spots and read as a pig): "… a friendly cow with soft spots: a white dairy cow with soft dark grey-black spots, small horns, a pink snout, clearly a cow and not a pig."
- Acceptance: one object per picture, no text; recognisable at 64 px on a phone card; same family as the world icons; a child can tell fruit from animals at a glance (so "find the odd one out" works: 3 fruit + 1 animal).
- Check (Claude, 2026-12-19): all 12 pass tool/assets/check_asset.ps1 (1024 × 1024, transparent, reframed to 10% padding so all have the same visual size); contact sheet on light and dark backgrounds and at 64 px shown to the user; no text; fruit and animals told apart at a glance. Size: about 9.7 MB of PNG in the app [Suggestion: convert to 512 px WebP when CS-OBJECTS-01 is built].

### AR-029 – Animals for the memory game (BK-058): lion, elephant, turtle, butterfly
- For: BK-058 (ENG.MEMORY_CARDS, content set CS-ANIMALS-01, like reference BK-032_04) · Status: Integrated (2026-12-19, generated by Claude with Codex CLI, D73; files in content/shared/images/animals/, used by CS-ANIMALS-01) · User (2026-12-19, interactive answers): "New animals via Codex"; first image (lion) "OK, go ahead (Recommended)"
- Files needed: lion.png, elephant.png, turtle.png, butterfly.png
- Format: PNG, transparent background, 1024 × 1024, centred, reframed to 10% padding (L40), family B (soft 3D glossy icon), same family as AR-028 animals
- Destination: content/shared/images/animals/ (bundled with tool/content/bundle.py)
- References for Codex: content/shared/images/animals/cat.png, content/shared/images/animals/dog.png
- Subjects (style block B from design/asset-style.md is added by tool/assets/codex_generate.ps1):
  1. `lion.png` – "a friendly sitting lion cub with a round fluffy brown mane and a golden face, smiling, clearly a lion."
  2. `elephant.png` – "a friendly baby elephant, soft sky-blue grey with pink inner ears and a curled trunk, clearly an elephant."
  3. `turtle.png` – "a friendly green turtle with a brown patterned shell, smiling, clearly a turtle."
  4. `butterfly.png` – "a friendly butterfly with pink and magenta wings and a yellow body, seen from the front, clearly a butterfly."
- Acceptance: one animal per picture, no text; recognisable at 64 px on a memory card; same family as the AR-028 animals; the four animals told apart at a glance (different colour and shape).
- Check (Claude, 2026-12-19): all 4 pass tool/assets/check_asset.ps1 (1024 × 1024, transparent, reframed to 10% padding); contact sheet on light and dark backgrounds and at 64 px; no text; one family with AR-028. Refs: cat.png and the approved lion.

> Proposed to close (2026-12-08, waiting for the user): AR-012 – Close – Superseded by AR-015 (Superseded by AR-015 (portrait welcome, D53); the welcome is built and BK-108 approved.); AR-007 – Close – Rejected (no longer needed) (Was for the old skills world (BK-034) with a mascot; the new C02 (AR-011) has no mascot. boy_point.png covers C05 if needed.); AR-008 – Close – Rejected (no longer needed) (Was for the old home tile grid; the new C01 has no tiles and the new C02 tiles have no decorations.); AR-009 – Close – Replaced by AR-010 file c (The training card picture will come from AR-010 (no-text image, file c). Re-open only if that picture does not work.)

### AR-030 – Emotion faces for BK-083: six emotions on the boy and on the girl (12 faces)
- For: BK-083 (ENG.EMOTION_FACES, content set CS-EMOTIONS-01) · Status: Integrated (2026-12-19, generated by Claude with Codex CLI, D73; files in content/shared/images/emotions/, used by CS-EMOTIONS-01) · User (2026-12-19, interactive answers): emotions "6 emozioni", sixth "Calmo (Recommended)", faces "Bambino e bambina", girl "Quella già nell'app (Recommended)"; first image (boy, happy) "OK, procedi (Recommended)"
- Files needed: boy_happy.png, boy_sad.png, boy_angry.png, boy_scared.png, boy_surprised.png, boy_calm.png, girl_happy.png, girl_sad.png, girl_angry.png, girl_scared.png, girl_surprised.png, girl_calm.png
- Format: PNG, transparent background, 1024 × 1024, head and shoulders (avatar framing), reframed to 10% padding (L40), family A (2D soft illustration)
- Destination: content/shared/images/emotions/ (bundled with tool/content/bundle.py)
- References for Codex: boy – apps/binaa_app/assets/illustrations/characters/boy_avatar.png, boy_cheer.png; girl – apps/binaa_app/assets/illustrations/characters/girl_avatar.png, boy_avatar.png
- Subject (style block A from design/asset-style.md is added by tool/assets/codex_generate.ps1; <character> = <MASCOT BOY> or <GIRL>, <expression> per emotion below):
  "Head-and-shoulders portrait (avatar framing, like the attached avatar) of <character>. Same character, same face, hair and clothes as the attached picture; only the facial expression changes. Facial expression, clearly readable by a 4-year-old even at 96 px: <expression> Front view, looking at the viewer, one character only, no hands holding objects, no background, no props."
  - happy: "HAPPY: a big open smile showing the top teeth, eyes bright and slightly squeezed by the smile, eyebrows raised and relaxed."
  - sad: "SAD: mouth turned clearly down, inner ends of the eyebrows raised, eyes looking slightly down and a little watery, one small tear on the cheek, head slightly lowered."
  - angry: "ANGRY (child-friendly, not scary): eyebrows pulled down and together into a V, mouth a tight frown, cheeks puffed and a bit redder, arms not visible."
  - scared: "SCARED: eyes wide open with small pupils, eyebrows raised and pulled together, mouth a small open wavy oval, shoulders raised, hands near the chin."
  - surprised: "SURPRISED: eyebrows raised very high, eyes very round and wide, mouth a round open O, no fear."
  - calm: "CALM: a soft closed-mouth gentle smile, eyelids relaxed and half closed, relaxed eyebrows, peaceful and quiet, clearly less excited than happy."
- Acceptance: same boy and same girl as the app avatars; one emotion per picture, no text; the six emotions told apart at a glance at 96 px (especially happy vs calm and scared vs surprised); child-friendly (angry and scared not frightening). Emotion set and style still to be confirmed by the specialists (D6, catalog Q20).
- Check (Claude, 2026-12-19): all 12 pass tool/assets/check_asset.ps1 (1024 × 1024, transparent, reframed to 10% padding); contact sheet on light and dark backgrounds and at 96 px (out/2026-12-19-BK-083/AR-030_contact_sheet.png); no text. boy_surprised and girl_surprised redone once (attempt 1 too mild: small mouth, eyebrows barely raised) with the stronger subject "SURPRISED, strongly and clearly (not mild): eyebrows raised VERY high in two round arches far above the eyes, forehead lifted, eyes wide open and perfectly round with white visible all around the pupils, mouth a LARGE round open O as big as an eye, hands not visible; amazed and curious, not afraid." Codex returned five files at 1254 px despite the prompt (L35): rescaled to 1024 px before the check.

### AR-031 – Clothes for the shared picture bank (BK-061): six icons
- For: BK-061 (picture bank CS-OBJECTS-01, group `clothes`; activities ACT-SORT_CLOTHES_HOME-0001, ACT-ODD_OBJECT-0001, ACT-MATCH_OBJECT-0001) · Status: Integrated (2026-12-19, generated by Claude with Codex CLI, D73; used by CS-OBJECTS-01) · User (2026-12-19, interactive answers): images "Vestiti (Recommended),Oggetti di casa (Recommended),Verdure e cibo,Veicoli"; activities "≥2 per motore, oggetti veri (Recommended)"
- Files needed: tshirt.png, trousers.png, shoes.png, hat.png, socks.png, jacket.png
- Format: PNG, transparent background, 1024 × 1024, centred, reframed to 10% padding (L40), family B (soft 3D glossy icon), same family as AR-028
- Destination: content/shared/images/clothes/ (bundled with tool/content/bundle.py)
- References for Codex: content/shared/images/fruit/apple_red.png, content/shared/images/animals/cat.png
- Subjects (style block B from design/asset-style.md is added by tool/assets/codex_generate.ps1):
  1. `tshirt.png` – "a plain short-sleeved child's t-shirt in soft sky blue, front view, no print, clearly a t-shirt."
  2. `trousers.png` – "a pair of long children's trousers in dark blue denim, front view, clearly trousers."
  3. `shoes.png` – "a pair of children's sneakers in orange with white soles and white laces, side view, clearly shoes."
  4. `hat.png` – "a round sun hat with a wide brim in butter yellow with a magenta ribbon, clearly a hat."
  5. `socks.png` – "a pair of soft mint-green socks with white toes and heels, side by side, clearly socks."
  6. `jacket.png` – "a zipped hooded jacket with long sleeves in soft magenta pink, front view, clearly a jacket."
- Acceptance: one object per picture, no text, no print on the clothes; recognisable at 64 px on a phone card; same family as AR-028; the six told apart at a glance (shape first, colour second, NFR-A11Y-05).

### AR-032 – Home things for the shared picture bank (BK-061): six icons
- For: BK-061 (CS-OBJECTS-01, group `household`; ACT-SORT_CLOTHES_HOME-0001, ACT-ODD_OBJECT-0001, ACT-MATCH_OBJECT-0001) · Status: Integrated (2026-12-19, generated by Claude with Codex CLI, D73; used by CS-OBJECTS-01) · User: as AR-031
- Files needed: cup.png, spoon.png, chair.png, bed.png, lamp.png, toothbrush.png
- Format, destination folder `content/shared/images/household/`, references: as AR-031
- Subjects (style block B added by the script):
  1. `cup.png` – "a rounded drinking mug in soft magenta with a handle on the side, empty, clearly a cup."
  2. `spoon.png` – "a single shiny silver spoon, diagonal, clearly a spoon."
  3. `chair.png` – "a small wooden chair with four legs and a backrest, light wood, three-quarter view, clearly a chair."
  4. `bed.png` – "a small single bed with a lilac blanket and a white pillow, three-quarter view, clearly a bed."
  5. `lamp.png` – "a table lamp with a round butter-yellow lampshade and a mint-green base, clearly a lamp."
  6. `toothbrush.png` – "a single toothbrush with a sky-blue handle and white bristles, diagonal, no toothpaste, clearly a toothbrush."
- Acceptance: as AR-031.

### AR-033 – Vegetables and food for the shared picture bank (BK-061): six icons
- For: BK-061 (CS-OBJECTS-01, group `food`, kind `food` together with the AR-028 fruit; ACT-ODD_OBJECT-0001, ACT-MATCH_OBJECT-0001) · Status: Integrated (2026-12-19, generated by Claude with Codex CLI, D73; used by CS-OBJECTS-01) · User: as AR-031
- Files needed: carrot.png, tomato.png, bread.png, milk.png, egg.png, cheese.png
- Format, destination folder `content/shared/images/food/`, references: as AR-031
- Subjects (style block B added by the script):
  1. `carrot.png` – "a single orange carrot with green leafy top, clearly a carrot."
  2. `tomato.png` – "a single round red tomato with a small green star-shaped stem, clearly a tomato."
  3. `bread.png` – "a small loaf of golden brown bread, clearly bread."
  4. `milk.png` – "a clear drinking glass full of white milk, no carton, no label, clearly a glass of milk."
  5. `egg.png` – "a single whole cream-white chicken egg, standing, clearly an egg."
  6. `cheese.png` – "a wedge of yellow cheese with a few round holes, clearly cheese."
- Acceptance: as AR-031; the tomato is told apart from the AR-028 apple (stem, shape). Fruit and food share the kind `food`, so "odd one out" never asks a child to tell a tomato from fruit.

### AR-034 – Vehicles for the shared picture bank (BK-061): six icons
- For: BK-061 (CS-OBJECTS-01, group `vehicle`; ACT-ODD_OBJECT-0001, ACT-MATCH_OBJECT-0001) · Status: Integrated (2026-12-19, generated by Claude with Codex CLI, D73; used by CS-OBJECTS-01) · User: as AR-031
- Files needed: car.png, bus.png, bicycle.png, train.png, airplane.png, boat.png
- Format, destination folder `content/shared/images/vehicles/`, references: as AR-031
- Subjects (style block B added by the script):
  1. `car.png` – "a small rounded toy-like family car in soft red, side three-quarter view, four wheels, clearly a car, no number plate."
  2. `bus.png` – "a rounded toy-like yellow bus with a row of windows, side view, no text, no numbers, clearly a bus."
  3. `bicycle.png` – "a children's bicycle in mint green with two wheels, side view, clearly a bicycle."
  4. `train.png` – "a small rounded toy-like train engine in sky blue with red wheels and a chimney, side view, clearly a train."
  5. `airplane.png` – "a rounded passenger aeroplane in white and lilac, three-quarter view, no logos, clearly an aeroplane."
  6. `boat.png` – "a small sailing boat with a white sail and an orange hull, side view, clearly a boat."
- Acceptance: as AR-031; no letters, numbers or logos on any vehicle.
- Check (Claude, 2026-12-19, all four requests): 24 files pass tool/assets/check_asset.ps1 (1024 × 1024, transparent, reframed to 10% padding); contact sheets on light and dark backgrounds and at 96 px; no text, letters or logos; one family with AR-028. First images (t-shirt, cup, carrot, car) shown to the user: "Rifai l'auto, poi procedi" – car redone with "a smooth plain roof with NO handle, NO luggage rack and nothing on top, clearly a real car (not a toy with a carry handle)". Bicycle redone once (attempt 1: grey haze behind it, subject touching the edge) with "Only the bicycle and its soft contact shadow: NO grey glow, NO haze, NO light background patch behind it; every pixel around the bicycle fully transparent." Contact sheet of the first images: out/2026-12-19-BK-061/AR-031-034_first_images.png. Size: about 19 MB of PNG for the 24 files (BK-117).

### AR-035 – Effort badges for the child (BK-067, C07): eight icons
- For: BK-067 (C07 badges) · Status: Integrated (2026-12-21, generated by Claude with Codex CLI, D73; work ID AR-B2-BADGES; PR #15) · User: visual approval at the final test
- Files: badge_star, badge_thinking, badge_focus, badge_puzzle, badge_reading, badge_listening, badge_building, badge_challenge (.png) in `apps/binaa_app/assets/illustrations/badges/`
- Style block B; 1 attempt each; all pass tool/assets/check_asset.ps1 with -Reframe 10; resized to 512 px.

### AR-036 – Rewards for the child (BK-067, C08): six icons
- For: BK-067 (C08 rewards, unlocked by star milestones, D24) · Status: Integrated (2026-12-21, generated by Claude with Codex CLI, D73; work ID AR-B2-REWARDS; PR #15) · User: visual approval at the final test
- Files: reward_headphones, reward_books, reward_puzzle, reward_trophy, reward_rocket, reward_kite (.png) in `apps/binaa_app/assets/illustrations/rewards/`
- Style block B; 1 attempt each; all pass check_asset with -Reframe 10; resized to 512 px. Note: in the C08 goldens the pictures look small inside their cards (check at the final test).

### AR-037 – Listening pose of the boy and the girl (BK-121, U04)
- For: BK-121 (character beside the games) · Status: Integrated (2026-12-22, generated by Claude with Codex CLI, D73, D80) · User: visual approval at the final test
- Files: boy_listen.png, girl_listen.png in `apps/binaa_app/assets/illustrations/characters/`
- Style block A; references boy_point and boy_wave (girl_point and girl_wave); 1 attempt each. Subject: exactly the same child as in the references, full body, standing still and facing the viewer; friendly, patient listening pose, gentle closed-mouth smile, both hands on the backpack straps; no pointing, no raised arm, no look to either side, no sparks, no ground shadow.

### AR-038 – Answers of "What do I do?" (BK-122, U08): nine scenes
- For: BK-122 (ACT-SOCIAL_CHOICE-0001) · Status: Integrated (2026-12-22, generated by Claude with Codex CLI, D73, D80) · User: visual approval at the final test
- Files: social_sad_ask, social_sad_laugh, social_sad_leave, social_scared_stay, social_scared_tease, social_scared_dark, social_drawing_nice, social_drawing_ugly, social_drawing_ignore (.webp) in `content/shared/images/social/`; originals (.png) in `design/originals/content-images/social/`
- Style block A, references: the existing emotion pictures; 1 attempt each; background cleaned, reframed to 4% padding. Subject: the same two children in each situation, one child doing what the answer says (comforting, laughing, walking away, staying with the light on, teasing, turning off the light, thumbs up, thumbs down, turning away).
- For the specialist (D6): the nine pictures and the new answer texts are not reviewed yet.

### AR-039 – Animals and birds: 40 pictures (BK-138, BK-139)
- For: BK-138, BK-139 · Status: Integrated 2026-12-23, generated with Codex CLI in the cloud session (user: "أكمل بنفس الشكل")
- Files, subjects and how to replace a drawing: `design/prompts/2026-12-23_topics_pictures.md`
- Format: PNG 1024 × 1024 transparent (original in `design/originals/content-images/`), bundled as WebP 512 px
- Acceptance: same family as the existing animals; the birds and animals of `CS-NATURE_BIRDS-01` are replaced all together, otherwise the look gives the answer away

### AR-040 – Transport, relations and home: 60 pictures (BK-140, BK-141, BK-142)
- For: BK-140, BK-141, BK-142 · Status: Integrated 2026-12-23, generated with Codex CLI in the cloud session (user: "أكمل بنفس الشكل")
- Files and subjects: `design/prompts/2026-12-23_topics_pictures.md`
- Format: as AR-039
- Acceptance: same family as the existing things of the home; the three vehicles to build stay drawings (single parts)

### AR-041 – The girl in today's training card (BK-147)
- For: BK-147 (child home C01) · Status: Requested (the app uses the drawn scene with the girl of AR-018 meanwhile; not a grey placeholder)
- Files needed: child_home_training_girl.jpg, child_home_training_girl_top.png
- Format: as AR-010: 1200 × 417 without text, the child on the LEFT; the top file 380 × 56, transparent, with the hair and sparks above the card
- Destination: `apps/binaa_app/assets/illustrations/scenes/`
- References: child_home_training.jpg, girl_cheer.png, girl_avatar.png
- ChatGPT prompt (paste as is, after style block A of `design/asset-style.md`):
  "The same wide outdoor scene as the reference, with the same colours, light and plants, and the right half empty and calm. Replace the boy with the girl of the reference pictures: the same face, hair, clothes and backpack, cheering with one raised fist. No text, no letters, no logos."
- Acceptance: same family as AR-010 and AR-018; the right half stays free for the title and the button
