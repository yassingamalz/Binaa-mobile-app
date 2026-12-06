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

