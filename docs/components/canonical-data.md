# Component: canonical data

**Purpose/scope:** the single editorial source for languages and location names across all editions. **Boundary:** no per-game rendering, no formatting — that is the builder's job.

- `languages.xml` (`ArrayOfLanguage`, 4,601 records incl. `0000________not_actual_languages` sentinel): `Id`, optional `Code/@iso-639-3`, `GameIds/GameId[@game]`, ordered `FallbackLanguages`. Legacy IDs (EU2/3/4, CK1, HOI1–3, Vic1/2, DH/DHF/DHL, AOD, FTG/FTGA, MOTE) persist as reusable mapping stock.
- `locations.xml` (`ArrayOfLocationEntity`, 43,924 records incl. sentinel groups for not-actual locations/families/holy orders/unknown titles): `Id`, `GameIds` (comment = upstream default name, consumed by validation), external IDs (`GeoNamesId` 1,992 · `WikidataId` 10,875 · `PleiadesId` 30 · `GettyTgnId` 1), `FallbackLocations`, `Names/Name` (206,479; `language`, `value`, optional `adjective`/`comment`).
- `unused-data/`: same schemas without `GameIds` (901 languages, 2,695 locations, 14,168 names). Excluded from builds; counted by `count-localisations.sh`; used by validation to distinguish "missing entirely" from "exists but inactive".

**Consumers:** `validate-data.sh` (xmlstarlet extraction + grep maps), builder (via `build.sh` `--lang/--loc`), coverage scripts. **Modification impact:** renaming an `Id` breaks fallbacks/references/builder joins — see [invariants.md](../invariants.md). **Tests:** validation only. Schema detail: [data-model.md](../data-model.md).
