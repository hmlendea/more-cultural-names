# Repository overview

## Purpose

Maintain one canonical, game-agnostic catalogue of languages and location names, then transform it into per-game/per-mod packages whose place names vary by culture/faction, giving an immersive, historically accurate experience in each game's setting.

## Scope

- **Owns:** canonical XML (`languages.xml`: 4,601 `Language` records incl. sentinel; `locations.xml`: 43,924 `LocationEntity` records, 206,479 `Name` records at review), inactive editorial data (`unused-data/`), validation/link-check scripts, reference snapshots (`vanilla/`, 35 files), edition overlays (`extras/`, 26 edition directories), store matrices, static `pages/`, publication `assets/`.
- **Does not own:** game-specific file emission and fallback resolution (external `MoreCulturalNamesBuilder`, downloaded by `scripts/update-builder.sh`), the GitHub Release creation step (external/manual — see [build-and-deployment.md](./build-and-deployment.md)), in-game name selection (the game host), or hosted services.

## Entry points

| Entry point | Kind | Documented in |
|---|---|---|
| `scripts/build.sh` | Composition root: refresh → validate → build 26 editions → zip | [api-reference/build.md](./api-reference/build.md) |
| `scripts/validate-data.sh` | Data/link validation; empty output = pass | [api-reference/validate-data.md](./api-reference/validate-data.md) |
| `scripts/update-vanilla-files.sh` | Refresh `vanilla/` from local installs | [api-reference/update-vanilla-files.md](./api-reference/update-vanilla-files.md) |
| `scripts/gather-names.sh` | Emit a `LocationEntity` from GeoNames/Wikidata/exonyms APIs | [api-reference/gather-names.md](./api-reference/gather-names.md) |
| `scripts/prepare-landed-titles.sh` | Convert a landed-titles file to XML `Name` records | [api-reference/prepare-landed-titles.md](./api-reference/prepare-landed-titles.md) |
| `scripts/count-localisations.sh`, `get-unlinked-languages.sh`, `get-uniq-characters.sh`, `update-builder.sh`, `fixes/fix-gmh-names.sh`, `update-location-links/*.sh` | Maintenance/reporting | [api-reference/maintenance-scripts.md](./api-reference/maintenance-scripts.md) |
| `.github/workflows/{validate,build,pages,steam-workshop,nexus-mods}.yml` | CI and publication | [components/publication-and-pages.md](./components/publication-and-pages.md) |

## Boundaries

Contributors/maintainers and GitHub Actions runners initiate finite batch runs. Inputs: canonical XML, `vanilla/` snapshots, local game/workshop installations, builder release. Outputs: static edition directories/archives in ignored `out/`, consumed by players via GitHub Releases/Steam Workshop/Nexus Mods and loaded by the supported game. No repository code runs inside a game. Full context diagram: [ARCHITECTURE.md](../ARCHITECTURE.md).
