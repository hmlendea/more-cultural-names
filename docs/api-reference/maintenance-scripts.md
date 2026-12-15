# Maintenance scripts

| Script | Invocation | Behaviour / output | Caution |
|---|---|---|---|
| `scripts/update-builder.sh` | no args (by `build.sh`) | Queries latest builder release tag via GitHub API; if `.builder/version.txt` differs, deletes `.builder/`, downloads `more-cultural-names-builder_<v>_linux-x64.zip`, extracts, writes version, cleans zip | No checksum/signature verification; failed download leaves stale/missing cache |
| `scripts/count-localisations.sh` | no args (by `build.sh` end) | Per-game `<GameId>` location counts → stderr; totals (names/locations/languages incl. `unused-data/`) and coverage % (Wikidata-linked locations; names above `@@@@ BELOW TITLES NEED REVIEW` marker) → stdout | Division assumes non-zero counts |
| `scripts/get-unlinked-languages.sh` | no args | For each edition, culture/language/country IDs found in local installs but absent as `GameId[@game]` in `languages.xml` (CK2 cultures, CK3 `name_list`, EU5 languages, HOI4 countries, IR/Vic3 cultures) | Needs local installs; absent dirs yield noise/empties |
| `scripts/get-uniq-characters.sh` | no args | Unique non-ASCII characters in `Name/@value`, laid out 16-per-line | Read-only inventory for font coverage |
| `scripts/fixes/fix-gmh-names.sh` | no args | ~30 `sed -i` rewrites of `German_Middle_High` values directly in `locations.xml` (e.g. `…Ie…`→`…e…`, `sch`→`ch`, `au`→`öu`) | Destructive one-off; always diff-review |
| `scripts/update-location-links/{ck3,eu5,hoi4}.sh` | per-file helpers | Game-specific location-link refresh used alongside validation helpers | Inspect file before running; paths from `paths.sh` |

Shared helpers (sourced, not executed): `common/paths.sh` (variables), `common/utils.sh` (`get_variable`), `common/name_normalisation.sh` (`nameToLocationId`, `locationIdToSearcheableId`), `common/parser.sh` (`getVanillaIrLocationName`, `getVanillaVic3HubName`/`loadVanillaVic3HubNames`), `common/games/{civ5,eu5,hoi4,ir,vic3}.sh` (validation helpers). See [shell-automation.md](../components/shell-automation.md).
