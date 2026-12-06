# 19 – Scalability and commercialization strategy

- Backlog: BK-028 · Phase 1 · Batch 05
- Status: Draft for user review
- Date: 2026-12-06
- Depends on: BK-021 (architecture), D7 (hosting and data protection – **Open**), D20 (center operations after the pilot), D21 (bundle ID – Open), D30 (store category – Open)
- Sources: `docs/brief-center.md` (B§2 "scalable and available to other rehabilitation centers", B§7 multi-center and subscription management "in future versions", B§14 multi-tenant), `docs/brief.md` (MVP "Later: multi-center, subscriptions"), `docs/01-market-analysis.md` (MKT), `docs/08-functional-requirements.md` (FR-AD-07), `docs/09-non-functional-requirements.md` (NFR), `docs/11-database-model.md` (DB§14 multi-tenant readiness), `docs/12-architecture.md` (ARCH), web pages listed in section 9.

Labels (CLAUDE.md §10): **[Suggestion]** = Claude's proposal · **[Unverified]** = fact not confirmed · **[Assumption – pending Dx]** = depends on an open decision. Market facts carry a source link or [Unverified].

---

## 1. Position

- The MVP serves **one center** (Benaa Center). Multi-center use and subscriptions are explicitly later (B§7, brief.md MVP table, FR-AD-07).
- The data model already keeps a **center boundary** so a second center does not need a redesign (DB§14, NFR-SEC-04).
- Nothing in this document is a commitment to sell the product. It describes what must be true before other centers can use it, and options for later.
- **Main limit today is people, not technology:** one builder (D5) and one clinical owner (D6, open). Every growth step below is checked against that.

---

## 2. Multi-center / multi-tenant path (based on `center_id`)

### 2.1 What exists in the model (DB§14)

- `centers` is the tenant root; `center_id not null` on every tenant table; composite foreign keys `(center_id, child_id)` stop cross-center links even for the service role.
- Access helpers check the center through `memberships` (`has_role(center_id, …)`); a user can already hold memberships in two centers.
- Global tables (taxonomy, engines, reward definitions) have no `center_id`; content and consent texts are global (`center_id is null`) in the MVP and can become center-specific without schema change.
- Indexes start with `center_id` or `child_id`.
- Not built: center switcher UI, cross-center staff, subscriptions, per-center branding (FR-AD-07).

### 2.2 Stages [Suggestion]

| Stage | Trigger | What is added | Effort drivers |
| --- | --- | --- | --- |
| **S0 – MVP / pilot** | Now | One `centers` row; all checks already per center | – |
| **S1 – Second center, same project** | After a successful pilot and D7 allows it | Center onboarding function (create center, settings, first admin invitation); per-center consent texts; RLS tests with two centers (`docs/16-testing-strategy.md` §3.6); support process | Mostly operations and legal, little code |
| **S2 – Several centers** | 3+ centers [Suggestion] | Center switcher for staff with several memberships; super-admin (platform operator) role with **no** clinical access by default; center-specific content (`center_id` on activities); usage reporting per center; billing records (if S4) | New role and screens; audit of platform-operator actions |
| **S3 – Separate deployments** | D7 or a center's own law requires data in a specific place, or a center wants its own instance | One Supabase project per center or per country, same code and migrations; content library published to each project; deployment automation | Operations: N databases to migrate, back up and monitor |
| **S4 – Commercial** | Decision by the center | Subscription records, invoices (D20 puts finance after the pilot), contracts, SLA | Business and legal more than code |

Hybrid [Suggestion]: shared project per country/region for small centers (S1/S2), dedicated project for a center that needs it (S3). The app chooses the backend at login by center or invitation code [Suggestion – design later].

### 2.3 Things to decide before S1 [Suggestion]

- **Content ownership:** the global library stays owned by Benaa Center; other centers use it under licence and may add their own (center-specific) content, which only they see.
- **Clinical review per center:** a center's own content needs its own clinical approver (`docs/18-specialist-review.md`); global content keeps Benaa's approval.
- **Locale and dialect:** the schema allows only `ar` and `en` (`check (locale in ('ar','en'))`, DB§11.4). A center in another Arab country may need its own dialect audio (MKT§2a, A2 lists dialects as a feature). Moving to locale codes such as `ar-EG` would be a schema and content change; it is cheaper to decide before the library grows [Suggestion].
- **Platform operator access:** who at Benaa (or a future company) may see which data of another center; default none, audited.

---

## 3. Onboarding a new center [Suggestion]

| Step | Owner | Notes |
| --- | --- | --- |
| 1. Legal | Center + Benaa + legal consultant | Data processing agreement; controller/processor roles; local data protection licence or registration as required (NFR-PRIV-09) [Assumption – pending D7] |
| 2. Hosting choice | Platform operator | Shared project or dedicated (2.2); region per D7 |
| 3. Create center | Platform operator | `centers`, `center_settings` (locale, numeral style D16, thresholds) through an audited function |
| 4. First admin | Platform operator | Invitation (DB `invitations`); the center admin invites its specialists and families |
| 5. Consent texts | Center + consultant | Per-center consent versions (DB§16) in Arabic and English |
| 6. Content | Center clinical lead | Access to global library; local review of anything the center adds |
| 7. Devices | Center | Center tablets set up for shared use (D11 PIN), install via the chosen distribution channel (D30) |
| 8. Training | Benaa | Short guides for specialists and parents (Arabic first); the "practice data, not a diagnosis" message (NFR-SAFE-05) |
| 9. Go-live check | Both | Checklist: consent recorded for every child before play, RLS two-center test passed, backups and support contact agreed |
| 10. Support | Benaa | Channel, hours and response times agreed (NFR-REL-03: business hours, no 24/7 while one person runs it) |

No import of existing child records from other systems in the first version [Suggestion]; children are added through the normal flow with consent.

---

## 4. White-label considerations

| Option | Description | Pro | Con |
| --- | --- | --- | --- |
| **A – One Benaa app, center branding inside** [Suggestion] | Same store app; after login the center's name and logo appear in the parent and staff areas; child mode keeps the Benaa look | One build, one store listing, one review process; tokens already central (`packages/design_system`) | Centers do not get "their own app" |
| B – Themed app per center | Separate builds with own name, icon, palette and bundle ID (D21) | Strong center identity | N store listings, N reviews and releases for one person (D5); Apple 4.3(a): "Don't create multiple Bundle IDs of the same app" and 4.2.6: "Apps created from a commercialized template or app generation service will be rejected unless they are submitted directly by the provider of the app's content" ([App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), read 2026-12-06). How these apply to per-center builds would need checking **[Unverified]** |
| C – Center-owned listing | Each center publishes the app under its own developer account | Center controls distribution | Same as B, plus code licensing and update coordination |

Design rules that keep options open [Suggestion]:
- Center logo and display name are data (`center_settings`), never compiled in.
- Palette overrides, if ever offered, change only tokens and are checked for contrast (NFR-A11Y-04); child-mode calm and low-stimulation rules stay fixed.
- The product name "Benaa – بناء" (D9) and the Benaa Center logo belong to Benaa Center; any use by other centers needs a brand agreement.

---

## 5. Subscription and business models (future)

### 5.1 Market context (from MKT, prices as shown on 2026-12-06; not a pricing proposal)

| Product | Model seen | Source |
| --- | --- | --- |
| Otsimo – School and Classroom | USD 249.99 | [App Store](https://apps.apple.com/us/app/id1475410615) |
| MITA for Therapists | USD 200.00 (in-app item) | [App Store](https://apps.apple.com/us/app/id1020290425) |
| TallyFlex (ABA data collection) | Free plan; "Solo" USD 27.99/month or USD 279.99/year | [App Store](https://apps.apple.com/py/app/tallyflex-aba-data-collection/id1531412972) |
| Maharat Tifl (Arabic, consumer) | Monthly USD 8.99; yearly USD 89.99 | [App Store](https://apps.apple.com/us/app/id6467820570) |
| Constant Therapy Clinician | Free for personal clinician use; enterprise price not stated | [App Store](https://apps.apple.com/us/app/id1472010034) |
| Qader, Abjadiyat (Arabic) | Free | [Qader](https://apps.apple.com/us/app/-/id6754173193), [Abjadiyat](https://apps.apple.com/us/app/id1235509585) |

These are US or other storefront prices and say nothing about what Egyptian centers would pay. **No market size, willingness-to-pay or number of centers in Egypt was researched** [Unverified]; this must be studied before any business plan.

### 5.2 Options [Suggestion]

| Model | Who pays | Fits Benaa because | Watch out |
| --- | --- | --- | --- |
| **Center licence (B2B)** per center per year, tiers by active children or specialist seats | Center | Benaa's value is the specialist link, not games alone (MKT§6 risk 3); centers already pay for tools (MKT C1, C4) | Needs contracts, support, invoicing (after pilot, D20) |
| Per active child per month | Center (may pass to families) | Scales with use | Must never push play time (B§11, NFR-SAFE-04); "active" defined by plan, not minutes |
| Content library licence | Center | Reuses the reviewed library | Library quality and reviews are the asset |
| Family subscription (B2C) | Parent | – | Purchases in a kids app must sit behind a parental gate and follow store kids rules (Apple 1.3; Google Play Families, MKT§5); conflicts with the center-led model; **not recommended** for now |
| Grants / sponsored access for families | Donor, NGO, program | Families who cannot pay | Sources and conditions **[Unverified]** |

Constraints for any model: no ads (B§13); no data sales; no in-app purchases in child mode (NFR-SAFE-07); marketing never claims therapy or diagnosis (NFR-SAFE-05, MKT§6 risk 1). Claims of clinical effect could raise medical-device questions in some markets **[Unverified]**.

Payment collection in Egypt (local gateways, invoicing rules, taxes) is not researched **[Unverified]**.

---

## 6. Data residency (D7)

[Assumption – pending D7] Everything in this section waits for the legal check.

**What is known (with sources in MKT§5):** under Egypt PDPL 151/2020 children's data is sensitive and needs guardian consent; per CMS, the Executive Regulations require licences for controllers/processors and a licence or permit for cross-border transfers, including to cloud environments outside Egypt ([CMS, 2026-01-13](https://cms.law/en/are/legal-updates/egypt-s-pdpl-executive-regulations-issued-one-year-compliance-countdown-begins)).

**Supabase regions (read 2026-12-06, [Supabase regions](https://supabase.com/docs/guides/platform/regions)):** the list includes regions in the Americas, Europe (e.g. Frankfurt `eu-central-1`, Ireland, London, Paris, Zurich, Stockholm) and Asia-Pacific; the page lists **no region in Egypt, Africa or the Middle East**.

| Option | Description | Consequence |
| --- | --- | --- |
| A – Supabase cloud, region outside Egypt (e.g. EU) | Managed platform | Cross-border transfer licence/permit needed per CMS [Unverified until legal check]; least operations work |
| B – Self-hosted Supabase in Egypt | Supabase documents self-hosting with Docker ([self-hosting](https://supabase.com/docs/guides/self-hosting), read 2026-12-06) | The page states that self-hosting runs as a single project and that managed backups and point-in-time recovery, branching and advanced metrics are not available; local hosting providers and their certifications **[Unverified]**; much more operations work for one person (D5) |
| C – Per-country deployments (S3) | One project per country for later centers abroad | Each country's data protection law must be checked separately **[Unverified]**; GDPR where EU residents are involved (B§13) |

[Suggestion] Decide D7 for Benaa first (pilot), then treat other countries case by case. Keep the code deployment-neutral (no region-specific features), so A → B or B → A stays a migration, not a rewrite.

---

## 7. Technical scaling

### 7.1 Supabase plan limits (source: [Supabase pricing](https://supabase.com/pricing), read 2026-12-06 via a page summary; re-check before any decision)

| Plan | Price | Database | File storage | Egress | Backups / PITR | Log retention | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Free | USD 0 | 500 MB | 1 GB | 5 GB | No automatic backups | 1 day | Paused after 1 week of inactivity – **not suitable for a pilot with real data** [Suggestion] |
| Pro | from USD 25/month | 8 GB disk per project | 100 GB | 250 GB | 7-day backups; PITR paid add-on | 7 days | – |
| Team | from USD 599/month | 8 GB disk per project | 100 GB | 250 GB | 14-day backups; PITR add-on | 28 days | SOC 2 included (per page) |
| Enterprise | Custom | Custom | Custom | Custom | Custom | 90 days | – |

Usage above the included amounts, compute sizes, connection limits, rate limits of the Data API and Edge Functions, and regional price differences were **not checked** **[Unverified]**.

### 7.2 Load estimate (illustrative) [Suggestion]

Formula: events per year = children × play days per year × activities per day × trials per activity.

| Scenario | Children | Assumption | Trial events / year |
| --- | --- | --- | --- |
| Pilot (one center) | 50 | 150 play days × 2 activities × 10 trials | 150,000 |
| 5 centers | 500 | same | 1,500,000 |
| 20 centers | 2,000 | same | 6,000,000 |

The child counts and play patterns are placeholders, not forecasts. Row size of `result_events` is not measured yet **[Unverified]**; storage per event must be measured on the first build before converting these counts into database size. Per-skill aggregates (`skill_summaries`) keep dashboard queries independent of raw event volume (ARCH§10).

**Media:** content is downloaded once per device and cached (NFR-OFF-01); egress grows with devices × assigned content, not with play time. The real per-activity size is measured after the first content set (`docs/17-content-production.md` §6.2).

### 7.3 Likely bottlenecks and responses [Suggestion]

| Bottleneck | Response |
| --- | --- |
| Raw events table grows | Partition or archive by time; keep aggregates; retention per D7 |
| RLS cost on large tables | Policies use indexed `center_id`/`child_id` and `(select auth.uid())` (DB§20, checked) |
| Sync bursts (all tablets reconnect after a center Wi-Fi outage) | Batched `ingest_events` RPC, idempotent, client backoff (NFR-OFF-03/04) |
| Many projects in S3 | Migrations and content publish scripted per project in CI |
| **One maintainer (D5)** | The biggest limit: automation, runbooks, a second maintainer or vendor before S2 [Suggestion] |
| **Clinical review capacity** | Per-center reviewers for local content; global library review stays with Benaa |

---

## 8. Readiness gates before offering Benaa to other centers [Suggestion]

1. Pilot at Benaa Center completed with product metrics reviewed (`docs/16-testing-strategy.md` §6) – product, not clinical, evidence.
2. D7 decided; hosting, consent texts, licences and processing records in place.
3. Security review and restore drill done (NFR-SEC-14, NFR-REL-02).
4. Two-center RLS tests green in CI.
5. Support model and maintainer backup defined.
6. Content library large enough to be useful (MKT§6 risk 8 notes competitors advertising 1,000+ items) and fully reviewed.
7. Brand, content and code licensing terms decided by the center.
8. D30 store category and distribution channel decided.

---

## 9. Sources (opened 2026-12-06)

- Supabase pricing: https://supabase.com/pricing (read through a page summary; figures to re-check)
- Supabase regions: https://supabase.com/docs/guides/platform/regions
- Supabase self-hosting: https://supabase.com/docs/guides/self-hosting
- Apple App Review Guidelines (4.2.6, 4.3): https://developer.apple.com/app-store/review/guidelines/
- CMS on Egypt PDPL Executive Regulations: https://cms.law/en/are/legal-updates/egypt-s-pdpl-executive-regulations-issued-one-year-compliance-countdown-begins
- App Store pages for prices: as linked in section 5.1 (collected in `docs/01-market-analysis.md`)

## 10. Open questions (candidate decisions)

| # | Question | Options | Recommendation |
| --- | --- | --- | --- |
| Q1 | Is commercialization a goal, or only sharing with partner centers? | A) Commercial product B) Non-profit sharing C) Decide after pilot | C [Suggestion] |
| Q2 | White-label approach | A) One app, center branding inside B) App per center | A [Suggestion] |
| Q3 | Locale codes with dialect (`ar-EG`) before the library grows? | A) Change now B) Keep `ar`/`en`, migrate later | A, before content production starts [Suggestion] |
| Q4 | Who owns the content library and code when other centers join (center, user, company)? | User / center | Legal advice [Assumption – pending D7] |
| Q5 | Shared project per country or project per center? | A) Shared B) Per center C) Hybrid | A for S1, hybrid later [Suggestion]; matches DB§21 Q9 |
| Q6 | Which Supabase plan for the pilot? | Free / Pro / Team / self-host | Not Free (pausing, no backups); choice after D7 [Suggestion] |
| Q7 | Platform-operator role with no default clinical access? | A) Yes B) Operator sees all | A [Suggestion] |

## 11. Assumptions

- [Assumption – pending D7] Region, self-hosting, cross-border transfer and per-country rules.
- [Assumption – pending D20] Billing and finance features come after the pilot.
- [Assumption – pending D30] Distribution channel and kids-store rules for other centers.
- [Assumption – pending D21] One bundle ID for all centers (option A of section 4).
- Supabase figures are as summarised from the pricing page on 2026-12-06 and may change.
