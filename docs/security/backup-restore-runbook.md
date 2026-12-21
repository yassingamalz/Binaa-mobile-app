# Backup and restore runbook

Status: **draft [Assumption – pending D7]**. No Supabase project exists yet; hosting provider, region and plan depend on the legal check (D7, NFR-PRIV-08). Covers NFR-REL-02, NFR-REL-03, NFR-SEC-08, NFR-PRIV-07.

## 1. What the provider gives (per plan) – [Unverified]

To be checked on the provider's documentation and the chosen plan before the pilot:

| Feature | Expected | Status |
| --- | --- | --- |
| Daily automatic database backups | On paid plans, kept for a number of days that depends on the plan | [Unverified] |
| Point-in-time recovery (PITR) | Paid add-on, restore to a chosen second within the retention window | [Unverified] |
| Storage (bucket objects) in provider backups | Database backups may not include storage objects | [Unverified] |
| Encryption at rest of database and backups | Provider-level | [Unverified] (NFR-SEC-08) |
| Backup region | Same region as the project | [Unverified – pending D7] |
| Self-hosted Supabase (if D7 requires hosting in Egypt) | No provider backups; our own backups below are the only ones | [Assumption – pending D7] |

## 2. Our own logical backup (in addition to the provider's)

**What:** `pg_dump` of the schemas `public`, `private` and `auth`, plus a copy of the storage buckets `consent-texts` and `exports` (and `content-media`/`content-drafts`, which can also be rebuilt from the repo).

**Credentials:** the service connection string comes from a secret store (password manager or CI secret, e.g. environment variable `BENAA_BACKUP_DB_URL`); it is **never** written into the repo, scripts or logs.

**Commands (outline):**

```bash
# Database (custom format, compressed)
pg_dump "$BENAA_BACKUP_DB_URL" --format=custom --no-owner \
  --schema=public --schema=private --schema=auth \
  --file="benaa-$(date -u +%Y%m%dT%H%MZ).dump"

# Encrypt before it leaves the machine (age or gpg with the backup public key)
age -r "$BENAA_BACKUP_AGE_RECIPIENT" -o "benaa-<timestamp>.dump.age" "benaa-<timestamp>.dump"
shred -u "benaa-<timestamp>.dump"

# Storage: copy bucket objects with the provider's S3-compatible API or CLI [Unverified – tool],
# then encrypt the archive the same way.
```

**Where to keep it:** encrypted, in a location allowed by D7 (same country/region rules as the primary data) [Assumption – pending D7]; the decryption key kept separately from the backups (password manager of the maintainer and one sealed copy at the center) [Suggestion].

**Schedule [Suggestion]:** daily database dump; weekly storage copy; plus a dump before every production migration.

**Retention [Suggestion – to align with D7 retention]:** 7 daily + 4 weekly + 3 monthly. Deleted child data disappears from backups when the last backup holding it expires (NFR-PRIV-07); this period must be stated in the privacy policy.

## 3. Restore test procedure

Run before the pilot and then every [3 months – Suggestion], and after any change of plan or region.

1. Pick the backup to test (provider backup or own dump); note its timestamp (this sets the measured RPO).
2. Start the clock (RTO measurement).
3. Create a **fresh target**: a new empty Supabase project in the allowed region, or a local Postgres with the Supabase stubs (`backend/supabase/tests/stubs/`). Never restore over production for a test.
4. Restore: provider restore into the new project, or decrypt and run `pg_restore --no-owner --dbname "$TARGET_DB_URL" benaa-<timestamp>.dump`. Copy storage objects back into the buckets.
5. Run the SQL test suite against the restored database:
   `BENAA_TEST_EXISTING=1 PGDATABASE=<db> bash backend/supabase/tests/run_local.sh`
   (the tests use fictional fixtures; on a copy with real data run only the structural/RLS tests that do not insert, or use a copy of the fictional staging dataset [Suggestion]).
6. Spot checks: row counts of `children`, `result_events`, `consent_records`, `audit_log` match the source at backup time; latest `audit_log` row time; one `consent_texts` file hash matches `body_sha256`; sign in as a fictional test admin on the restored project and open a fictional child.
7. Stop the clock; record RTO and RPO in the log below.
8. Delete the test target (and any decrypted file) and record that it was deleted.

## 4. Restore-test log

| Date | Backup source and timestamp | Target | Tests result | Spot checks | RPO measured | RTO measured | Done by | Target deleted |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| | | | | | | | | |

## 5. Recovery objectives – to agree with the user and center

| Objective | Proposal [Suggestion] |
| --- | --- |
| RPO (maximum data loss) | 24 hours (daily backup). Child devices keep unsent results in their offline queue, so recent play is often resent after a restore. |
| RTO (maximum downtime) | 1 working day; business-hours support only, one maintainer (D5, NFR-REL-03). Play of cached activities continues during an outage (NFR-REL-01). |

**Needs user decision.**

## 6. Blocked until D7

- choice of provider, region and plan, hence which provider features exist;
- where encrypted backups may be stored and for how long;
- first restore drill (needs a project);
- backup retention to be written into the privacy policy.
