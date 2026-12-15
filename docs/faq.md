# Frequently asked questions

**Is this a program that runs in-game?**
No. It produces static mod files; the game loads them and does all name selection. Nothing here runs at game runtime.

**Can I add/remove the mod mid-save?**
Yes — declared save-game compatible in `README.md`; it only changes localisation/display data.

**Why does validation-failure print lines but exit 0?**
By design: callers treat non-empty stdout as failure. See [testing.md](./testing.md).

**Why did my `extras/` change not appear in the zip?**
Extras and scripts are not in the checksum. Bump the patch argument or delete `out/<GAME>` ([troubleshooting.md](./troubleshooting.md)).

**Why does CI build not upload anything?**
`build.yml` discards output and no workflow creates the GitHub Release. Release creation is external/manual, then store workflows publish from it.

**Do I need the games installed to validate/build?**
Validation uses tracked `vanilla/` snapshots, so no — but several checks silently skip without local installs, and snapshot refresh strictly needs them.

**What is `unused-data/`?**
Reviewed-but-unlinked languages/locations kept for future linking and better diagnostics; excluded from builds.

**Why so many CK3 editions?**
Each companion mod changes landed titles/cultures, so each needs its own edition (own landed-titles snapshot, mod ID, store entry).

**Where is name-fallback logic?**
In the external builder, not this repo. This repo supplies `FallbackLanguages`/`FallbackLocations` and validates that targets exist.

**How do I report a wrong name?**
Open an issue on GitHub or comment on the store page; contributors fix `locations.xml` (see [change-guide.md](./change-guide.md)).
