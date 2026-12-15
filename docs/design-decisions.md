# Design decisions

| Decision | Rationale | Consequence / trade-off |
|---|---|---|
| Single canonical XML pair for all games/mods | Overlapping cultural/geographic names reused across 26 editions | Canonical IDs become a compatibility contract; large hand-edited files, merge-conflict-prone |
| Name resolution (fallbacks, per-game rendering) delegated to external builder | One transformer encapsulates every game's file formats | Builder CLI/layouts are hard contracts; logic untestable here beyond full builds; binary downloaded unverified |
| Shell scripts for validation/packaging | Direct fit for filesystem snapshots, `diff`-based link checks, text transcoding; zero runtime dependencies beyond GNU userland + xmlstarlet | Human-readable diagnostics only; no schema; exit-status contract is "empty stdout" |
| Validation by diffing against tracked snapshots (`vanilla/`) | Upstream IDs are the real compatibility surface | Snapshot staleness masquerades as data errors; refresh needs local installs |
| Serial, checksum-cached builds | Simple, deterministic reuse; store rate limits respected | Long full builds; checksum blind spots (extras/scripts/snapshots) require patch bumps |
| Publication from release assets, not CI artefacts | One immutable archive shape feeds both stores | External/manual step must create the GitHub Release; failure surfaces late (download) |
| `extras/` overlays instead of builder features | Thumbnails/fonts/overrides stay editorial and game-specific | Overlay changes invisible to checksum; must keep layout in sync with builder output |
| Inactive data retained in `unused-data/` | Unlinked names/languages are future editorial stock, and validation uses them for richer diagnostics | Coverage counters must aggregate both trees; easy to confuse with active data |
