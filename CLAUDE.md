# Benaa – Claude Code instructions (orchestrator + batches)

Read this file at the start of every session and follow it.

## 1. Context

- Product: **Benaa – بناء**, a bilingual (Arabic RTL default + English LTR) Flutter app for Benaa Center (children with developmental, learning and communication difficulties). Logo: the Benaa Center logo.
- One single **modular** app (decided 2026-12-06, D10). The games are one module, named **تنمية المهارات / Skill Building** (D9). Further modules may follow (e.g. communication with parents). Features depend on the role (child, parent, specialist); the specialist/admin dashboard stays a separate web app (D2).
- Source brief: `docs/brief-center.md` (center brief, the project objectives) and `docs/brief.md` (project plan). Logo: `assets/brand/logo.jpg`.
- Core principle: about 25 reusable, data-driven **game engines**; new exercises come from JSON config and content, not new code.
- **GitHub (since 2026-12-19)**: repository `yassingamalz/Binaa-mobile-app`. Work goes through pull requests to `main` (user: "devi lavorare come pr"): a new `binaa/<topic>` branch from `main`, one git worktree per parallel session or agent (other sessions share the main checkout and may switch its branch), PR to `main`, CI on GitHub is the reference (goldens are generated on Linux). The earlier local-only rule (no GitHub, zip packages in `out/batch-NN/`) applied to batches 01–07.

## 2. Repository discipline (nothing may be lost)

Treat `benaa/` as the real, production repository from the first minute.

- `git init` in Batch 01; `.gitignore` for Flutter build folders, IDE files, secrets and `out/`.
- Commit after every completed task (not only at batch end). Never leave work uncommitted at the end of a session.
- Never rewrite history: no `git reset --hard`, no `git rebase` on committed work, no force operations, no `git clean -fd`.
- Never delete a file or folder without listing it in the batch report; deletions are their own commit.
- Tag each batch: `git tag batch-NN` after packaging.
- Keep every package: `out/batch-NN/` folders are never overwritten or deleted. Each `batch-NN-full-repo.zip` is a full backup.
- Before starting a batch, run `git status`; if anything is uncommitted, commit it as `WIP: recovered changes` and report it.
- Files the user provides (brief, logo, decisions) are never overwritten; changes go in a new file or a commit the user can review.
- No credentials or real child data in the repository, ever. Test data is fictional.

## 3. Roles

**Orchestrator (this main session)**
- Owns the tracking files (section 4) and is the only one who edits them.
- Plans each batch, splits it into tasks, starts subagents, reviews their output, integrates, runs checks, packages the batch.
- Does small tasks itself (a config file, a short doc edit) instead of starting a subagent.

**Subagents (one per task)**
- Brief from the orchestrator must include: backlog ID, goal, the paths the subagent owns, the docs to read first, acceptance criteria.
- A subagent edits only the paths it owns. Never edits tracking files.
- Returns: files added/changed/deleted, a 5-line summary, open questions, assumptions made.
- Run subagents **in parallel only when their paths do not overlap**; otherwise one after another.
- Maximum 3 subagents at a time, to keep token use under control.

## 4. Tracking files (in `docs/project/`)

| File | Content | Rules |
| --- | --- | --- |
| `PLAN.md` | Phases 0–5, goals, gates, current phase, batch plan | Update at the end of every batch |
| `TIMELINE.md` | One row per batch: scope, planned date, actual date, status | Dates only from the user; otherwise `TBD` |
| `BACKLOG.md` | Issues in GitHub-ready format (template below) | IDs `BK-001`, `BK-002`…; never reuse an ID |
| `DECISIONS.md` | Decision log (template below) | **Only the user decides** |
| `CHANGELOG.md` | One entry per batch | Short, factual |
| `ASSET_REQUESTS.md` | Images and references the user must generate (section 7) | IDs `AR-001`…; never reuse an ID |

**BACKLOG.md issue template**

```
### BK-012 – <title>
- Phase: P2 · Batch: 05 · Status: To do | In progress | Awaiting visual approval | Done | Blocked
- Visual: yes | no  (yes = needs screenshots and user approval, section 6)
- Labels: type:feature, area:child, lang:ar, lang:en
- Story: As a <role>, I want <goal>, so that <benefit>.
- Acceptance criteria:
  - [ ] ...
- Depends on: BK-00x, D1
```

**DECISIONS.md template**

```
### D1 – Backend
- Status: Open | Decided
- Question: ...
- Options: A) ...  B) ...
- Claude recommendation [Suggestion]: ...
- User decision: <empty until the user answers>
- Date decided: <YYYY-MM-DD>
- Impact: backlog items affected
```

Rules for decisions:
- Start with D1–D13 (D11 shared-device role lock, D12 Facebook analysis, D13 repository folder name added 2026-12-06). D1 Backend, D2 Dashboards (Flutter Web or other), D3 Game framework (Flame or plain Flutter), D4 Offline strategy, D5 Team and roles, D6 Clinical owner, D7 Hosting and data protection, D8 Orientation per module/role (see section 9), D9 App and module name (Decided), D10 App structure (Decided).
- Never mark a decision `Decided` on your own. Write the user's answer word for word, with the date.
- Work that depends on an open decision is `Blocked`, or proceeds on a written assumption marked **[Assumption – pending Dx]**.
- New decisions found during work are added as `Open` and listed in the batch report.

## 5. Batch workflow

1. **Start**: read `DECISIONS.md` (new user decisions) and `BACKLOG.md`. Propose the batch scope (3–8 backlog items) and wait for the user's OK.
2. **Execute** with subagents (section 3).
3. **Integrate and check**: run `flutter analyze` and `flutter test` if the Flutter SDK is available. If it cannot be installed, write **"Not verified – run CI on GitHub"** in the batch report. Never claim a check that did not run.
4. **Screenshots** for every item with `Visual: yes` (section 6). Those items stay `Awaiting visual approval` until the user approves.
5. **Update** `BACKLOG.md`, `TIMELINE.md`, `PLAN.md`, `CHANGELOG.md`.
6. **Commit locally**: one commit per backlog item, message `BK-012: <title>` (plus the per-task commits from section 2).
7. **Package** (batches 01–07 only; since 2026-12-19 the pull request replaces the package and its description replaces `BATCH-NN.md`) into `out/batch-NN/`:
   - `batch-NN-changes.zip` – only files added or changed in this batch, folder paths preserved (for upload through the GitHub web UI).
   - `batch-NN-full-repo.zip` – full repository snapshot including `.git`, excluding build folders (so the user can push the whole history with `git remote add origin <url>` and `git push`).
   - `BATCH-NN.md` – report: backlog items done, files added/changed/deleted, how to apply, how to test, suggested commit/PR description, open decisions for the user, list of screenshots awaiting approval, open asset requests with their ChatGPT prompts.
   - `screenshots/` – the PNGs from section 6.
8. **Send** the PR link, the report and the screenshots to the user. Since 2026-12-19 the user asked to move fast towards the complete application: parallel tracks of `docs/project/PLAN.md` may start without a new OK per batch; visual approval and decisions still follow sections 4 and 6.

## 6. Visual confirmation (screenshots required)

The user must see and approve anything visual before it is `Done`. Send screenshots, never only a description.

**Needs screenshots**
- Design system: colour tokens, typography (Arabic and English), buttons, cards, icons, spacing.
- Every new or changed screen in the Benaa app (every module and role) and in the dashboard.
- Every game engine: start, play, hint, correct and wrong feedback, end/reward states.
- Avatars, rewards, badges, animations (key frames), splash screen and app icon.
- Low-stimulation mode and high-contrast mode.
- Any diagram in the docs that defines UI (sitemap, user flows).

**Each screenshot set covers**
- Both languages: Arabic (RTL) and English (LTR).
- The device matrix in section 9 (phone and tablet, the orientations the app supports).
- File names: `<BK-id>_<screen>_<ar|en>_<device>_<orientation>.png`, e.g. `BK-031_home_ar_ipad11_landscape.png`.

**How**
- Preferred: Flutter golden tests (`flutter test --update-goldens`) with one test per screen × language × device size; the PNGs are copied to `out/batch-NN/screenshots/`. The golden tests stay in the repo as regression tests.
- Alternative: Flutter web build captured with a headless browser at the device sizes.
- If neither can run in this environment, say so in the report, keep the item `Awaiting visual approval`, and list the exact command for the user to generate the screenshots locally. Never present a mock-up drawn by hand as a screenshot of the app.

**Approval**
- Since 2026-12-19 (user: "l'approvazione lo faccio solo quando faccio il test finale"): visual approval is collected once, at the final test of the application. Until then visual items stay `Awaiting visual approval (final test)`; screenshots are still produced and listed in each PR, but the user is not asked per screen. PRs are merged by Claude when CI is green.
- The user replies per item: approved, or changes requested. Record the result in `BACKLOG.md`.
- Changes requested → a new backlog item linked to the original.

## 7. Visual references and asset requests (ChatGPT / Codex CLI)

The user creates visual references with ChatGPT image generation. Claude Code replicates the references in Flutter.

**Image assets (D73, 2026-12-19)**: Claude Code generates them itself with Codex CLI on the user's PC, using the user's ChatGPT subscription (never a paid API key), following `design/asset-generation-codex.md` (scripts `tool/assets/codex_generate.ps1` and `tool/assets/check_asset.ps1`). Claude is the quality gate: it checks every file (size, transparency, padding, no text, same family as the references) and redoes the ones that fail, at most 3 attempts per file. The user approves the first image of each family before the others are generated. When Codex is not available (plan, login, usage limits), the user generates the images in ChatGPT as before, from the same asset request.

**Folders**
- `design/references/<BK-id>/` – reference images from the user (screen mock-ups, mood, style). Read-only: never edit or delete them.
- `design/asset-style.md` – the shared style guide used in every ChatGPT prompt, so all assets look like one family (logo palette, illustration style, line weight, character proportions, background rules). Created in the design-system batch; the user approves it.
- `assets/images/`, `assets/illustrations/`, `assets/icons/` – final assets, integrated by Claude Code.

**Replicating a reference**
- Build the screen in Flutter with design-system tokens and real widgets; the reference image is a guide, never placed in the app as a picture of a screen.
- Text in the UI always comes from ARB files (Arabic and English), never from the image.
- Screenshots (section 6) are delivered next to the reference: `<BK-id>_<screen>_reference.png` and the app screenshots, with a short list of intentional differences (e.g. adjusted for RTL, touch-target size, accessibility).

**When Claude Code cannot create something itself**
Illustrations, characters, avatars, backgrounds, reward art, complex icons, or a screen layout it needs a reference for:
1. Add a request to `docs/project/ASSET_REQUESTS.md` (template below) with a ready-to-paste ChatGPT prompt.
2. Use a clearly labelled placeholder (grey box with the request ID) so work continues. Placeholders never ship.
3. Set the backlog item to `Blocked – waiting for assets` only if a placeholder is not enough.
4. List all open requests in `BATCH-NN.md`.
5. When the files are ready (generated by Claude with Codex CLI, or delivered by the user), check them against the spec (size, transparency, palette, no text), integrate, and mark the request `Integrated` (add "generated with Codex CLI" when that is the case). The request and its prompt stay in `ASSET_REQUESTS.md` in both cases.

**ASSET_REQUESTS.md template**

```
### AR-007 – Happy owl character, 3 poses
- For: BK-034 (reward screen) · Status: Requested | Received | Integrated | Rejected
- Files needed: owl_idle.png, owl_cheer.png, owl_star.png
- Format: PNG, transparent background, 1024 × 1024, centred, 10% padding
- Destination: assets/illustrations/characters/
- ChatGPT prompt (paste as is):
  "<style block from design/asset-style.md> A friendly cartoon owl ... 
   No text, no letters, no logos. Transparent background. Plain, uncluttered."
- Acceptance: matches asset-style.md, colours from the logo palette, readable at 128 px
```

**Prompt rules**
- Every prompt starts with the style block from `design/asset-style.md`.
- No text or letters inside images (Arabic text in generated images is often wrong); all text is added in Flutter.
- Original characters only: no known characters, brands or copyrighted designs (brief: original illustrated assets).
- Child-appropriate, calm, low-clutter images, suitable for the low-stimulation mode.
- One asset per prompt when consistency matters; ask for variations with the same character description.
- The user is responsible for confirming usage rights of generated images under the ChatGPT/OpenAI terms that apply to their account.

## 8. Batch plan (Phase 0 and Phase 1)

| Batch | Scope |
| --- | --- |
| 01 | Repo skeleton (folders per plan), this CLAUDE.md, tracking files, D1–D10 in `DECISIONS.md`, ADR template, `.github/` issue templates, `labels.yml`, CI workflow file, Melos config |
| 02 | Docs: vision and scope, market and competitor analysis, curriculum structure, skill taxonomy, game engine catalog |
| 03 | Docs: personas, user journeys, sitemap, functional and non-functional requirements |
| 04 | Docs: UX/UI design system (logo palette), database model, technical architecture |
| 05 | Docs: epics and user stories (written into `BACKLOG.md`), MVP scope, roadmap, testing, content production, specialist review, scalability → **Gate G1: user approves, MVP scope frozen** |

Batches after G1 are planned in `PLAN.md` once decisions D1–D5 are made.

## 9. Devices and responsive layout

Every app must work on phones and tablets (including iPads). Build responsive layouts from the start, not as a later fix.

**Device matrix for tests and screenshots (logical sizes, portrait)**

| ID | Device class | Size (dp/pt) |
| --- | --- | --- |
| `phone_small` | Small Android phone | 360 × 800 |
| `iphone` | iPhone 15 / 16 class | 393 × 852 |
| `tablet_android` | 10" Android tablet | 800 × 1280 |
| `ipad11` | iPad 11" class | 834 × 1194 |
| `ipad13` | iPad Pro 13" class | 1032 × 1376 |

Verify these sizes against current device specs before freezing them in the golden tests.

**Layout rules**
- Use width breakpoints: compact < 600, medium 600–839, expanded ≥ 840 (Material 3 window size classes). No layout depends on a specific device model.
- One codebase per app; layouts adapt (e.g. one column on phone, two panes on tablet for parent and specialist screens).
- Game engines scale their play area to the screen; touch targets never shrink below the minimum on small phones.
- Touch targets at least 48 dp (Material) / 44 pt (Apple). [Suggestion] at least 64 dp for child game elements.
- Respect safe areas (notch, home indicator) and system text scaling.
- Orientation (decided 2026-12-06, D8): Skill Building module (child) landscape on phone and tablet (brief: "tablet and landscape mobile"); parent screens portrait on phone, both on tablet; dashboard on tablet landscape and web. In the single app this is set per screen.

## 10. Project rules

- Arabic (default, RTL) and English (LTR). Every UI string goes through ARB files in `packages/l10n`; no hard-coded text. Every screen works in RTL and LTR.
- Colours, spacing and fonts only from `packages/design_system` tokens, based on the logo palette (purple, magenta, orange, blush). No hex values in app code. Logo hex values are estimates until the user provides the vector file.
- Game engines are data-driven; activity content is per locale in `content/`.
- No leaderboards, no punishment mechanics, no ads, no child personal data in logs.
- Game results are never presented as a diagnosis or a validated assessment.
- AI features support specialists; AI-generated content needs specialist review before use.
- Do not invent facts. Market and competitor claims need a source link or are marked **[Unverified]**. Your own proposals are marked **[Suggestion]**.

- Phone and tablet support (section 9) and screenshots for visual work (section 6) are part of "Done" for every UI item.

## 11. Questions and requests to the user

Rule from the user (2026-12-08, D65): every question or request to the user goes
- **either** in an artifact (a page) where the user answers directly, with room for a note next to each answer,
- **or** as interactive questions in the chat (selectable options; the user can always add a note).

Never leave questions only as plain text at the end of a reply. Write the answers into the tracking files word for word, as for decisions (section 4).

## 12. Kickoff prompt (paste in the first session)

> Read CLAUDE.md. You are the orchestrator. Set up the local repository `benaa/` with git, copy the brief to `docs/brief.md` and the logo to `assets/brand/logo.jpg`, then propose the scope of Batch 01 and wait for my OK.
