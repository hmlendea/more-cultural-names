# Architecture (supplement)

This file elaborates on root [ARCHITECTURE.md](../ARCHITECTURE.md) for agents; it does not reproduce it. The root document remains authoritative for purpose, context, flows, contracts, and decisions.

## Component map (detail not in root)

| Component | Location | Deep dive |
|---|---|---|
| Canonical data | `languages.xml`, `locations.xml`, `unused-data/` | [components/canonical-data.md](./components/canonical-data.md) |
| Shell automation | `scripts/*.sh`, `scripts/common/` | [components/shell-automation.md](./components/shell-automation.md) |
| Game-family helpers | `scripts/common/games/`, `scripts/update-location-links/` | [components/game-family-helpers.md](./components/game-family-helpers.md) |
| External builder + overlays | `.builder/MoreCulturalNamesBuilder`, `extras/` | [components/external-builder-and-extras.md](./components/external-builder-and-extras.md) |
| Reference snapshots | `vanilla/` | [components/reference-snapshots.md](./components/reference-snapshots.md) |
| Publication + static site | `.github/workflows/`, `pages/`, `assets/` | [components/publication-and-pages.md](./components/publication-and-pages.md) |

## Why it is shaped this way

One editorial catalogue serves 26 editions because the same place renames recur across vanilla games and total-conversion mods; per-edition duplication would drift. Shell scripts own everything filesystem-shaped (snapshot refresh, link diffing, packaging) and the builder owns everything format-shaped (descriptor/localisation/font emission per game). Validation is `diff`-based against upstream snapshots because upstream IDs are the compatibility contract — surplus links break a mod load, missing links silently lose renames.

## Key causal chains

- Edit XML → `validate-data.sh` emits/chokes → `build.sh` aborts on any output → no package. Validation's empty-output contract is therefore load-bearing, not cosmetic.
- Refresh snapshots (`update-vanilla-files.sh`) → validation diffs widen/narrow → builder `--landed-titles` argument changes → emitted titles change. A stale snapshot looks exactly like a data error.
- Release tag `vX.Y.Z` (external) → store workflows download `mcn_<GAME>_<VERSION>.zip` by name → Steam/Nexus matrices (21 / 25 entries) publish. No step in-repo creates the release; a naming mismatch fails at download, not at build.
