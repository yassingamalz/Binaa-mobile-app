# Asset requests

Images and references the user provides. ChatGPT prompts start with the style block from `design/asset-style.md` (created in Batch 04).

### AR-001 – Logo vector file
- For: BK-019 (design system) · Status: Requested – still missing; current file `assets/brand/logo.jpg` is a JPG with a black background (cause of "Logo su riquadro nero"). Provisional `apps/benaa_app/assets/brand/logo_transparent.png` derived from it on 2026-12-06 (D36)
- Files needed: original Benaa logo as SVG or AI (or PDF/EPS)
- Format: vector; if possible also the official colour codes
- Destination: assets/brand/
- ChatGPT prompt: not applicable – original file from Benaa Center, not to be generated.
- Acceptance: confirms or corrects the estimated hex values (#8E24AA, #6A1B9A, #E91E8C, #F7941D, #FBE3DE)

### AR-002 – Home screen reference (ChatGPT)
- For: BK-032 (home redesign) · Status: Received (2026-12-06, 9 images in design/references/BK-032/)
- Files needed: one or more images of the Benaa home screen, Arabic version first; ideally phone landscape and tablet landscape (D8: Skill Building in landscape)
- Format: PNG or JPG, any size
- Destination: design/references/BK-032/
- ChatGPT prompt (paste as is; style guide `design/asset-style.md` does not exist yet, so the style is written out):
  "Design a mobile app home screen for 'Benaa' (بناء), an Arabic-first app of a center for children with developmental, learning and communication difficulties. Arabic right-to-left layout, tablet landscape. Colours from the logo: deep purple #8E24AA, magenta #E91E8C, orange #F7941D, soft blush #FBE3DE background, white cards. Calm, premium, friendly and child-oriented but professional; soft colours, minimal distractions, large touch targets, rounded shapes, original flat 2D illustration style. Show: the Benaa logo area, a greeting, one large main card for the module 'تنمية المهارات' (Skill Building) and a small language switch. No real photos, no known characters or brands."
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

> AR-010 – AR-012 (BK-099): screen references, not app assets. Paste the prompt as is (style block A is already included). Text in the images is only a guide: all UI text comes from ARB files. Ask ChatGPT for **landscape, 20:9 (phone)**; if possible a second image in **4:3 (tablet)**.

### AR-010 – Child home reference, simplified
- For: BK-099 · Status: Requested (2026-12-06)
- Files needed: BK-099_01_child_home_reference.png (phone landscape), optional BK-099_01_child_home_tablet_reference.png
- Format: PNG or JPG, any size
- Destination: design/references/BK-099/
- ChatGPT prompt (paste as is):
  "Style: soft, friendly 2D digital illustration for an Arabic children's development app. Rounded shapes, gentle gradients and soft shading, warm and calm, premium but child-friendly. Palette based on deep purple #7B0192, magenta #FA17A2, orange #FA9507 and blush #FCD6D5, with soft complementary pastels (mint, sky blue, butter yellow, lilac). Child characters have large expressive eyes, rosy cheeks and are about 3 heads tall. Clean, uncluttered composition, child-appropriate, suitable for a low-stimulation mode. Original design: no known characters, brands or copyrighted designs.
  Design the HOME screen of a children's app, phone in LANDSCAPE (20:9), Arabic right-to-left layout. VERY SIMPLE, lots of empty space, maximum 4 elements on screen:
  1) a narrow vertical menu on the RIGHT edge with 6 simple round icons (home selected, games, progress, trophy, gift, settings), small labels;
  2) top: a short greeting with a small round avatar of a cheerful boy about 5 years old with curly brown hair, big brown eyes and rosy cheeks, wearing a mustard-yellow hoodie, blue trousers and a purple backpack;
  3) center: ONE big card 'today's training' with the same boy cheering and ONE very large rounded purple 'start' button with a play icon — this is the main action;
  4) a small discreet row with only two counters: stars and medals, western digits.
  No grid of categories, no progress bars, no percentages, no extra text, no busy decorations, calm pale background. Full screen, no phone status bar."
- Acceptance: max 4 content groups; main action clearly dominant; RTL; matches asset-style.md

### AR-011 – Skills world reference, simplified
- For: BK-099 · Status: Requested (2026-12-06)
- Files needed: BK-099_02_skills_world_reference.png (phone landscape), optional tablet version
- Format: PNG or JPG, any size
- Destination: design/references/BK-099/
- ChatGPT prompt (paste as is):
  "<same Style paragraph as AR-010>
  Design the SKILLS WORLD screen of the same children's app, phone in LANDSCAPE (20:9), Arabic right-to-left layout, same narrow vertical menu on the RIGHT edge (games icon selected). A short title at the top and a calm grid of 9 large rounded tiles, each tile one soft pastel colour with ONE simple soft 3D glossy icon and a short label: thinking (brain), focus (target), shapes and colours, sounds (headphones), speech (speech bubbles), movement (blocks), feelings (faces), learning (book), independence (toothbrush and towel). Generous spacing between tiles, no mascot, no decorations, no progress bars, no percentages. Full screen, no phone status bar."
- Acceptance: tiles large and evenly spaced; little decoration; RTL; matches asset-style.md

### AR-012 – Welcome reference, simplified
- For: BK-099 · Status: Superseded by AR-015 (portrait welcome, D53)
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
  Design the SPLASH screen of the same children's app 'Benaa', phone in PORTRAIT (9:19.5). Lively and playful but in the app style: light blush-to-lilac gradient background, soft purple–magenta and orange waves in the corners, a large plain rounded area in the centre for the logo (do not draw a logo, leave it empty), a few soft clouds, stars and plants around, the cheerful boy (curly brown hair, mustard-yellow hoodie, blue trousers, purple backpack) jumping happily near the bottom, a small soft loading indicator. No text, no letters. Full screen, no phone status bar."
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
