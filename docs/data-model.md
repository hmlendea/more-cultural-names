# Data model

No database and no XSD. Two XML catalogues (`.NET`-style `ArrayOf*` roots) are the source of truth; the external builder projects them per game. Counts below counted at review (2026-12-15).

## `languages.xml` — `ArrayOfLanguage` / `Language` (4,601 records)

| Element | Cardinality | Meaning |
|---|---|---|
| `Id` | 1 (4,600 records) | Canonical language ID, e.g. `Abkhaz`, `Abkhaz_Before1992`. Join key for `Name/@language` and fallback chains. First record `0000________not_actual_languages` is a sentinel holding dummy HOI4 `D01…` IDs. |
| `Code/@iso-639-3` | 0..1 (1,037) | ISO 639-3 code where known. |
| `GameIds/GameId[@game]` | 0..n (1,169 records carry it) | Per-game culture/language ID, e.g. `<GameId game="CK3CMH">abenaki</GameId>`. One language may map to several IDs in one game. |
| `FallbackLanguages/LanguageId` | 0..n (4,094 records) | Ordered canonical fallback language IDs. |

`unused-data/languages.xml` (901 records, no `GameIds`) retains languages not yet linked to any game.

## `locations.xml` — `ArrayOfLocationEntity` / `LocationEntity` (43,924 records)

| Element | Cardinality | Meaning |
|---|---|---|
| `Id` | 1 | Canonical location ID (normalised default name; see `nameToLocationId`). Leading `0000________…`/`_____…` records are sentinels grouping not-actual locations (families, holy orders, unknown titles). |
| `GameIds/GameId[@game]` | 0..n (43,564 records) | Per-game title/province/state/city ID. The trailing XML comment is the upstream default name and is itself consumed by validation (`DEF_NAME_MAP`). |
| `GeoNamesId` / `PleiadesId` / `GettyTgnId` | 0..1 each | External identifiers (1,992 / 30 / 1 records). |
| `WikidataId` | 0..1 | Wikidata QID (10,875 records); also the "well-covered locations" numerator in `count-localisations.sh`. |
| `FallbackLocations/LocationId` | 0..n (1,664 records) | Canonical fallback location IDs. |
| `Names/Name` | 0..n (206,479 across 18,560 records; 3,929 distinct languages) | `<Name language="…" value="…" adjective="…" comment="…"/>`; only `language`+`value` are required. |

`unused-data/locations.xml` (2,695 records, 14,168 names, no `GameIds`) holds locations not linked to any game; validation cross-references it to give better diagnostics ("but unused location exists").

## Relationships and invariants

- `Name/@language` must resolve to a `Language/Id` (validation collects `REFERENCED_LANGUAGE_IDS`).
- Fallback targets must exist as canonical IDs (`FALLBACK_LANGUAGE_IDS`, `FALLBACK_LOCATION_IDS`).
- `Id` values are unique per file; `GeoNamesId`/`PleiadesId`/`WikidataId` unique where present (duplicate checks in `validate-data.sh`).
- Per-game `GameId` sets must match upstream snapshots bidirectionally (missing + surplus) for checked games.
- Legacy game IDs (`EU1`, `CK1`, `HOI1`, `Vic1`, …) persist in data for parsing/normalisation reuse although no edition is built for them.

## Derived/reference data

`vanilla/*.txt|yml` are snapshots (landed titles per CK edition, IR `provincenames`, HOI4 parentage, Vic3 cultures/states/hubs/countries, EU5 provinces/areas/locations/languages/parentage, Civ5 city-name keys + civilisations) refreshed by `scripts/update-vanilla-files.sh`. They are inputs to validation and builder landed-titles arguments, never authored content. See [components/reference-snapshots.md](./components/reference-snapshots.md) and [state-and-persistence.md](./state-and-persistence.md).
