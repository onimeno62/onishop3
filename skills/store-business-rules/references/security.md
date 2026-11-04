# Security and privacy checklist

Source: design sections 20, 21, 22, 23, 24. This list is the project's own checklist;
extend it with the official Flutter and Dart skills' guidance when relevant.

## Data at rest
- The local SQLite database must be encrypted at rest (D-109).
- Store the database encryption key in the operating system's secure storage. Never store secrets, keys or tokens in the repo, source code, plain-text settings or logs.
- Design and test key creation, recovery, rotation and the unavailable-key scenario before implementation; avoid a design that can silently make the store's data unrecoverable.
- No personal data in logs or crash reports: no phone numbers, names or amounts.

## Backup and restore
- Stage 1 includes a manual backup file. Scheduled backups, cloud destinations and richer restore workflows are later-stage capabilities (D-022 to D-025).
- Backup files require their own encryption/password and recovery policy, to be specified before Stage 1 backup implementation. D-023 requires encryption/password support; D-109 makes clear that this is independent of local SQLite encryption. Never assume that copying an encrypted database file automatically protects an exported archive, and do not ship Stage 1 backup as an unencrypted copy of the live database.
- Cloud backup destinations (such as Drive, OneDrive, Dropbox or WebDAV) are optional and require explicit user authorization. Keep the backup layer independent of any one provider; protect and revoke provider credentials securely.
- Before restore, validate file completeness, format, app/schema version, decryption and relational/financial/stock integrity. Test in a temporary environment, preserve current data until validation succeeds, create an emergency backup, then replace atomically. A failed or interrupted restore must leave the previous data intact (D-025).
- **Restore replaces current data**, so always create a safety backup of the current data first and require explicit confirmation.
- Validate a backup file (format, version) before restoring; refuse unknown or corrupted files with a clear message.
- Exports (XLSX, CSV, JSON, PDF and data/image archives) can contain sensitive data: warn before sharing. Data export is not a full backup and must not be presented as a restorable backup (D-024).

## Audit, roles and sensitive operations
- Record important changes with before/after values, actor, timestamp and reason where required; avoid logging every UI interaction (D-026).
- The initial release is single-user. Future roles, branch-scoped permissions and approval limits must be explicit; do not treat hidden UI controls as authorization (D-021, D-064, D-065).
- Access to purchase cost, cost of goods sold, margins and profit reports must be permission-controlled when multi-user roles are introduced. Enforce permissions in business logic/data access and consistently across search, reports, exports, notifications and assistant responses; hiding a field is not sufficient (D-071).
- An assistant may read or act only through the same authorized application services available to the current user. It must not access the database directly or bypass business rules. Any operation that changes data or has financial/stock impact requires explicit user confirmation after showing the affected records, amounts and consequences; log the request, approval, execution and result (D-051).

## App lock and sensitive operations
- App lock with password or fingerprint, auto-lock after N minutes (setting).
- Optional extra password for sensitive operations: cancel invoice, change purchase price, stock adjustment.
- Privacy mode hides amounts on the home page.
- Failed attempts must not leak whether the password was close.

## Permissions
- Ask only when needed, at the moment of use: contacts only when the owner taps "from phone contacts", camera only for barcode scan, storage only for backup and export.
- Contacts: copy only the contact the owner selected; never read or store the others.
- If a permission is denied, the manual path must still work.

## Customer phone numbers
- Stored locally only, in a list separate from persons, with an optional advertising-consent flag (off by default).
- Included in backups. Apply the backup file's own encryption policy; do not assume database encryption automatically protects exported backup files. The owner can delete any number.
- Advertising messages only to contacts who consented. Rules and operator limits for bulk SMS must be checked before release.

## Skills and dependencies
- Pin dependency versions; review new packages before adding (maintenance, license, permissions).
- Skills are executable instructions: read before enabling, record source and version, no telemetry, no unreviewed scripts.
- Never evaluate user input as code. The pricing-formula evaluator is a custom safe parser.

## Before every release
Run analyzer and tests; scan the repo for secrets; check permissions in the manifest; test restore on a clean install; test with the app lock on.
