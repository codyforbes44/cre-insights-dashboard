# Data recovery restore runbook

Use this runbook to restore the previous backend's records, accounts, and uploaded files into the recovered Cloud backend without exposing private files.

## Required source exports

- **Database export:** preferably the complete database export from the former backend. A complete export includes authentication accounts and encrypted password hashes. Per-table CSV files are also usable when a complete export is unavailable.
- **Storage archive:** a separate export containing the original bucket names and object paths. Database exports and snapshots do not contain stored files.
- **Optional account mapping:** only needed when the account export is separate from the database export.

Do not place exports in the frontend source tree or a publicly served directory. Keep temporary recovery artifacts under a `recovery/` path; the asset proxy rejects those paths even when they are stored in an otherwise supported branding bucket.

## Preflight validation

1. Inspect archives in a temporary workspace without executing their contents.
2. Reject unsafe storage paths: absolute paths, `..` segments, and paths outside their declared bucket.
3. Inventory tables, rows, accounts, buckets, files, and total bytes.
4. Compare exported columns and types with the recovered schema; do not restore an old schema over the recovered schema.
5. Detect duplicate primary keys and references to missing parent records before writing.
6. Export the current database before any operation that could overwrite existing rows.
7. Produce a dry-run report with inserts, updates, skips, and failures. Do not write until the report is reviewed.

## Restore order

1. Authentication users and identities, preserving original user IDs and password hashes when the source export supports them.
2. Organizations and other root configuration records.
3. Profiles, roles, recruiter assignments, and client assignments.
4. Clients, categories, platforms, and job listings.
5. Applications and candidate records.
6. Dependent records such as calls, conversations, scheduling, screening, analytics, and audit data.
7. Storage objects, preserving their original bucket and object path.

Use small, bounded batches and record the source row or file associated with every failure. Do not silently discard malformed rows.

## Prevent historical side effects

A historical import must not behave like a new applicant or a newly published job. Before importing, identify and temporarily suppress application screening calls, outbound webhooks, notification emails, analytics duplication, and Google indexing triggers. Re-enable every trigger immediately after the import and verify that none remains disabled.

## Private-file rules

- Keep `application-documents`, `organization-logos`, `client-logos`, and `page-assets` private at the bucket level.
- Never add `application-documents` or another private upload bucket to the `public-asset` allowlist.
- Only intended branding and marketing files may be delivered through `public-asset`; that function currently allows only `organization-logos`, `client-logos`, and `page-assets`.
- Keep applicant documents on authenticated, authorized delivery paths.
- Preserve original object paths so application-document authorization continues to match application and organization ownership.
- Do not make a bucket public to fix an image URL. Update delivery code or use the existing guarded asset proxy instead.

## Post-restore verification

- Compare source and destination row counts per restored table and investigate every difference.
- Confirm preserved user IDs, roles, profile links, and application ownership.
- Test a restored account sign-in without logging or exposing credentials.
- Confirm anonymous requests cannot download applicant documents.
- Confirm an authorized user can download only permitted documents.
- Confirm intended logos and page assets still render through the guarded asset proxy.
- Confirm no historical import generated new calls, emails, webhooks, or indexing submissions.
