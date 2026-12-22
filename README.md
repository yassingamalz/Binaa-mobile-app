# Binaa – بناء

Bilingual (Arabic RTL default + English LTR) Flutter platform for Binaa Center: children, specialists and parents around individual development plans.

- Rules for Claude Code: [`CLAUDE.md`](CLAUDE.md)
- Release builds and checklist: [`docs/release.md`](docs/release.md)
- Center brief: [`docs/brief-center.md`](docs/brief-center.md) · Project plan: [`docs/brief.md`](docs/brief.md)
- Tracking: [`docs/project/`](docs/project/) (plan, timeline, backlog, decisions, changelog, asset requests, [lessons learned](docs/project/LESSONS_LEARNED.md))

## Structure

| Path | Content |
| --- | --- |
| `apps/binaa_app/` | The single Binaa mobile/tablet app (D10), modular; first module: تنمية المهارات / Skill Building (D9) |
| `apps/dashboard/` | Specialist and admin dashboard (web, per D2) |
| `packages/` | Shared Dart packages: design system, l10n, models, game engine, engines, data |
| `backend/` | Backend (per D1, open) |
| `content/` | Activity JSON configs and asset manifests, per locale |
| `design/` | Visual references and asset style guide |
| `assets/` | Brand, images, illustrations, icons |
| `docs/` | Discovery documents, ADRs (`docs/decisions/`), tracking (`docs/project/`) |

Status: Phase 0 – no application code yet.
