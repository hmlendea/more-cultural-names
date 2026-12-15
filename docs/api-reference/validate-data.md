# `scripts/validate-data.sh`

- **Invocation:** `bash scripts/validate-data.sh | tr '\0' '\n'` (no arguments; all paths from `scripts/common/paths.sh`).
- **Inputs:** `languages.xml`, `locations.xml`, `unused-data/*.xml`, `vanilla/*` snapshots, local game/mod localisation+culture dirs (guarded — absent dirs skip related checks). Sources `utils.sh`, `name_normalisation.sh`, `parser.sh`, `common/games/{civ5,eu5,hoi4,ir,vic3}.sh`.
- **Outputs:** diagnostics only, one per line, prefixed `    > ` (e.g. `> CK3: d_x (Name) is missing (but location "x" exists)`, `> CK3AEP: y culture is defined but it does not exist`, duplicate/fallback/link reports). Empty stdout on success.
- **Exit:** normally `0` regardless of findings — callers must inspect output. This is a contract, not a bug to "fix" casually.
- **Requires:** `xmlstarlet`, GNU grep/sed/iconv/file.
- **Checks:** duplicates (`Id`, GeoNames/Pleiades/Wikidata IDs); unlinked languages/locations; unresolved references/fallbacks; per-game missing+surplus location links (CK via landed titles, IR/HOI4 surplus only, EU5/Vic3/Civ5 via their helpers); per-game missing+surplus language links (CK3 `name_list`, Vic3 cultures, HOI4 countries, IR cultures, EU5 languages).
- **Flows:** [validation.md](../flows/validation.md). Full taxonomy: [testing.md](../testing.md).
