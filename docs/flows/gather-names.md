# Flow: gather names for a new location

1. Preconditions: `jq` installed (hard gate), network access to `exonyms.nucilandia.ro`, `secure.geonames.org`, `www.wikidata.org`.
2. `bash scripts/gather-names.sh "<Default Name>" [--geonamesid ID] [--wikidataid ID]` (`set -euo pipefail`; missing flag values abort on stderr).
3. Per-language-variant lookups (`get-name-line`, `get-name-line-2variants` for locale pairs) run in parallel background jobs; results are collected, sorted, de-duplicated.
4. Output is a printed `<LocationEntity>` skeleton: `Id` via `nameToLocationId`, supplied external IDs, empty `GameIds`, gathered `Name` lines. The script writes nothing.
5. Human step: review/normalise spellings, paste into `locations.xml`, add `GameId` links (+ default-name comments), then validate. Empty API results mean fewer names — not an error to silence.
