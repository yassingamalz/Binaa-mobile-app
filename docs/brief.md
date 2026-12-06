# Benaa Kids – Project Plan (GitHub + Claude Code)

Dec 6, 2026 · @Yassin Sohim

## Summary

Benaa Kids is a bilingual (Arabic RTL + English) Flutter app for Benaa
Center. It connects children, specialists and parents around individual
development plans. The core is about 25 reusable, data-driven game
engines instead of hundreds of separate games.

The work runs in 6 phases on GitHub, executed by Claude Code one issue
at a time:

1.  Phase 0 – Repo and tooling setup

2.  Phase 1 – Discovery docs (the 20 deliverables in the brief)

3.  Phase 2 – Foundations: design system, i18n, data model, auth

4.  Phase 3 – Game engine framework + first 5 engines

5.  Phase 4 – MVP apps: child, specialist, parent

6.  Phase 5 – Pilot at the center, then remaining engines and AI

Items marked **\[Suggestion\]** are my proposals, not requirements from
the brief.

## Brand, colours and languages

The Flutter theme is built from the Benaa logo palette. Hex values below
are **estimated from the logo image**; confirm them against the original
vector file before freezing the design tokens.

| Role         | Logo element                   | Estimated hex | Use in app                              |
|--------------|--------------------------------|---------------|-----------------------------------------|
| Primary      | Deep purple (petal + wordmark) | \#8E24AA      | App bars, primary buttons, headings     |
| Primary dark | Dark purple shade              | \#6A1B9A      | Pressed states, text on light bg        |
| Secondary    | Magenta / pink petal           | \#E91E8C      | Rewards, highlights, selected items     |
| Tertiary     | Orange petal                   | \#F7941D      | Stars, progress, call-to-action accents |
| Surface tint | Blush face silhouette          | \#FBE3DE      | Card backgrounds, child-mode surfaces   |

**\[Suggestion\]** Use the logo's bright tones only as accents in the
child app. Large areas use the blush and white surfaces, to respect the
brief's "soft colours, minimal distractions" and the low-stimulation
mode. Low-stimulation and high-contrast modes get their own token sets
derived from the same palette.

**Languages**

- Arabic (default, RTL) and English (LTR) from day one, switchable in
  settings.

- All strings in Flutter ARB files (flutter_localizations + intl); no
  hard-coded text.

- Game content (instructions, labels, audio) stored per locale in the
  activity data, not in code.

- Egyptian Arabic voice-over for child instructions (brief requirement);
  English audio track optional.

- **\[Suggestion\]** An Arabic-friendly font with Latin support, e.g.
  Cairo or Tajawal, to be validated by the designer.

## Challenges and open decisions

These must be settled before Phase 2 starts. The brief itself calls the
age range, name and tech stack preliminary.

| \#  | Decision         | Options                                                      | My view                                                                                                                                         |
|-----|------------------|--------------------------------------------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------|
| D1  | Backend          | Spring Boot + PostgreSQL (brief) vs Supabase/Firebase (BaaS) | **\[Suggestion\]** BaaS for MVP if the team is small; Spring Boot if a Java team already exists. Brief says avoid MVP complexity.               |
| D2  | Dashboards       | Flutter Web vs separate web stack                            | **\[Suggestion\]** Flutter Web: one codebase, shared models and i18n.                                                                           |
| D3  | Game framework   | Flame vs plain Flutter widgets                               | **\[Suggestion\]** Plain Flutter for most engines (cards, drag-drop, matching); Flame only where real-time rendering is needed (maze, tracing). |
| D4  | Offline          | Full offline vs online-first                                 | Brief asks for offline + sync; **\[Suggestion\]** cache assigned activities and queue results; sync on reconnect.                               |
| D5  | Who builds       | Team size, Flutter skills, designer, Arabic voice talent     | Unknown – needed to size the roadmap.                                                                                                           |
| D6  | Clinical owner   | Which specialist validates the skill taxonomy and content    | Unknown – required by the brief's review workflow.                                                                                              |
| D7  | Hosting and data | Where children's data is stored                              | Must meet Egyptian data protection law (Law 151/2020) and GDPR where applicable; needs legal check.                                             |

**Gaps I see in the brief \[Suggestion\]**

- No content production capacity defined: 25 engines need thousands of
  images and audio clips in two languages.

- No consent flow detail for parents (who signs, how consent is
  withdrawn).

- No definition of "mastery" per skill (e.g. 80% correct over 3
  sessions) – specialists must set it.

- No plan for tablets used by several children inside the center (fast
  child switching, PIN for specialist).

## Repository and GitHub setup

One monorepo, benaa-kids, with docs and code together so Claude Code
always sees the full context. **\[Suggestion\]** structure, assuming
Flutter for all apps (D2):

benaa-kids/  
CLAUDE.md \# rules Claude Code follows in every session  
docs/ \# the 20 discovery deliverables (Markdown)  
00-vision.md ... 19-commercialization.md  
decisions/ \# ADRs: one file per decision D1-D7  
apps/  
child_app/ \# Flutter (tablet + mobile landscape)  
parent_app/ \# Flutter  
dashboard/ \# Flutter Web: specialist + admin  
packages/  
design_system/ \# theme from logo palette, RTL widgets  
l10n/ \# ARB files ar + en  
core_models/ \# child, skill, activity, session, result  
game_engine/ \# engine contract, runner, scoring, hints  
engines/ \# one sub-package per engine  
data/ \# API client, offline cache, sync  
backend/ \# per D1  
content/ \# activity JSON configs + asset manifests  
.github/workflows/ \# CI

**GitHub configuration**

- Branches: main protected; work on feat/\<issue-number\>-short-name;
  merge via PR only.

- Milestones = phases (M0–M5).

- Labels: phase:\*, type:docs\|feature\|bug\|content,
  area:child\|parent\|dashboard\|engine\|backend\|design, lang:ar\|en,
  needs-specialist-review.

- GitHub Projects board: Backlog → Ready → In progress → Review → Done.

- Issue templates: Feature (user story + acceptance criteria), Engine,
  Content batch, Bug.

- CI on every PR: flutter analyze, flutter test, golden tests in both ar
  and en, build check.

- **\[Suggestion\]** Monorepo tool: Melos, to run analyze/test across
  packages.

## Claude Code working model

Claude Code has no GitHub access (company policy). One orchestrator
session builds a local git repository in batches, using subagents for
separate tasks. You move each batch to GitHub manually. The full rules
are in the repo's CLAUDE.md.

**CLAUDE.md must state (key rules)**

- Read docs/ and the relevant ADR before coding; never contradict an
  accepted ADR.

- Every UI string goes through l10n (ar + en); every screen is tested in
  RTL and LTR.

- Colours, spacing and fonts only from design_system tokens; no hex in
  app code.

- Game engines are data-driven: new exercises = new JSON config, not new
  code.

- No leaderboards, no punishment, no ads, no child data in logs (brief
  sections 11 and 13).

- Game results are never presented as a diagnosis (brief section 9).

- Each PR: tests + updated docs + short summary of what changed.

**Per-issue loop**

1.  The orchestrator reads DECISIONS.md and BACKLOG.md, then proposes
    the batch scope (3–8 items) for your OK.

2.  Subagents work in parallel only on separate folders, with at most 3
    running at once.

3.  The orchestrator integrates the work, runs checks where the Flutter
    SDK is available, and updates PLAN, TIMELINE, BACKLOG and CHANGELOG.

4.  It packages out/batch-NN/: a zip of changed files, a full-repo zip
    with .git, and a BATCH-NN.md report.

5.  You upload to GitHub, CI runs there, and you approve the next batch.

Tracking files in docs/project/: PLAN.md, TIMELINE.md, BACKLOG.md
(GitHub-ready issues), DECISIONS.md (only you mark a decision as
decided) and CHANGELOG.md.

## Phases and milestones

Each phase is one GitHub milestone (M0–M5) and ends at a gate you sign
off. The MVP is complete at the end of Phase 4.

<img src="./media/image1.png" style="width:6in;height:6.05357in"
alt="Roadmap · 6 phases, 5 gates" />

Roadmap · 6 phases, 5 gates

Durations are not set yet: they depend on team size (D5) and backend
choice (D1). At the start of each phase, Claude Code breaks the
milestone into issues for your approval.

## MVP scope

**\[Suggestion\]** The MVP proves the core loop at Benaa Center:
specialist assigns → child plays → results tracked per skill → parent
sees progress.

| In MVP                                                                                                | Later                                              |
|-------------------------------------------------------------------------------------------------------|----------------------------------------------------|
| Arabic + English, RTL/LTR, logo-based theme                                                           | Multi-center, subscriptions                        |
| Child app: avatar, daily activities, stars, low-stimulation mode                                      | Unlockable characters, collections                 |
| 5 engines: memory cards, odd one out, match identical, sort into categories, sound–picture match      | Remaining 20 engines                               |
| Specialist dashboard: child profile, goals, assign activities, per-skill results, override difficulty | Printable reports, full session management         |
| Parent app: progress overview, home activities, specialist notes                                      | In-app chat with specialists                       |
| Roles: admin, specialist, parent, child                                                               | Fine-grained permissions, audit UI                 |
| Offline play with sync                                                                                | AI: adaptive difficulty, Arabic speech recognition |
| Parental consent, encryption, role-based access                                                       | Full commercial onboarding                         |

The 5 MVP engines are my pick because they cover cognitive, visual,
auditory and language domains with simple interactions; the center's
specialists should confirm them.

## Risks

| Risk                                                              | Impact                     | Mitigation                                                                                         |
|-------------------------------------------------------------------|----------------------------|----------------------------------------------------------------------------------------------------|
| Content bottleneck (images, Egyptian Arabic audio, English audio) | Engines ready but empty    | Start content production in Phase 2; asset manifest per engine; batch issues labelled type:content |
| No specialist time for review                                     | Clinically weak activities | Name a clinical owner (D6); fixed weekly review slot                                               |
| Scope creep from 25 engines + 4 apps                              | MVP never ships            | Freeze MVP scope at end of Phase 1                                                                 |
| RTL bugs in games (drag direction, sequences)                     | Confusing for children     | Golden tests in both locales; engine contract defines reading direction                            |
| Children's data protection                                        | Legal and trust risk       | Legal check (D7), data minimisation, no analytics SDKs with child data                             |
| AI-generated code drifting from architecture                      | Hard-to-maintain codebase  | CLAUDE.md rules, ADRs, PR review on every change                                                   |

## Next steps

- [ ] Answer D1 (backend) and D5 (team) – they change the roadmap size

- [ ] Get the logo vector file (SVG/AI) to confirm the hex values

- [ ] Name the clinical owner at Benaa Center (D6)

- [ ] Create the GitHub repo benaa-kids and give Claude Code access

- [ ] Commit CLAUDE.md, issue templates, labels and milestones (Phase 0)

- [ ] First Claude Code session: draft docs/00-vision.md to
  docs/04-skill-taxonomy.md
