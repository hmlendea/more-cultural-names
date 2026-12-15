# `scripts/gather-names.sh`

- **Invocation:** `bash scripts/gather-names.sh <default-name> [--geonamesid|--geonames|--gnid|--gn <id>] [--wikidataid|--wikidata|--wdid|--wd <id>]`
- **Requires:** `jq` (exits `1` with `[ERROR]` on stderr if absent); `set -euo pipefail`.
- **Inputs:** positional display name (`MAIN_DEFAULT_NAME`); optional GeoNames/Wikidata IDs. APIs: `exonyms.nucilandia.ro`, `secure.geonames.org` (script-constant free username), `www.wikidata.org`.
- **Outputs (stdout only; never edits XML):** a `<LocationEntity>` for `locations.xml` — `Id` from `nameToLocationId`, optional `GeoNamesId`/`WikidataId`, empty `GameIds`, and sorted/unique `Name` lines gathered in parallel background jobs (`get-name-line`, `get-name-line-2variants` for locale variants such as Brazilian Portuguese / Serbian), then `wait`.
- **Errors:** missing flag value → `[ERROR]` + exit 1; network/API empties simply yield fewer names.
- **Next step:** review output, insert into `locations.xml`, add `GameId` links, validate — see [add-language-or-location.md](../flows/add-language-or-location.md).
