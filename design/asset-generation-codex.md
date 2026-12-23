# Asset generation with Codex CLI (Claude as quality controller)

Status: working procedure, tested on 2026-12-19 with AR-028 `apple_red.png`. **Not yet a decision**: recording it in `docs/project/DECISIONS.md` and in CLAUDE.md section 7 waits for the user's OK. Lessons: `docs/project/LESSONS_LEARNED.md` section 10.

## 1. What changes

Until now the user pasted the prompts from `docs/project/ASSET_REQUESTS.md` into ChatGPT and delivered the files. With this procedure Claude Code does it on the user's PC:

1. Claude prepares the prompt (style block from `design/asset-style.md` + the subject from the asset request) and picks the reference images.
2. **Codex CLI** (OpenAI) generates the image with its built-in `image_gen` tool, using the user's **ChatGPT subscription**. No API key, no paid API.
3. **Claude checks every file** (automatic checks + looking at it) and asks Codex again when a file does not pass.
4. Claude shows the result to the user. Integration in the repository follows the usual rules (section 5).

The user still owns the decisions: style, approval of the first image of a family, and the usage rights of generated images under the ChatGPT/OpenAI terms of their account (`design/asset-style.md` section 5).

## 2. One-time setup (per PC)

| Step | Command / check |
| --- | --- |
| Node.js 18+ and npm | `node --version`, `npm --version` (install with winget if missing) |
| Codex CLI | `npm install -g @openai/codex`, then `codex --version` (tested with 0.179.0) |
| Login with ChatGPT | `codex login --device-auth`: open the link, sign in **with the account that has the subscription**, enter the code. Do not use the plain browser login: it signs in silently with whatever account the browser has open (L30). |
| Plan | ChatGPT **Plus or higher**. On Free, Codex runs but has no `image_gen` tool (L31). After a plan change: `codex logout` and log in again (L32). |
| No API key | `OPENAI_API_KEY` must not be set. The scripts remove it from their own session and refuse an API-key login. |

`tool/assets/codex_generate.ps1` checks all of this before every run (login mode, plan, a real call to catch an expired token, L29).

**On Linux or in a cloud session** (2026-12-23): `npm install -g @openai/codex`, `codex login --device-auth` (the user opens the link and enters the code, also from the phone), then `tool/assets/codex_generate.sh`. The login lives in that machine only. Four at a time work. On 2026-12-23 about 60 pictures used up the usage window of the Plus plan; 40 more were possible after it was renewed.

## 3. Generating one asset

```powershell
powershell -File tool/assets/codex_generate.ps1 -RequestId AR-028 -FileName banana.png -Subject "a single ripe yellow banana." -Refs apps/binaa_app/assets/illustrations/worlds/world_learning.png,apps/binaa_app/assets/illustrations/worlds/world_emotions.png
```

- `-Subject` is the part of the ChatGPT prompt in the asset request that follows the style block.
- `-StyleBlock A` for characters, scenes and decorations; `B` (default) for icons and objects.
- `-Refs`: two or more delivered assets of the same family, so the new file matches (paths from the repository root).
- `-Opaque` for scenes with a background; `-Size` for other sizes (default 1024).
- `-DryRun` checks the login and writes the prompt without generating.

Output goes to a work folder **outside the repository**: `%USERPROFILE%\codex-image-work\<AR-id>\`, with `logs\` (prompt, Codex log, answer) and the previous attempt kept as `logs\<name>-before-<time>.png`.

Rules in every prompt (the script adds them): built-in `image_gen` only; no drawing with code; no script, SDK or API fallback (L34); exact final size (the tool returns 1254 x 1254, L35); real transparency; padding.

One asset per run. Codex runs are separate, so family consistency comes from the style block and the reference images, not from a shared chat.

## 4. Quality control (Claude, for every file)

**Automatic** (`tool/assets/check_asset.ps1 -Path <file>`; exit code 1 on failure):
- size as requested;
- transparent background (corners and edges empty), subject not touching the edge;
- padding at least 8% on every side; warning if the subject is off-centre;
- alpha statistics; previews on light and dark backgrounds in `previews\`.

**Visual** (Claude looks at both previews and compares them with the references):
- one subject, the one requested, recognisable at 64 px;
- no text, letters, numbers, logos or watermark;
- same family as the references (style, light, shadow, colour softness), palette from `design/asset-style.md`;
- child-appropriate and calm, original design;
- request-specific acceptance criteria in `ASSET_REQUESTS.md` (e.g. AR-028: fruit and animals told apart at a glance);
- the colours that make the subject recognisable (a cow with pink spots reads as a pig: say "black-and-white spots" in the subject, L41).
- For a set: one contact sheet with all files on light and dark backgrounds and at 64 px, shown to the user.

**If a check fails**: run the generation again with a corrected subject (say what to fix, e.g. "smaller, more padding", "no shadow under the leaf"). At most 3 attempts per file; then Claude reports the file to the user instead of trying again.

**Same visual size in a set**: `check_asset.ps1 -MinPaddingPercent 0 -Reframe 10` writes `<name>.framed.png` (subject cropped, centred, fitted inside 10% padding). Codex frames every image differently (AR-028: padding from 2% to 24%), so a set of icons is always reframed instead of regenerated; the framed file is checked again and is the one integrated (L40).

**Clean-up**: `check_asset.ps1 -Clean` writes `<name>.clean.png` (faint halo removed, subject fully opaque; the rule of `clean_ar018.py`). Use it only when the dark preview shows a halo, and check the cleaned file again.

## 5. Approval and integration

1. **First image of a new family or request**: Claude shows it to the user and waits for an explicit OK before generating the others.
2. Then Claude generates the remaining files one at a time, checks each one, redoes the ones that fail, and shows the set.
3. Integration (CLAUDE.md section 7, step 5): copy to the destination in the asset request, register in `pubspec.yaml` when needed, mark the request `Integrated` in `ASSET_REQUESTS.md` with the date and "generated with Codex CLI".
4. Commit per the repository rules (CLAUDE.md section 2). The work folder outside the repository is not committed.

## 6. Limits

- Image generation uses the shared ChatGPT/Codex usage allowance (5-hour and weekly windows). OpenAI publishes no fixed number of images; an image costs more than a text turn. If Codex reports a usage limit, wait for the reset.
- If the built-in tool is missing (plan, login, policy), the script stops: there is no fallback to the paid API.
- Generated images are proposals: the user's approval of the first image of each family stays mandatory.
