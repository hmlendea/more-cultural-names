# Behaviour: edit and validate data

Contributor loop (from repository root):

1. Edit `languages.xml`/`locations.xml` (schema/invariants: [data-model.md](../data-model.md)). Use `get-unlinked-languages.sh` to discover culture IDs that exist in games but not yet in `languages.xml`, and `gather-names.sh`/`prepare-landed-titles.sh` to draft names.
2. Run `bash scripts/validate-data.sh | tr '\0' '\n'`. No output = the data is link-consistent for every checked game that has local/snapshot data. Each line names the game, the missing/surplus ID, and often where a matching record already exists (active, unused, default-name comment, or another name value) — follow that hint instead of duplicating records.
3. Optionally refresh snapshots first (`update-vanilla-files.sh`) if upstream game/mod updates are suspected; review `git diff vanilla/`.
4. Smoke-build one/all editions and inspect `out/` before proposing changes.

Edge behaviours: checks for games without local installs silently skip (false confidence); IR/HOI4 missing-location diagnostics are disabled (surplus only); duplicate external IDs and dangling fallbacks are hard diagnostics. See [flows/validation.md](../flows/validation.md) and [troubleshooting.md](../troubleshooting.md).
