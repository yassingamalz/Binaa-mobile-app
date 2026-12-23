# 21 – Screen guidelines (rules for every screen)

Status: v1, 2026-12-06. Source: user instructions of 2026-12-06 (quoted in `docs/project/USER_INPUT.md`), decisions D53–D55, the visual references in `design/references/`, and `docs/10-design-system.md`.
Every screen of the Binaa app follows these rules. A screen that breaks one of them is not `Done`.

## 1. Look: playful and lively, inside the Binaa style

User (verbatim): "Le schermate devono essere playful [...] sono playful e molto vivaci. Giustamente dobbiamo avere lo scheletro del colore proprio di tutto [...] Quindi sì che sono vivaci, ma devono comunque corrispondere allo stile dell'app."

| Rule | What it means in practice | Where it comes from |
|---|---|---|
| G1 Playful and lively | Illustrations, the mascot boy, glossy 3D icons, soft clouds/plants/stars, warm gradients. A screen must never look like a plain form. | User 2026-12-06; references BK-032_01…09, BK-101_01 |
| G2 One colour skeleton for the whole app | Brand colours from the logo (purple, magenta, orange, blush) as the base of every screen; pastels only for content (world tiles, cards). Only design-system tokens, no hex in app code. | `docs/10` §2; CLAUDE.md §10 |
| G3 Recurring frame elements (from the references) | Light blush/lilac gradient background · purple–magenta and orange waves in the corners · white rounded cards with soft shadow · logo visible on entry screens · primary action = purple pill button, secondary = white/outlined pill · page dots on onboarding | Visible in BK-032_01, _02, _03, BK-101_01 |
| G4 Two illustration families only | A = soft 2D characters/scenes, B = soft 3D glossy icons | `design/asset-style.md` §1 |
| G5 Lively but calm for the child | Lively ≠ crowded: one main action per screen, clear grouping. Low-stimulation mode removes decorations and lowers saturation; high-contrast mode stays readable. | NFR, `docs/10` §9; user phone test 2026-12-06 ("tanti contenuti messi insieme") |
| G6 Many games: topics first | A child never searches a long row. A world with more than 12 games shows 2–8 large topic tiles (two pictures of the topic's own games and its name), all visible without scrolling; a tile opens 3–8 games. Cards are built only when they come near the screen. | BK-143, approved by the user |

## 2. Match the reference

User (verbatim, BK-101 review): "devono matchare un attimo quello che avevamo pensato nel riferimento."

- R1 **No screen without a reference.** Before code: a reference image in `design/references/<BK-id>/`. If missing → asset request (ChatGPT prompt) and the screen waits.
- R2 **Match layout, proportions, element order and style** of the reference. Allowed differences only: RTL/LTR mirroring (D46), D23 (no percentages, no time), touch targets, text from ARB, accessibility. Every difference is listed in the report.
- R3 **Compare image** for every screen: reference left, app right (`<BK>_<screen>_compare.png`).
- R4 Text inside generated images is not used in the UI (CLAUDE.md §7).
- R5 **Same sizes as the reference** (user 2026-12-07: "Ma perché le dimensioni sono sempre diverse? Perché non segui il reference come ti mandato?"). Every element is measured on the reference and scaled with ONE factor: screen width / reference width (phones in portrait; tablets: the smaller of width and height factors, centred). Font sizes, logo, cards, buttons, radii and gaps follow the reference, not the generic type scale. A phone taller than the reference gets the extra height only at the top and bottom, never between content groups. Exceptions: touch targets ≥ 48 dp and user text scaling. Check: for logo, titles, cards and buttons the size ratio app/reference must be within ±5 %, written in the report.
- R6 **No large empty spaces; the screen is filled** (user 2026-12-07, BK-103 review: "le nostre schermate sembrano che hanno tanta negative spaces. Il dimensionamento deve allargare un attimo le nostre cose"). R5 gives the order and proportions; then the content is enlarged to use the whole screen height (logo high, bigger logo and titles, main picture and buttons lower and bigger). Empty bands larger than ~6 % of the screen height between groups are a defect.
- R7 **Buttons and small controls follow the app's own components**, not the drawing in the reference (user 2026-12-07: "dobbiamo avere pulsanti che vanno con il resto dell'app, non proprio del riferimento"). Same button component, height, font and centring on every screen; labels exactly centred.

## 3. Orientation and entry flow (D53, replaces D8 for phones)

User (verbatim): "Il fatto che quando si iniziano i giochi si passa subito allo schermata orizzontale, secondo me è sbagliato. Il verticale deve entrare, start now, come abbiamo fatto, e lì ci sono le diverse schermate. [...] Lì si inizia solo a ruotare la schermata."

| Part | Phone | Tablet |
|---|---|---|
| Splash, welcome, sign in, profile/area picker (A01–A05), settings (A06), parent area (P01–P05), specialist switcher (S01) | **Portrait** | Free |
| Skill Building module (child, C01–C09 and C-COMING) | **Landscape** – rotation starts only when entering the module | Landscape |

Entry flow: A01 Splash → A02 Welcome ("ابدأ الآن") → A04 picker in portrait with the tiles **«تنمية المهارات / Skill Building»** (child games module, D9) and **«ولي الأمر / Parent»** (D54) → only on «تنمية المهارات» the app rotates to landscape.

## 4. Approach per screen (D55)

User (verbatim): "Dipende dalla screen che facciamo e la logica." For each screen we decide at the start whether to redo only the graphics (keep routes, tokens, l10n, tests) or also the screen structure. The choice is written in the screen's backlog item.

## 5. Process for every screen

1. Reference ready (R1) and listed in `docs/22-screen-inventory.md`.
2. Approach chosen (D55) and backlog item written.
3. Build with tokens, ARB texts, RTL/LTR, 5 devices, 3 modes.
4. Checks: analyze, tests, layout checks (no overlaps, no cuts, 48 dp, text scale 1.5).
5. Screenshots + compare image → user approves the visual UI.
6. APK → user tests on the phone → final approval (rule of 2026-12-06).
7. Package: only the files of the change, parts ≤ 30 MB (rule of 2026-12-06).

## 6. Always valid (from earlier decisions)

Arabic default RTL, full mirroring (D46) · western digits (D43) · no percentages, time or streaks for the child (D23) · no leaderboards, ads or punishment · adult gate on every exit from child mode (D11) · child mode full screen without system bars (BK-098) · touch targets ≥ 48 dp, [Suggestion] ≥ 64 dp for game elements.

## Arabic wording (BK-125, from the UI/UX review of 2026-12-22)

| Where | Language | Source |
| --- | --- | --- |
| Everything written on a screen: buttons, titles, game instructions, questions, answers, stories, dashboard | Simple Modern Standard Arabic | D64 |
| Everything spoken by the app | Egyptian Arabic; it does not have to repeat the written sentence word for word | D18, D49 |
| Advice for parents (`parent-guidance/`, `offscreen-tasks/` and the page that opens them) | Plain Egyptian Arabic | docs/02 |
| The center's slogan «احنا بنبني مع بعض» | As the center writes it | docs/00 |

Rules for written texts:
- One word for one action: المس (touch), اختر (choose), ابحث (find), انظر (look), اسمع (listen), رتّب (put in order), صنّف (sort). Never دوس, اضغط or انقر for a child.
- Hamza and tanwin are written: أزرق, أخضر, أكبر, قريبًا, معًا.
- The child is addressed as a boy or a girl (`boy` / `girl`, `gender`); a friend in a question matches the child in the picture.
- An Arabic editor reads all texts before release.
