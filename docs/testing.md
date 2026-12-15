# Testing

There are no unit tests. Verification is one shell validator plus shellcheck, run identically locally and in CI.

## The contract

`scripts/validate-data.sh` prints only diagnostics, one per problem, and normally exits 0. Callers (`build.sh`, `validate.yml`, `build.yml`) capture output (`| tr '\0' '\n'`) and fail if non-empty. Preserve this: never add progress chatter to stdout, or every caller breaks. (`count-localisations.sh` routes per-game lines to stderr for the same reason.)

## What validation checks (grouped)

Implemented in `validate-data.sh` plus `scripts/common/games/{civ5,eu5,hoi4,ir,vic3}.sh` and `scripts/common/{parser,name_normalisation}.sh`:

- Duplicate `Id` (both catalogues) and duplicate `GeoNamesId`/`PleiadesId`/`WikidataId`.
- Referential integrity: referenced languages, fallback languages/locations; unlinked languages/locations with no `GameId`.
- Link correctness per game: missing/surplus `LocationEntity/GameId` vs `vanilla/` snapshots (CK landed titles incl. `_color` and excluded prefixes `d_laamp_`, `d_cd_`, `d_et_`, `k_minister_`, `k_mm_`, `d_siro_map_`, `d_map_`, `c_nf_`, `d_nf_` skipped; IR/HOI4 surplus-only — missing checks are commented out), missing/surplus language links (CK cultures via `name_list=`, Vic3 cultures, HOI4 countries, IR cultures), EU5 areas/provinces/languages/parentage, Civ5 city names/civilisations.
- Diagnostics are enriched: missing CK titles report whether a matching location/unused location/default name/`Name` value exists elsewhere, using O(1) associative maps keyed by normalised IDs.

Game sections sourced at top: civ5, eu5, hoi4, ir, vic3 (no CK helper file; CK checks live in `validate-data.sh`).

## CI

- `validate.yml`: `data` job installs `xmlstarlet`, fails on non-empty output; `scripts` job runs `shellcheck **/*.sh --severity error` (globstar+nullglob).
- `build.yml`: inline validation (no xmlstarlet install — latent gap), builder download, full build with `--skip-validation --skip-updates`; output discarded.

## Gaps

No builder tests (external), no schema validation, no fixture-based tests, commented-out IR/HOI4 missing-link checks, store workflows exercised only on tags/manual dispatch. A local full build (`--skip-validation --skip-updates`) is the end-to-end smoke test that the builder accepts current data.
