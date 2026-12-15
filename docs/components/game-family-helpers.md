# Component: game-family helpers

Game-specific validation/link logic, sourced by `validate-data.sh` (all five) and `update-vanilla-files.sh` (hoi4):

| File | Contents (evidence) |
|---|---|
| `scripts/common/games/civ5.sh` | Civ5 checks: city-name keys vs `Civ5_city_names.txt`, civilisation consistency (`Civ5_civilizations.txt`) |
| `scripts/common/games/eu5.sh` | EU5 checks over provinces/areas/locations/languages/parentage snapshots; also `update_eu5_files` snapshot generation |
| `scripts/common/games/hoi4.sh` | HOI4 parentage + surplus location-link checks; parentage snapshot generation (`update_vanilla_parentage` consumers) |
| `scripts/common/games/ir.sh` | IR surplus province-link checks vs `*_province_names.yml` snapshots (missing-link check disabled in caller) |
| `scripts/common/games/vic3.sh` | Vic3 culture/state/hub checks using `parser.sh` hub-name cache |
| `scripts/update-location-links/ck3.sh` · `eu5.sh` · `hoi4.sh` | Per-family link-refresh helpers (file-inspect before use) |

There is no CK helper file: CK2/CK3 language+location checks (cultures via `name_list=`, landed titles, excluded prefixes) live directly in `validate-data.sh` (`checkForMissingCkLocationLinks`, `checkForSurplusCkLocationLinks`, `checkForSurplusCk3LanguageLinks`, `checkForMismatchingCkLanguageLinks`). Adding a family means adding a helper here plus a call site and snapshot handling — see [change-guide.md](../change-guide.md).
