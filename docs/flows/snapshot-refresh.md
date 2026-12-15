# Flow: snapshot refresh

1. `scripts/common/paths.sh` probes Steam roots and per-edition install/workshop directories (IR via executable probing).
2. `scripts/update-vanilla-files.sh` regenerates each `vanilla/` file from its source: CK landed-titles concatenations, IR province-name YAMLs (incl. AoE replace file), HOI4 parentage (via `common/games/hoi4.sh`), Vic3 countries/states/cultures/hubs, EU5 files (`update_eu5_files`), Civ5 city-name keys (English `en_us` GameText XML only, `_ADJ` excluded; `Assets` vs `steamassets/assets`) + civilisations.
3. Absent sources: guarded functions return early and keep the old snapshot; unguarded copies/globs may produce empty targets. There is no transaction — review with `git diff vanilla/` and restore anything unintended.
4. Effect: validation diffs and builder `--landed-titles` inputs change on the next validate/build. This flow also runs automatically at the start of `build.sh` unless `--skip-updates`.
