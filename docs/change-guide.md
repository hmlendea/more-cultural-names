# Change guide

## Add or correct a name

1. Find/create the `LocationEntity` in `locations.xml`; add `<Name language="CanonicalLanguageId" value="…"/>` (prefer existing language IDs — see `get-unlinked-languages.sh` output for candidates).
2. Ensure the `GameId[@game]` for each targeted edition exists; the trailing comment should carry the upstream default name.
3. Validate; resolve every diagnostic (missing/surplus/duplicate/fallback).
4. Smoke-build: `bash scripts/build.sh --skip-validation --skip-updates` (bump patch or delete `out/<GAME>` if the edition is checksum-skipped).

For a wholly new location, generate a draft with `scripts/gather-names.sh` (see [flows/gather-names.md](./flows/gather-names.md)), review it, then paste into `locations.xml` — the script only prints XML.

## Add a language

Add `Language` (`Id`, optional `Code iso-639-3`, `GameIds`, ordered `FallbackLanguages`) to `languages.xml`; move it out of `unused-data/languages.xml` if present there. Fallback targets must exist. Validate.

## New edition

Follow root `ARCHITECTURE.md` "Adding a Supported Edition", concretely: `paths.sh` (install/workshop dirs + snapshot var), `update-vanilla-files.sh` (snapshot generation), `build.sh` (`build-edition` call with correct `--landed-titles*`/`--dep` args), `extras/<GAME>/` (at least `thumbnail.png` for Steam), validation coverage in `validate-data.sh`/`common/games/`, then Nexus matrix (+ Steam matrix if distributed there). Verify counts: 26 build / 25 Nexus / 21 Steam at review.

## New/revised game family or upstream version

Add/extend helpers under `scripts/common/games/` (or `scripts/update-location-links/` for link refresh), call from `validate-data.sh` in the matching branch, refresh snapshots, keep the empty-output contract, and confirm `shellcheck --severity error` passes.

## Bulk conversions

- Landed-titles → XML names: `scripts/prepare-landed-titles.sh <file> <GAME>` rewrites the file in place (charset conversion, `cultural_names` removal — plus `cn_` lines for CK3/CK3IBL — culture→language merging/deduplication). Review the diff before committing.
- One-off name fixes: `scripts/fixes/fix-gmh-names.sh` pattern (sed rewrites against `locations.xml`) — treat as destructive, diff-reviewed edits only.

## Documentation

Update affected `docs/` files and root docs together; see [documentation-maintenance.md](./documentation-maintenance.md).
