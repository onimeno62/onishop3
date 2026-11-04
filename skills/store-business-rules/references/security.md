# Security and privacy checklist

Source: design sections 20, 21, 22, 23, 24. This list is the project's own checklist;
extend it with the official Flutter and Dart skills' guidance when relevant.

## Data at rest
- The local SQLite database must be encrypted at rest (D-109).
- Store the database encryption key in the operating system's secure storage. Never store secrets, keys or tokens in the repo, source code, plain-text settings or logs.
- Design and test key creation, recovery, rotation and the unavailable-key scenario before implementation; avoid a design that can silently make the store's data unrecoverable.
- No personal data in logs or crash reports: no phone numbers, names or amounts.

## Backup and restore
- Manual backup file in stage 1; scheduled backups and an explicit backup-file encryption policy are separate decisions for stage 2. Database encryption (D-109) does not by itself guarantee that exported backup files are encrypted.
- **Restore replaces current data**, so always create a safety backup of the current data first and require explicit confirmation.
- Validate a backup file (format, version) before restoring; refuse unknown or corrupted files with a clear message.
- Exports (Excel, CSV, PDF) can contain sensitive data: warn before sharing.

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
