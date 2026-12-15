# Component: shell automation

**Purpose:** orchestration (build), validation, snapshot refresh, reporting — everything filesystem-shaped. **Boundary:** never transforms canonical XML into game formats (builder) and never publishes to stores (workflows).

| File | Role |
|---|---|
| `scripts/build.sh` | Composition root: version/checksum, optional refresh+validate, 26× `build-edition`, zip, counts |
| `scripts/validate-data.sh` | Validation root: builds O(1) normalised-ID maps (`LOC_MAP`, `UNUSED_LOC_MAP`, `CK_ID_MAP`, `VAL_NAME_MAP`, `DEF_NAME_MAP`), runs CK missing/surplus + duplicate + reference checks, dispatches per-game helpers |
| `scripts/common/paths.sh` | Single source of path variables; `REPO_DIR=$(pwd)`; Steam/workshop/local-mod probing per edition |
| `scripts/common/name_normalisation.sh` | `nameToLocationId` (transliteration via iconv, æ→ae, ČčŠšŽž→+h, directional-word rewriting) and `locationIdToSearcheableId` (strip `^[hekdcb]_`, separators, settlement suffixes) — the join logic between display names and canonical IDs |
| `scripts/common/parser.sh` | `getVanillaIrLocationName` (last `PROV<id>:` match), Vic3 hub-name loading (`loadVanillaVic3HubNames`, first-definition-wins cache) and lookup with vanilla fallback |
| `scripts/common/utils.sh` | `get_variable` indirect expansion helper |
| `scripts/update-vanilla-files.sh` · `update-builder.sh` | Snapshot and builder-cache refresh (see reference files) |
| `scripts/count-localisations.sh` · `get-unlinked-languages.sh` · `get-uniq-characters.sh` | Read-only reporting |
| `scripts/gather-names.sh` · `prepare-landed-titles.sh` | Editorial input generators |
| `scripts/fixes/fix-gmh-names.sh` | Destructive one-off name fixes |

Conventions: functions are `snake_case`/`kebab-case` mixed per script (e.g. `build-edition`, `checkForMissingCkLocationLinks`, `get_game_locations_count`); scripts source `paths.sh` relatively, hence the repository-root requirement. Only `gather-names.sh` uses `set -euo pipefail`. CI gate: `shellcheck --severity error`.
