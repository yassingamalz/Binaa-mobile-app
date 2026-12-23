# Changelog

## BK-150: specialist and dashboard (2026-12-23)
- Group F of the independent critique, the last one. The library of the test data offers all 117 games of the child app, not 5; it is written from `content/` by `tool/bundle_content.py`.
- Specialist home and children's cards: short dates with the time below, no cut text at 1280 × 800 and on a landscape tablet.
- App sign-in: Enter goes to the next field and sends the form. The first sign-in of a specialist says at once to choose a code (new server function `has_staff_pin`, migration `20261223180000_staff_pin_exists.sql`).
- Dashboard page without a fixed direction: the regions of a screen reader lie on their buttons.
- Not verified: publishing on a real server (D7), a real screen reader (final test).

## BK-149: readable on a small phone (2026-12-23)
- Group E of the independent critique. Story: large words, pages and answers use the whole height. "What is missing", matching, counting, hidden things, maze: larger pictures. The pieces of a picture fill their cards.
- The names of the baskets are inside the cards. Each feelings game has its own card picture; the two memory games have different names.
- Lists of cards fade where more follows; the garden button has air around it.
- Decisions D85 (limit of the enlarged text on child screens kept) and D86 (boy or girl kept only on the phone).
- Not verified: a real phone (final test).

## BK-148: gestures, help and visible answers (2026-12-23)
- Group D of the independent critique. Maze: dragging and tapping both work. Missing part, sequence, what is missing: the right piece moves into its place.
- Every help step shows more than the one before, checked for every game of the child app; in the story the help no longer jumps over the pages.
- Colouring: a full picture that differs shows calmly which part to look at again. Spot the difference: two differences no longer look like one moved thing.
- "Follow the line" and the maze follow the finger exactly (before, the point was slightly ahead of it).
- Not verified: a real phone with a finger (final test).

## BK-147: what the parent chooses reaches the child (2026-12-23)
- Group C of the independent critique: "play now" opens that game for that child; the calm, contrast and sound settings of a fictional child now apply to its games too.
- A girl sees the girl and «أهلًا يا بطلة» on the home. "Boy or girl?" is asked once per child; the parent can change it in the child's settings. The parent pages show the girl or the boy.
- The 37 ideas and 9 guides for parents are in simple Standard Arabic (D84).
- New: decision D86 (open), asset request AR-041.
- Not verified: real accounts (D7), a real phone; the Arabic texts wait for the specialist (D6).

## BK-146: right answers and clear questions (2026-12-23)
- Group B of the independent critique: in Arabic the sentence may start with the verb; soap and the bathtub no longer answer the same question; the odd-food game uses only fruit, bread, cheese and egg; the cat left "tame or predator".
- Washing hands starts with wetting them (new drawing); rinsing shows the foam running off.
- 23 sorting, matching and odd-one-out rules are said by the game itself, on the screen and in 46 new recordings (Arabic and English). The bubbles ask a colour with a patch of paint.
- Titles: "What do we use in the bathroom?", "Tame or predator?" and two others say the same in both languages.
- Engine params `localeOrders` (sentence builder) and `notTogether` (object functions).
- Not verified: no person has heard the new clips; Arabic wording and word orders wait for the specialist (D6).

## BK-145: the start of a game (2026-12-23)
- Group A of the independent critique (`docs/24-critica-indipendente.md`): the first voice of a game opened from the daily session is heard; the question is repeated after a pause; "watch and repeat" waits for the voice; a locked phone or another app pauses the game.
- C66 checked in the browser, old and new version: silent 4 times out of 4 before, heard 4 out of 4 now.
- Backlog BK-146 – BK-150 for the other groups; decisions D66 (completed), D84, D85 (open).
- Not verified: a real phone.

## AR-039, AR-040: 99 pictures for the new games (2026-12-23)
- Animals, birds, food, places, body parts, vehicles, home, relations and rooms: pictures of the app's family replace the vector drawings in seven content sets. Things with a standard shape look like the real ones (user).
- The games that build or colour a body or a vehicle keep their drawings (single parts).
- `tool/assets/codex_generate.sh`: Codex CLI on Linux, so the pictures no longer need the user's PC.
- The sweeping question says "بننضّف الأرض بإيه؟", as the user chose.
- Not verified: pictures seen on a real device; review by a specialist (D6).

## BK-134: the missing voices (2026-12-23)
- 122 clips generated and checked by transcription: the instructions and words of the newer games, the third English "well done", one Arabic instruction again, and the story.
- The story "The picnic" is read page by page; the speaker button repeats the page on the screen. It is offered again.
- The five games that waited for their words are offered to a child playing alone. The content validator has no warnings left.
- Not verified: no person has heard the clips yet. They are drafts (D18).

## BK-143: topics in large worlds (2026-12-23)
- A world with more than 12 games opens on picture tiles of its topics, then the games of one topic. Thinking has 8 topics, Shapes and colours 4; smaller worlds and a specialist's plan are unchanged.
- "Next game" stays inside the topic first. The topic is a new optional field `topic` in the activity content.
- Not verified: opening time on a real cheap phone.

## BK-144: administrators answer families (2026-12-23)
- D83: an administrator of the center writes in the conversation of any family. Opening it still needs a purpose and is recorded; the family sees "Administration of the center".
- A family without an assigned specialist can now write. Administrators see how many families wait for an answer.
- New migration `20261223110000_admin_answers_families.sql`; 1056 database checks pass.
- Not verified: a real Supabase project (D7).

## BK-138 – BK-142: animals, birds, transport, relations, home (2026-12-23)
- 38 new activities on existing engines (all drafts, D6): food, homes and body parts of animals and birds; parts of vehicles and where they move; where things come from and things used together; names, functions and rooms of the things of the home; electrical or not.
- 33 play now for a child alone; 5 appear when their words are recorded (BK-134).
- Vector drawings stand in for 100 pictures (AR-039, AR-040; list in `design/prompts/2026-12-23_topics_pictures.md`).
- A test checks that only one card can be the right answer in the matching questions.
- The daily session is tested over one whole round instead of 60 days, whatever the size of a world.
- Open: large worlds need topics (BK-143).

## BK-030, BK-124, BK-125, BK-129 – BK-133, BK-135, BK-136: the open points of the critique (2026-12-22, same branch and PR)
- Three new kinds of game: pop the bubbles, colouring, build in steps. 30 new activities; every world has at least five. Own card pictures for path games.
- Without a specialist's plan the next game follows the last results on the device (thresholds **[Assumption – pending D6]**); the child sees no level.
- Five soft game sounds, a character that greets and cheers, a garden for the stickers.
- Communication module (D81): announcements, messages, appointments, documents and forms in the app (P06) and the dashboard (W12), with access rules in the database.
- Parents: 37 ideas without a screen, ready answers after an activity (D82), page P08 "What each game is for", optional reminder on the device.
- Dashboard: names instead of codes, guided activity builder, plain texts.
- Android asks for two more permissions, only for the reminder: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`. `compileSdk` 37. The release check allows exactly these.
- New packages: `flutter_local_notifications`, `timezone`; `url_launcher` also in the app.
- Everything clinical is a draft (D6). Open: D83, BK-137.
- Not verified: real devices, iOS build, file upload on a real server, recordings of the ten new instructions (BK-134).

## BK-126, BK-127, BK-128: voices, continuous play, parents, critique (2026-12-22, branch claude/dreamy-gates-0a2dxy)
- Voices: eight Arabic clips also said the instruction for the voice model. Seven generated again, one cut. A test compares the length of each clip with its text. The next question waits for the end of the sentence. More sentences for "well done" and "try again".
- Games: 49 in the list instead of 15 (48 playable): 19 already built but not offered, 15 new variants. All nine worlds have games. All are drafts (D6). `STORY` waits for its recorded pages.
- Daily session for a child without a plan: five games of five worlds, other games each day **[Assumption – pending D6]**. One tap to the next game. The end screen shows the session and the way to the next sticker. Larger game boards.
- Parents: what is open today, days and worlds of the week, idea of the day, page P07 "Ideas to play together", eight past weeks.
- `docs/23-critica-app.md`: critique with 12 fixed and 23 open findings, backlog BK-129 – BK-136, and a prompt for ChatGPT. ChatGPT has not reviewed the app yet: it is not reachable from the cloud session.
- One content test had a mocked limit of 100 kB; the shorter clips are below it, so the mock is now 50 kB. The real budget (D79) is unchanged.
- Not verified: listening by a person, sound and touch on a real device.

## BK-119: picture words and the listening game (2026-12-22, PR from binaa/bk-119-picture-words)
- Two activities of "Match sounds with pictures" (draft): `ACT-SOUND_WORD-0001`, `0002`. The world "Speech" now has games for a child playing alone.
- New content set `CS-WORDS-01`: 36 words with draft voices (D18) in Egyptian Arabic and English, and the spoken instruction.
- Not verified: listening by a person, sound on a device.

## BK-119: draft voices of the questions and instructions (2026-12-22, PR from binaa/bk-119-voices)
- 158 clips (text-to-speech, D18): Egyptian Arabic and English, checked by transcription.
- The feelings world is back for a child playing alone, in both languages.
- 29 activities have a spoken instruction (new version, still draft).
- Two voice models of the same family, because of a daily limit; which clip comes from which is in `report.json`.
- Not verified: listening by a person (except 5 samples and two doubtful clips), sound on a device.

## BK-125: one Arabic wording in the app and the games (2026-12-22, PR from binaa/ux-arabic)
- Everything written on a screen is simple Modern Standard Arabic (D64): 21 games, their questions and answers, and the child, game and parent pages. One word per action ("المس" for touch), hamza and tanwin corrected. Rule in `docs/21-screen-guidelines.md`.
- Voices stay Egyptian Arabic (D18, D49); advice for parents stays plain Egyptian.
- Changed activities and content sets have a new version number; they stay draft.
- Voice script for the cloud session (BK-119): 158 clips with exact texts and steps in `design/explorations/2026-12-22_question_voices/`.
- Open: the dashboard texts (with BK-124) and the reading by an Arabic editor.

## BK-121: child area after the UI/UX review (2026-12-22, PR from binaa/ux-child)
- Every question that depends on a word names its own recording; it plays after the sentence and again with the speaker button. "Find this colour" also shows a colour patch.
- While such a recording is missing, the activity is not offered to a child playing alone; it stays available in center sessions, where an adult reads the word. Today this hides the feelings games: only the worlds "Thinking" and "Shapes and colours" have games for a child alone. Recorded words bring the games back without a code change (BK-119).
- The character listens during a question and cheers after a right answer; it no longer points at the cards (AR-037). No character beside picture searches, so the scene gets the full width.
- Leaving a game goes straight back to the child's own page, without the adult check; both pause choices have a picture. Answers so far are kept and the activity is recorded as not completed. The adult check stays on the way out of the child area (FR-CM-09 updated).
- Calm mode has a plain background without waves on all child screens, and on welcome, picker, choice and rotate.
- Skills world: worlds with games first and large, the others in a small row "We play here later".
- Rewards in two rows of large tiles with a filling bar; "My progress" with large coloured pictures.
- Not verified: a real device, sound on a device.

## BK-123: adult pages of the app after the UI/UX review (2026-12-22, PR from binaa/ux-adult)
- Sign-out: the main button sends the waiting results and signs out only when all arrived; "sign out and delete N results" is set apart.
- Consent: short points instead of one paragraph. Builds for real families refuse consent while the legal text is a draft. When the text is signed off, `consentSummaryVersion` and the consent texts change together (D7).
- Adult pages follow the phone's text size up to 200% (D58, D80); 19 pages and dialogs tested at 200% on 360 x 800 in both languages.
- Parent home: news on top, "Start playing" and the whole menu on the first screen; "results saved" is one line unless something waits.
- One style for adult pages: top wave, app back button, small logo, one existing picture; two columns on wide tablets.
- Picker: all choices on one page, "I work at the center" on the specialist card. The seven days share one line.
- Deleted: the four `BK-103_picker_page2_*` reference pictures (the page no longer exists).
- Not verified: real devices, screen readers.

## BK-122: draft games fixed after the UI/UX review (2026-12-22, PR from binaa/ux-games)
- Trace and maze: the board was empty in the real app too, because a paused game never drew its first frame. It is drawn at once; tests fail on an empty board.
- Puzzle and missing part: every piece shows its own part. Wrong parts come first from the same category.
- Picture search, listen and touch, spot the difference: the scene fills the space it gets, touch areas are at least 64 dp and never overlap. Phones show fewer objects than tablets, so their results are not directly comparable.
- Spot the difference: touches count in both pictures, three circles fill up, new sentence.
- What do I do?: a picture for each answer (AR-038), short standard Arabic texts, the friend as the largest picture. One Arabic question now matches the girl in its picture.
- Repeat the order and what is missing fit without scrolling. Story progress is shown as dots.
- All of these activities stay draft (D6). Not verified: a real device.
- D80 recorded; BK-121 to BK-125 added.

## BK-081, BK-037: release builds prepared (2026-12-22, PR from binaa/bk-081-release)
- Native flavors dev / staging / prod on Android and iOS with their own ID and name; they install side by side. A build whose flavor and configuration differ stops. Plain `flutter run` stays dev.
- Android signing from outside the repository; a store build without the key fails. Local data is kept out of cloud backups and phone transfers. iOS privacy manifest. Minimum Android 7.0 and iOS 15.
- Manual workflow "Release build" (files only, nothing is published), smoke test for a device, `docs/release.md` with what only the owner can do.
- Parent area, specialist tools and settings are on in every flavor.
- Checked on the built prod APK: `com.binaacenter.mobile`, only internet and network-state permissions, about 99 MB for all processors. Not verified: iOS (never compiled), the new workflow, signing with a real key.

## BK-040, BK-044, BK-050: admin card, "Send now" at sign-out, complete purge (2026-12-22, PR from binaa/bk-040-044-050-account)
- BK-040: people with several roles including admin see an "Admin" card in the picker. It explains that administration is done in the web dashboard and gives no further access. Specialist + admin accounts now start at the picker (FR-ID-04).
- BK-044: the sign-out dialog has "Send now" for unsent results, with progress and a clear outcome (all sent, N still waiting, refused, not possible). The warning stays until everything is sent; signing out stays possible.
- BK-050: sign-out also clears the saved parent overviews and the child data held in memory; server answers that arrive after sign-out are no longer stored.
- Known limits: the warning counts results only, not comfort or avatar edits made offline; with an expired session "Send now" cannot send; the Admin card has an icon, no illustration.

## Specialist review list, ready for D6 (2026-12-22, PR from binaa/d6-review-list)
- `docs/review/specialist-review-list.md`, generated from `content/` by `tool/content/review_list.py`: 36 activities, 8 off-screen tasks and 9 parent guidance pages with empty decision fields.
- `docs/review/README.md`: review steps, the open clinical questions with today's placeholders, and 10 mismatches found (for example a girl's picture with a question about a male friend in ACT-SOCIAL_CHOICE-0001). Nothing was corrected and no approval status changed.
- A test fails when the list is out of date: run the script after any change in `content/`, docs/03 skill names or docs/04 engine names.

## BK-097: design tokens of the child screens (2026-12-22, PR from binaa/bk-097-tokens)
- Light brand tints, wave and painted-sky gradients are mode tokens (standard, low-stimulation, high-contrast). The D61 scale, a child type scale and child layout metrics moved into the design system; the main child screens use them.
- The colour audit has no exceptions left. No visible change: 478 goldens identical before and after.
- Still local: sizes in `lib/src/features/child` and `lib/src/play`, and the screens fitted to their reference pictures. Several decoration widgets have no users since BK-099 (kept, not deleted).

## BK-120: taxonomy and engines in the database, content upload (2026-12-22, PR from binaa/bk-120-taxonomy-upload)
- The database gets all 9 domains, 64 skills and 28 engines with their eligible skills from a generated migration (`tool/content/taxonomy_sync.py`); tests keep it in step with docs/03 and the validator. The three gap engines stay `planned` until D6.
- `import_content_bundle` refuses a primary skill that the engine does not accept.
- `tool/content/upload.py` and the manual workflow "Content upload" send bundle files to `content-media` and import them. Tested against a fake server only; no Supabase project yet.

## BK-112: code names and application ID are now «binaa» (2026-12-22, PR from binaa/bk-112-rename-binaa)
- `apps/benaa_app` → `apps/binaa_app`; packages, libraries, classes, build defines and storage keys `benaa` / `Benaa` / `BENAA` → `binaa` / `Binaa` / `BINAA`. Android applicationId, namespace and iOS bundle ID: `com.binaacenter.mobile` (D21).
- English texts that still said "Benaa" (sign-in, settings, parent area, dashboard) now say "Binaa" (D60).
- The renamed app installs as a **new app**: remove the old one from the test phones; results kept only on the device do not move over.
- The demo password is now `binaa-demo`. Build defines are `BINAA_FLAVOR`, `BINAA_BACKEND_URL`, `BINAA_BACKEND_ANON_KEY`.
- Old spelling kept on purpose in the records: brief, source documents, decisions, user input, lessons, older changelog entries, design explorations. The database setting `benaa.maintenance` was renamed inside the migrations, because no database is deployed yet.

## Connections: internet permission, invitation links, sync status, "Soon" tile (2026-12-22, PR from binaa/connections-soon-entry)
- Android release builds had no `INTERNET` permission (only the debug and profile manifests of the template): sign-in and sync could not work in a release APK. Added to the main manifest.
- BK-040 / BK-046: `binaa://invite?token=…` opens the invitation form (Android intent filter, iOS URL scheme); never out of child mode, never over a signed-in session. "Open the invitation in the Binaa app" on the dashboard's invitation page (`url_launcher`).
- Bug found: the app accepted only invitations with a Supabase `token_hash`, which the dashboard link does not have, so every invitation would have been refused on a real backend. The app now accepts the center's token like the dashboard page; tested against a local fake server, not yet against a real project (D7).
- Bug found by those tests: the Supabase client used the default PKCE flow without a storage, so sign-up and "forgot password" threw an error in the app. It now uses the implicit flow (e-mail and password only, no OAuth). The page behind the recovery e-mail is still to be checked on a real project.
- BK-051: sync status card in S01 (with refused results) and A06.
- BK-030: "Contact with the center – Soon" tile in the parent home and page P06.
- Decisions of the user recorded: D7 (in part), D21, D30; answer on D6; scope of BK-030; BK-093 out of scope.

## D79 decided (2026-12-22)
- Budget per activity 2 MiB, user answer "2 MB (Recommended)"; the assumption markers in the validator, its README and BK-115 removed.

## Gate G3: publish pipeline, validator checks, engine contract suite (2026-12-21, PR #20 from binaa/bk-060-115-052-g3)
- Block chosen by the user (interactive question, D65): "Chiudere G3 (Recommended)". Built on wave C3 (PR #19).
- BK-060: bundle format `tool/content/BUNDLE_FORMAT.md`; `tool/content/publish.py` (validator first; refuses non-approved and TTS); migration `20261222100001_publish_bundle.sql` – activity IDs of the repository accepted, `import_content_bundle` (inserts `in_review`, immutable versions), `review_content_set`, approved content set versions frozen; SQL test 96. G3: the fictional ACT-ODD_OBJECT-0901 for ENG.ODD_ONE_OUT is validated, published, imported, approved, published and played from its bundle with no `.dart` change. Storage upload and the taxonomy in the database: new BK-120 (D7).
- BK-115: `content/manifest.json` and `tool/content/manifest.py`; validator checks for the manifest, TTS only in draft, budget per activity (2 MiB, D79 open), version bump against `main` in the CI content job.
- BK-052: shared engine contract suite over every activity in `content/` (75 tests); `ActivityBundle` reader in `packages/game_engine`, also used for the app loader's text merge.
- Checks on Windows: flutter analyze --fatal-infos clean (app, game_engine), dart format clean, game_engine 45 tests, contract and G3 tests 77, validator 161 tests, content 0 errors. SQL test 96 runs only on CI (no PostgreSQL on the PC).
- New: D79 (budget), BK-120.

## Remaining engines and motor access (2026-12-21, PR #19 from binaa/wave-c3-engines, Wave C track C3)
- PR opened by the orchestrator after the user's answer (interactive question, D65): "Aprila tu".
- BK-084: Choice presets (missing part, compare, social choice, object function, colours and shapes, counting), Pairing match related, Slots presets (sequence complete, drag puzzle, routine order, sentence builder).
- BK-085: Recall (repeat sequence, what is missing), Scene (hidden objects, audio instructions, spot the difference), Story, Path on Flame (trace and maze, paused game loop) (D3).
- BK-086: gap engine drafts (tap only, cause and effect, rule switch) [pending D6].
- BK-094: switch step button and arrow pad, whole-hand taps.
- Draft demo activities [pending D6]; validator rules per family (113 validator tests); en ARB values fixed.
- Checks on Windows: flutter analyze --fatal-infos clean (app, engines, game_engine), content validator 0 errors; goldens on Linux CI.

## Specialist tools (2026-12-21, PR #17 from binaa/wave-c2-specialist-tools, Wave C track C2)
- BK-089: rule-based difficulty suggestions in W07 for assignments in the new W06 mode "recommend" (evidence and thresholds shown, not an assessment, "Apply" opens W06 prefilled; thresholds [pending D6]); AI support interface, off by default, de-identified input [pending D7].
- BK-090: 8 off-screen tasks and 9 parent guides under `content/` (Egyptian Arabic with Codex CLI, draft), schemas and validator rules; W04 "Add off-screen task"; P02 "How to help at home".
- BK-092: activity builder `/content/builder` from W10 (engine templates, picture banks, check with the app loader, live preview, draft, send to review); migration `20261221900001` (`builder_save_draft`, `builder_submit_for_review`, author cannot approve own activity), SQL test 90.
- Tests: dashboard 118 tests, validator 61, parent P02; goldens on Linux; CI green.

## Sound–picture engine, odd one out with real kinds, smaller pictures (2026-12-21, PR from binaa/bk-056-116-117-sound-odd-webp)
- Block chosen by the user with interactive questions (D65): "BK-056 + BK-116 + BK-117 (Recommended)", "Parola parlata (Recommended)", "WebP 512 px (Recommended)", "Esistente + 1 nuova (Recommended)". PR #12 merged into main first (CHANGELOG conflict solved keeping both parts).
- BK-056: `ENG.SOUND_PICTURE` (spoken word) on the Choice family; per-locale item `audio`, `promptAudio` hook, `VoicePrompts.playAssets`; «listen» button, muted speaker plus the word when the sound is off. In the validator's `ENGINES`. No bundled activity until the voices exist (BK-119, a later chat); words and instruction in Egyptian Arabic written with Codex CLI.
- BK-116: `ENG.ODD_ONE_OUT` `members: "distinct"`; ACT-ODD_OBJECT-0001 (version 2) and new ACT-ODD_OBJECT-0002.
- BK-117: content pictures as 512 px WebP (45 MB → 1.7 MB per copy); originals in `design/originals/content-images/`.
- Tests: non-golden tests of the touched packages, the app and the dashboard on Windows; content validator 0 errors, 60 validator tests; goldens changed by the pictures, the new demo activity and BK-056 regenerated on Linux CI.

## Reports, retention and parent notifications (2026-12-21, PR #16 from binaa/wave-c1-reports, Wave C track C1)
- BK-088: printable specialist report from W07 (`/children/:id/report`, print or save as PDF, no overall score, independent and assisted apart, non-diagnostic notice); parent summary export from P03 (released items only); admin Reports with usage counts (`admin_usage_report`) and audit-log viewer (`admin_audit_log`).
- BK-091 [Assumption – pending D7]: retention periods per center and data type, audited; `run_retention` dry run only, real deletion refused until D7; per-child JSON export for data-rights requests, audited, expiring.
- BK-087 A08 parent notifications [pending D30/D7]: triggers for new home assignments, active plan versions, released notes and progress (codes and IDs only, linked guardians only); list, unread count, per-kind settings, quiet hours; push behind `PushDelivery` (no-op).
- BK-078 dashboard part: W07 center-session tag and "adult helped" marks.
- SQL tests 80–82; dashboard 104 bk tests, app notification tests; 48 new goldens on Linux; CI green.

## Child side of the app (2026-12-21, PR #15 from binaa/wave-b2-child, Wave B track B2)
- BK-050 server pull: `child_device_plan`, `set_child_comfort_settings` (stale save refused), `set_child_avatar` (migration `20261219600001`, SQL tests 60–61); `RemotePlanApi` and `PlanSync` with a plan cache (drift schema v2); child mode plays from the cache and pulls in the background.
- BK-063 C03 today's list (specialist's order, green checks, "done for today" with only a home button, no time/streak/score). BK-065 C04 details with spoken goal, player records child/assignment/context, A07 gate on exit, C06 day completed. BK-066 P05 comfort settings per child (low stimulation, high contrast, sound, volume, animation; specialist accommodations read-only) applied in child mode and synced. BK-067 C07 badges, C08 stars and rewards (never bought, never decrease, D24), avatar and frame, C09 journey without numbers (D23). BK-078 center session tag and one-tap adult assist (results marked assisted).
- Images AR-035 (8 badges) and AR-036 (6 rewards) with Codex CLI; child lines in Egyptian Arabic with Codex (plural forms written by Claude).
- Tests: bk063_067 tests and 22 goldens on Linux; P01 goldens regenerated (comfort tile); data package 107 tests; CI green.

## Results view, privacy texts and pilot hardening (2026-12-21, PR #14 from binaa/wave-b4-results-dashboard, Wave B track B4)
- BK-072 W07 progress and results (`/children/:id/results`): per-skill table (primary/secondary, home/center, activity/parent report, free practice; correct without help and with help always apart, no total across skills), weekly trend with printed values, goals with criteria status, home adherence, observations, drill-down to trials, 4/8/12-week and context filters, non-diagnostic notice. Fix: `goal_criteria_eval` now also evaluates the criteria shape saved by W04 (migration `20261219700001`).
- BK-118 (D78): `center_settings.new_results_window` (`since_last_review` default, `last_7_days`), admin dropdown in W11, audited; W01 follows it.
- BK-079: privacy policy and consent texts ar/en in `docs/legal/`, version `2027-01-draft-1`, DRAFT – needs legal review [pending D7]; rows in `consent_texts` stay unpublished, sha256 checked in CI. Arabic written with Codex CLI and checked against the English. A05 shows the summary and the draft notice.
- BK-080: `docs/security/` security review (gaps G1–G13 for the user), backup/restore runbook [pending D7], error-reporting design [pending D31]; SQL test 71 for RLS coverage; 10 write grants without a policy revoked (migration `20261219700003`); dashboard `ErrorReporter` with PII scrubbing, no-op until D31.
- Tests: dashboard 94 bk tests, SQL tests 70–72, W07 goldens on Linux; CI green.

## BK-083 follow-ups and first MVP content (2026-12-19, PR from binaa/bk-083-followups-bk-061-content)
- Block chosen by the user with interactive questions (D65): PR #6 merged first ("Sì, mergiala ora (Recommended)"), then "Seguiti + BK-061 (Recommended)", images "Vestiti (Recommended),Oggetti di casa (Recommended),Verdure e cibo,Veicoli", activities "≥2 per motore, oggetti veri (Recommended)".
- BK-083 follow-ups: `trial_result` gets an optional `errorDetail` (engine `TrialResponse.errorDetail`, runner, `TrialResultPayload`); ENG.EMOTION_FACES stores the emotion of the face chosen next to `confused_with`. Old events keep their JSON shape. Test helper `currentAnswer` knows the emotions play area; the d71 test loads every bundled activity through `activityProvider`, so the registry runs the real engine checks. docs/04 updated.
- BK-061 first slice: shared picture bank CS-OBJECTS-01 (36 pictures in six groups: AR-028 fruit and home animals, and the new AR-031 clothes, AR-032 home things, AR-033 vegetables and food, AR-034 vehicles, generated with Codex CLI, D73). Tags `group`, `kind` (fruit and food are both `food`, so "odd one out" never asks to tell a tomato from fruit) and `name`.
- Six new demo activities (draft, pending D6, no voice): ACT-ODD_OBJECT-0001, ACT-MATCH_OBJECT-0001, ACT-SORT_FRUIT_ANIMAL-0001, ACT-SORT_CLOTHES_HOME-0001, ACT-MEMORY_FRUIT-0001, ACT-EMOTION_FACE-0002 (four faces, D2). Demo list: 12 activities, every engine at least two.
- AR-031 – AR-034: first image of each family shown to the user; the car redone without the roof handle (user: "Rifai l'auto, poi procedi"), the bicycle redone once (background not transparent). All 24 reframed to 10% padding. About 20 MB of PNG more in the app.
- BK-064: the shapes & colours world now has four cards (ACT-MATCH_OBJECT-0001); its 22 goldens deleted in their own commit and regenerated on Linux; the fit test scrolls each card into view.
- Validator: the girl-faces test expects the error on both emotion activities. Goldens BK-061_* and BK-064_world_list_* are generated on Linux CI ([update-goldens]).

## Parent area and results aggregation (2026-12-19, PR #11 from binaa/wave-b3-parent, Wave B track B3)
- BK-071: `skill_summaries` kept by triggers per child, skill, day, context, source and free practice (no total across skills, duplicates ignored, backfill); `v_child_evidence`, `child_skill_results` (assigned specialist only), `goal_criteria_status` / `refresh_goal_criteria` (criteria met → pending review, never closes a goal), `guardian_overview` (D26 C, released items only), `guardian_report_task`. Migration `20261219500001_results_aggregation.sql`, SQL tests 50–51.
- BK-075 P01 parent home (child switcher, week in plain words, offline cache, sync status card, consent card); the picker's Parent card now opens P01. BK-076 P02 home activities, 7-day marks, "how to help" guidance, off-screen tasks, start child mode. BK-077 P03 progress and P04 notes, only after release, never a diagnosis, no percentages.
- `ParentRepository` with fake, Supabase [Assumption – pending D7] and device-cache implementations. 58 parent UI strings and 21 guidance texts in Arabic made with Codex CLI (all plural forms checked).
- D77 and D78 decided by the user; new BK-118. Tests: 22 parent tests, 24 goldens on Linux; CI green.

## Specialist work in the dashboard (2026-12-19, PR #13 from binaa/wave-b1-specialist, Wave B track B1)
- BK-073 W01 specialist home with the ready-for-review list (`specialist_home`, `mark_child_reviewed`); BK-068 W04 plan and goals with versions and conflict refusal (`save_plan_with_goals`); BK-069 W05 library of published versions with a live engine preview (silent, D77); BK-070 W06 assign and configure, pause, replace, end, free practice; BK-049 assessments, observations, staff-only suggestions; BK-074 releases to parents and audited control actions; BK-062 W10 content review with checklist A–G (+H for AI content), admin-only publish.
- The dashboard bundles a copy of `content/` without audio (`tool/bundle_content.py`, a test checks it matches).
- New open decisions D77 (preview audio) and D78 (what counts as new home results). D6 labels and terms marked as assumptions.
- Tests: 74 non-golden dashboard tests, 40 goldens on Linux, 464 SQL checks on CI; CI green.

## Identity in the app (2026-12-19, PR #9 from binaa/bk-040-044-app-identity, Wave A track A1)
- BK-040: auth behind an interface (fake for tests and `BENAA_AUTH=fake`, Supabase from config only [Assumption – pending D7]); A03 sign-in, recovery and invitation acceptance with the dashboard's `accept_invitation`; no sign-up without invitation; A04 shows only the account's roles and children (D22); admin-only accounts are sent to the web dashboard. New RPC `my_app_context()` with SQL test 10. The demo flow without login still works.
- BK-041: consent per child at the first guardian sign-in (A05), view and withdraw in A06; no child mode without consent.
- BK-042: adult gate with a two-digit sum and big keypad (specialists use the PIN) on every exit from child mode, the rail Settings and system back.
- BK-043: specialist PIN (`set_staff_pin` / `verify_staff_pin`, lock after 5 tries), assigned children only, child switch clears the previous child's state.
- BK-044: A06 settings (language without restart, sound, animation, low stimulation, high contrast, profile, help, about, PIN, sign out); sign out warns about unsent results and purges the outbox through the BK-050 sync service; auth tokens feed the sync.
- Adult screens stay portrait on phones (D53). About 100 ARB keys (MSA, no Codex needed). Tests: 251 local tests pass, 36 goldens generated on Linux; CI green.

## Plan to the complete application (2026-12-19, PR from binaa/plan-full-app)
- Status review against the original plan: P0 and P1 done, P2 about 40% (identity and dashboard not started), P3 about 55%, P4 child side only.
- PLAN.md rewritten: goal is the complete application (user: "Vorrei chiudere l'applicativo, non solo le MVP"), waves A (foundations, G2, G3), B (MVP, G4), C (P5 features), pilot last; blocking decisions D6, D7, D21, D30, D31.
- TIMELINE.md: rows for the blocks of 2026-12-09, 2026-12-14, 2026-12-19 and the three waves.
- CLAUDE.md: GitHub and pull-request workflow replaces the local-only rule; packaging in `out/` only for batches 01–07.
- BK-032, BK-034, BK-095 closed as superseded by BK-099.

## Specialist and admin dashboard (2026-12-19, PR #10 from binaa/bk-045-048-dashboard, Wave A track A2)
- New app `apps/dashboard` (Flutter Web, D2): Arabic RTL default and English, web and tablet landscape; 198 `dash*` ARB keys; design-system tokens only. Demo backend with fictional `example.test` accounts in dev/staging; `SupabaseDashboardBackend` from dart-define only, [Unverified] until D7.
- BK-045 sign-in, password reset, role-based menu (D22), route guards, session expiry 30 min idle / 12 h [Assumption], W11 account settings. BK-046 W08 accounts and invitations (single use, 72 h, token hash only, audited; e-mail sending pending D7). BK-047 W09 children, guardians, specialist assignment, consent overview, deactivation, deletion request, center settings. BK-048 W02 assigned children and W03 profile (overview, developmental profile, comfort settings, accommodations), audited access, admin purpose prompt (D32, D41).
- Migration `20261219200000_dashboard_accounts.sql` with SQL tests 20–22; `update-goldens.yml` covers the dashboard; `supabase_flutter` allowed.
- Tests: 34 dashboard tests, 24 goldens generated on Linux, `flutter build web` OK; CI green. No Codex needed (no new images, MSA labels only).
- Later: Arabic free-text notes need their own text direction in the English view.

## Result sync to the backend (2026-12-19, PR #8 from binaa/bk-050-051-sync, Wave A track A3)
- BK-050: `SupabaseRemoteResultApi` sends the encrypted outbox to `ingest_events` (idempotent by event id, per-event results, backoff, auth errors stop the sync until sign-in, nothing logged); `HttpRpcTransport` on `dart:io` (no new dependency); random device id; `SyncService` (start, resume, new event, offline probe every minute, `syncNow()`, `purgeAll({keepPending})` for BK-044). New RPC `register_device` (D40 shared tablets, revoked devices) with 20 SQL assertions.
- BK-051: `SyncStatus` stream and a calm `SyncStatusCard` in ar/en (11 ARB keys; Arabic reviewed with Codex CLI on 2026-12-19: 9 confirmed as they are, its two plural proposals not taken because they dropped the Arabic `few` form, 3–10).
- Without a backend URL and key the app stays local-only [Assumption – pending D7]. Tests: data 62 passed, app 9 new; CI green.

## Emotions game and "played today" (2026-12-19, PR from binaa/bk-083-emotions)
- Block chosen by the user with interactive questions (D65): "BK-083 emozioni (Recommended)", six emotions, boy and girl, word → face; BK-064 answers in the same PR.
- BK-083: `ENG.EMOTION_FACES` on the Choice family (task mode `word_to_face`, `optionsCount` 2–4, `emotionSet`; error code `confused_with`; hint ladder as the odd one out). Each trial shows the emotion word (Arabic in the character's gender, «سعيد / سعيدة») above three faces of the same character. Demo ACT-EMOTION_FACE-0001 (SOC.EMR, 6 questions) in the Social world, new content set CS-EMOTIONS-01. Validator: engine in `ENGINES`, checks of the parameters and of the `emotion_<x>` word keys; 52 validator tests. No instruction voice yet.
- AR-030: 12 faces (happy, sad, angry, scared, surprised, calm × the boy and the girl already in the app) generated with Codex CLI (D73); first face approved by the user; both "surprised" faces redone once (too mild), five files rescaled from 1254 to 1024 px; all reframed to 10% padding. New fixed character <GIRL> in design/asset-style.md.
- BK-064: small green check «لعبتها اليوم / Played today» on the world's cards for activities finished today on this device (read from the encrypted outbox, new `Outbox.eventsSince`); the card stays playable. Return to the world after a game and the empty-state text unchanged (user answers).
- After the first screenshots the user asked "Yes, bigger faces": the face picture now fills 92% of the answer card (about 74% face instead of 59%); BK-083 goldens regenerated on Linux.
- Goldens BK-083_* and BK-064_world_list_played_* are generated on Linux CI ([update-goldens]).

## Parallel sessions merged into main (2026-12-19)
- BK-114 (PR #3): local Supabase database on PostgreSQL 17 (the CLI accepts only 15 and 17), backend CI job on postgres:17, Supabase CLI pinned to 3.7.0 in CI (D76). `backend-supabase` is green again.
- BK-053 (PR #4): content validator (`tool/content/validate.py`, Python), JSON Schemas for activities, content sets and locale texts (`tool/content/schemas`), new CI workflow `content.yml` (D74, D75). Missing audio is a warning, a missing picture an error. Follow-up BK-115.
- Integration with BK-058: `ENG.MEMORY_CARDS` added to the validator, the test copy keeps a stub for every picture; 47 validator tests, content 0 errors, 0 warnings.

## Memory game and skill worlds (2026-12-19, PR from binaa/bk-058-064-memory-skills-world)
- Setup moved from the cloud session to the user's Windows PC (Flutter 3.50.3, Android SDK, emulator). Work now goes through pull requests to main (user: "devi lavoroare come pr").
- BK-058: `ENG.MEMORY_CARDS` on the Pairing family; demo ACT-MEMORY_ANIMAL-0001 in the Thinking world with the AR-029 animals (lion, elephant, turtle, butterfly) generated with Codex CLI (D73), new content set CS-ANIMALS-01 (AR-029 + AR-028 animals). No instruction voice yet.
- BK-064: a skill world opens with its assigned activities as C03-style cards; «العب» opens the player and leaving returns to the world; calm empty state. bk101 test updated (tiles no longer open the coming-soon page).
- CI: new workflow `update-goldens.yml` regenerates missing goldens on Linux with Flutter 3.50.2 and commits them to the branch (user: "Linux CI is the reference (Recommended)"); goldens made on Windows are not committed.
- Lesson L42: every image or asset is generated with Codex CLI.

## Two more engines and the result outbox (2026-12-14)
- Work split over three subagents (user: "continua fai le altre parti dell'app con diversi agent"), integrated and checked by the orchestrator.
- BK-057: `packages/engines/pairing`, preset `ENG.MATCH_IDENTICAL` «اختر الشكل المطابق / Find the same one» (tap, tap target then option, drag; tap-to-place always works), demo ACT-MATCH_SHAPE-0001.
- BK-059: `packages/engines/slots`, preset `ENG.CATEGORY_SORT` «ضع كل شكل في سلة لونه / Put each shape in the basket of its colour» (drag with snap, tap a bin, tap item then bin; bins follow reading order), demo ACT-SORT_COLOR-0001. Orchestrator fixes after the screenshots: bin labels use the theme font (they showed as boxes), the item to sort is framed like the pairing target.
- App: the player runs all three engines; «نشاط جديد» cycles odd shape → match shape → sort by colour → odd colour. New instruction voices (Arabic boy/girl, English), checked by phonetic transcription; two wrong takes regenerated.
- BK-050 first slice: `packages/data` with an encrypted drift outbox, backoff and a sync worker behind a remote interface (fake until D7). Not wired in the app yet; D72 (SQLCipher or sqlite3mc) added as Open. New allowed dependencies: drift, sqlite3, drift_dev, build_runner.
- D72 decided by the user: "SQLCipher (Recommended)". The app now stores every result event in the encrypted outbox on the device (root `hooks: user_defines: sqlite3: source: sqlcipher`; new allowed dependencies flutter_secure_storage and path_provider). Nothing is sent to a server until D7.
- Tests: pairing 28, slots 24, data 28 (+1 skipped: the plain-SQLite refusal test), app 914 including 68 new goldens BK-057_* / BK-059_*. flutter analyze clean, guard checks pass.

## D71 – First game: «اختر المختلف / Pick the different one» (2026-12-09)
- Scope decided by the user (D71): "Playable slice (Recommended)", "Find the odd one out (Recommended)", "Both", "Follows boy/girl choice (Recommended)".
- New packages: `packages/game_engine` (BK-052 part: config and content readers, engine contract and registry, activity runner, result events; BK-054: answer card, prompt bar, progress dots, feedback banner, play palette in the three modes) and `packages/engines/choice` (BK-055: `ENG.ODD_ONE_OUT`). game_engine re-exports core_models so engines keep the dependency rule.
- Content (D17 layout): CS-SHAPES-01 (24 drawn shapes), ACT-ODD_SHAPE-0001 and ACT-ODD_COLOR-0001 (6 questions, help after 2 wrong tries, answer shown after 3), Arabic boy/girl and English instruction texts and voices; bundled into the app by tool/content/bundle.py (a test checks the bundle matches content/).
- App: «ابدأ التدريب» on C01 opens the player C05 (landscape, boy or girl character, voice instruction with replay, help button, pause with continue / leave, calm "try again", praise) and C06 at the end (big star, ribbon, three stars, «نشاط جديد» / «العودة»). New voices: praise, try again, activity done (Arabic boy/girl, English).
- Fix found by the tests: the first instruction waits for the stored boy/girl choice, so a girl hears «اختاري المختلف» from the first word.
- Tests: 50 goldens BK-055_*, 18 player tests, 14 runner tests, 9 engine tests. flutter analyze clean, 830 app tests pass, guard checks pass.
- AR-028 requested: 12 real-object icons (fruit, animals) for the next content set.

## BK-110 – Boy / girl choice before Skill Building (2026-12-09)
- Scope and details decided by the user (D70): "OK, go", "Every time, last marked", "Text and voice", "Drawn in Flutter".
- Girl poses AR-018 cleaned (halo removed, fully opaque, 1024² framed like the boy) with tool/assets/clean_ar018.py.
- New screen A-GENDER «من سيلعب اليوم؟ / Who's playing today?» after «تنمية المهارات»: picker header and title (layout now shared as `EntryCardsScreen`, picker goldens unchanged), two cards with the AR-004 boy and the AR-018 girl in a scene drawn in Flutter (new `BenaaChoicePalette`), white word pill; last choice kept on the device (`shared_preferences`, new allowed dependency) and marked.
- Flow: picker → choice → turn phone (phones in portrait) → C01; back from the rotate screen returns to the choice. For a girl the rotate screen says «أديري الهاتف لنبدأ اللعب» and plays the new clip «يلّا يا بطلة! لِفّي التليفون…» (Laomedeia, checked by transcription and a phonetic check).
- CI (PR #1): format:check fixed (entry_header.dart, whitespace; red on main too). backend-supabase red on main too ("Invalid db.major_version: 16") → BK-114 (user: "New backlog item (Recommended)").
- 24 goldens, 32 widget/layout tests; older flow tests now tap the choice. flutter analyze clean; 764 app tests, 63 design-system and 57 core-model tests pass. APK binaa-BK-110-2026-12-09.apk built with the Maven mirror.

## BK-113 – Same style as the references (D69) – 2026-12-09
- Cairo 800 (ExtraBold) added and used for titles, greetings, rail labels, tile names and buttons (user: "Cairo 800").
- Rail B bigger like the reference: icons 34·f, labels 15·f (14·f on phones), shapes of the references (grid, rising bars, filled gift).
- Coming-soon page on phones sized like the reference; C02 world icons a little larger.
- Welcome buttons stay text only (V3; icons added and removed again at the user's correction "Text only, like before (V3)"); picker unchanged (user: "For what already approved keep it").
- All goldens updated; flutter analyze clean, 707 app tests and 63 design-system tests pass. Reference vs app sheets in design/explorations/2026-12-09_style_match/.

## BK-101 – Coming-soon page in the C01 family (2026-12-09)
- Header = C01 greeting (avatar with lilac ring, «أهلًا يا بطل»); the journey bar is gone.
- The word on the sign of the coming-soon picture was painted out (new file coming_soon_scene_blank.png, the delivered file is kept); «قريبًا» / "Soon" is written on it from the new ARB key comingSoonSign, so English no longer shows the Arabic word.
- Layout checks: text inside a widget keyed `onPicture_*` may lie on its picture. 16 goldens updated; flutter analyze clean, 707 tests pass.

## BK-099 follow-up – C01 card like the reference (2026-12-08)
- Card picture and the hair/sparks cut-out taken from BK-099_01 (text and button removed); the boy's hair and the sparks go slightly over the card edge. C02 tiles unchanged (user: only where the reference has the effect).
- Bigger greeting, title, subtitle and button; avatar with lilac ring; gold medal counter. 18 C01 goldens updated; flutter analyze clean, 707 tests pass. New APK built with the Maven mirror.

## BK-099 – Child home C01 and skills world C02 rebuilt (2026-12-08)
- Rail D68 B (user choice "B – narrow at the edge"): white panel against the start edge, full height, rounded inner corners, logo on tablets only, simple purple icons.
- Child screens use the welcome background with moving waves (still in low-stimulation mode).
- C01: «أهلًا يا بطل» with avatar, one card «تدريب اليوم» with the boy picture (from AR-010 BK-099_01c), big «ابدأ» button (opens coming soon until C03), stars and badges counters. C02: «عالم المهارات» between golden rays, line under it, 9 world tiles 5 + 4.
- D61 sizes (393-dp phone, ×1.5 on tablets); 6 new ARB keys ar/en.
- Tests: 36 new goldens, BK-099 widget tests; BK-095 child goldens deleted (own commit); BK-101 goldens updated (same shell). Checks: flutter analyze clean, 707 tests pass, guard checks pass. Format check flags apps/benaa_app/lib/src/common/entry_header.dart (not changed here; formatter version).
- Asset requests: AR-010/011 integrated, AR-012 closed (user "agree"), AR-018/019/021/023–027 received; AR-020 and AR-022 not delivered.

## Step 1 of BK-099 – screens vs references, pictures to generate (2026-12-08)
- Session branch brought to 3adb8ac (fast-forward). Screen sheets app vs reference in design/explorations/2026-12-08_screen_sheets/ (goldens, no new render).
- Review page «Binaa – screens and pictures to generate» with tick boxes: AR-010/011 prompts updated to the portrait family; AR-018 – AR-027 proposed (girl character, boy/girl screen, empty coming-soon sign, C03–C09 references); AR-012, AR-007, AR-008, AR-009 proposed to close.
- User answers (interactive questions): BK-100, BK-102, BK-105, BK-106, BK-107 approved on the phone (Done); BK-111 checked with the BK-099 APK; D60 scope decided (later, before store → BK-112); D66 decided (C: cards now, profile later).

## BK-111 – Same sizes on every phone (D61 C) – 2026-12-08
- New `FixedSizes` (common/entry_header.dart): text, buttons, logo and back button on the welcome, picker, coming-soon and rotate screens keep the sizes of a 393-dp phone on every phone; narrower phones get a little less; tablets one ×1.5 set (user choice; first version ×1.25).
- The picker header no longer grows on tall screens; spare height goes to the cards and gaps.
- 20 tablet goldens updated; phone and landscape goldens unchanged. New test bk111_fixed_sizes_test.dart. Status: Awaiting visual approval.

## BK-109 – "Turn your phone" screen with voice (2026-12-08)
- New screen A-ROTATE between the picker and Skill Building when the screen is in portrait: a drawn phone turns, one sentence (ARB), the module opens by itself in landscape, small «Continue» after 3 s for phones with rotation locked, back to the picker; tablets in landscape go straight in.
- Look A chosen by the user (D63): welcome background and waves, logo at the welcome's place.
- Spoken guidance (D64): Gemini voices Laomedeia (Arabic, Egyptian) and Puck (English), sentence 1 [Assumption – pending the sentence choice]; plays once, tap on the phone repeats, not automatic in low-stimulation mode. New dependency `just_audio`.
- English voice generated again without any prefix (the first one still said "Say excitedly"); version chosen by the user.
- Checks: flutter analyze clean, 688 tests pass (27 new, 16 new goldens), guard checks pass. APK tested by the user on the phone and approved (2026-12-08).
- Also: rule D65 (questions in an artifact or as interactive questions, CLAUDE.md §11); BK-110 boy/girl choice as placeholder (D66 open).

## Review fixes 2026-12-08 – splash, welcome, picker (BK-105, BK-106)
- Phone test 2026-12-08: splash shows at once (no pale frame, no status bar at launch); welcome buttons text only (user choice V3), subtitle on balanced lines.
- Welcome: clear gap between logo and centre line (portrait); language button L1 (user choice): pill with globe and the other language's full name, short name on narrow phones (replaced: the full name, smaller text on narrow phones).
- BK-107: the app is called «Binaa» in English (app name, web title, English texts); code names unchanged.
- Splash: no longer holds the Android launch screen while the pictures load (it made the plain lilac start screen last longer).
- BK-108 (D62, choice A): the picker takes the welcome background and waves; the logo has the same size and place on both screens, with a clear gap under it; welcome ⇄ picker cross-fade, the picker cards come in one after the other.
- BK-108 follow-up: the same places in Arabic and English – each text box is as tall as the longest language, the English picker title fits on one line (font down to 70 %); new test for every device at normal and double system text.
- BK-108 approved by the user (2026-12-08) and moved to main.
- Status bar hidden on every screen, also after returning to the app; Android/iOS launch without status bar (BK-106, D59).
- No grey placeholder while pictures load; splash starts once its pictures are ready.
- System font size no longer changes the layout (at most 1.15×, D58); test at 2.0 on 3 devices × ar/en.
- Welcome tagline readable; tablet scene edges faded. Picker title rays clear of the screen edges.
- No overlapping or cut text: 188-case check over all screens, devices, orientations, languages and font sizes; skills world texts shrink instead of being cut.
- Checks: flutter analyze clean, 619 tests pass (goldens BK-103 welcome/picker updated).

## Batch 07 – Phase 2 foundations (M2.1)
- core_models (BK-035): pure-Dart models, enums equal to the database, result event per engine contract; 57 tests.
- Supabase (BK-036): 12 migrations (~50 tables), RLS on every table, ingest_events, guardian_completion, admin_read_child_clinical (D41), staff PIN (D42), triggers (D48 published-only, history, immutability); 267 SQL checks pass on local PostgreSQL 16 with stand-ins.
- App foundations (BK-037): go_router with sitemap IDs, Riverpod providers, flavors dev/staging/prod, error handling, logger without child data (marker-name test).
- CI guards (BK-038): ARB parity, no colour literals, dependency rules, secret scan, fictional-data scan; CI jobs checks + backend (+ Supabase CLI job, unverified).
- Tokens and states (BK-039): no raw colours in the app (audit test), standard loading/empty/error/offline/permission states for adults and children; 46 goldens.
- Phone mascot (BK-096) and a new check for texts cut by maxLines (fixed one older clipping).
- New: BK-097 (missing design-system tokens).

## Batch 06 – Layout fixes on the child screens (BK-095)
- Welcome: language toggle redesigned (pill, segments ≥48 dp, solid surface, safe top-start corner, reserved space).
- Child home: icons inside tiles, icon and title centred as a group, all tiles and the six rail items visible on phones and tablets, stats fit on small phones with 1.5× text.
- Skills world: title centred over the grid, bottom row not cut on phones, tile titles keep a margin.
- Automated layout checks (93 widget tests: overlaps, clipping, centring, 48 dp, overflow) on 5 devices × ar/en; 44 goldens BK-095. BK-034 tests and goldens removed (commit 36b66e7). Work interrupted by a container restart was recovered as a WIP commit (83cb578).
- Decisions recorded: D39–D42, D50–D52.

## Batch 05 – Epics, MVP scope, roadmap, strategies; child screens full RTL
- Docs: 13-epics-user-stories (14 epics), 14-mvp-scope (MVP loop, 5 engines pending D6, gate checklists G1–G4), 15-roadmap (no durations, S/M/L, critical path), 16-testing-strategy, 17-content-production, 18-specialist-review, 19-scalability-commercialization.
- Backlog: 60 stories BK-035 – BK-094 merged (48 MVP, 12 Later); labels scope:mvp / scope:later.
- App (BK-034): full RTL in Arabic (D46), closer proportions, painted sky, rays, bigger mascot, one pastel per world tile (new tokens); 44 goldens; BK-033 tests and goldens removed (commit 64de08c).
- Decisions recorded: D43–D46. Opened D47–D52. Optional asset requests AR-007 – AR-009. content/README aligned with D17.

## Batch 04 – Design system, database model, architecture; screens rework
- Design system (BK-019): brand tokens re-sampled from the logo, standard / low-stimulation / high-contrast token sets with contrast checks, docs/10-design-system.md, final asset-style.md proposal, 40 specimen goldens.
- Database model (BK-020): docs/11-database-model.md, ~36 core tables with RLS; SQL runs on PostgreSQL 16 with Supabase stubs, RLS smoke test.
- Technical architecture (BK-021): docs/12-architecture.md, 6 diagrams, options for D30/D31.
- Screens rework (BK-033): welcome, child home, skills world rebuilt to the references with the real illustrations, provisional transparent logo, D34 order, D35 tagline; 44 goldens; BK-032 tests and goldens removed (commit c9caaa6).
- Assets AR-003 – AR-006 integrated; hero corner waves removed (D38). Decisions recorded: D36–D38. FR doc aligned with D32/D33.

## Batch 03 – Discovery docs (part 2) and screens from the user's references
- Docs: 05-personas (10 proto-personas), 06-user-journeys (10 journeys), 07-sitemap (35 routes, 6 diagrams), 08-functional-requirements (143 FR), 09-non-functional-requirements (95 NFR), 20-prd-review.
- App: welcome, child home and skills world rebuilt from the user's ChatGPT references (RTL-correct, D22/D23 applied), illustration placeholders AR-003 – AR-006; 40 goldens; 59 tests pass. The BK-029 home was removed (deletion is in commit c2871a0 by mistake).
- Decisions recorded: D2–D4, D8, D11, D14–D18, D20, D22, D23, D25. Opened D24, D26–D33. References, asset style guide (draft) and 16 ready-to-paste prompts added.

## Batch 02 – Discovery docs (part 1) and starter app
- Docs: 00-vision-scope, 01-market-analysis, 02-curriculum, 03-skill-taxonomy (64 skills, 9 domains), 04-game-engine-catalog (25 engines, engine contract).
- Starter Flutter app (Benaa, Arabic RTL default + English), packages benaa_l10n and benaa_design_system (provisional tokens, Cairo font), 20 golden screenshots; analyze and tests pass locally (Flutter 3.50.2, Melos 8.10.2).
- Decisions recorded: D1 BaaS, D5 user alone with Claude Code, D19 assessments; opened D14–D18, D20, D21. User input log added. ChatGPT PRD added as input (BK-031).

## Batch 01 – Phase 0 setup
- Local git repository `benaa/` with CLAUDE.md, center brief, project plan and logo.
- Product renamed to Benaa – بناء, single modular app with the Skill Building module (D9, D10, D13).
- Repository structure, tracking files, decisions D1–D13, ADR template.
- GitHub issue and PR templates, labels, milestones, CI workflow, Melos configuration.
- No application code yet.
