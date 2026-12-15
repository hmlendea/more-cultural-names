# `scripts/update-vanilla-files.sh`

- **Invocation:** `bash scripts/update-vanilla-files.sh` (no arguments; invoked by `build.sh` unless `--skip-updates`).
- **Inputs:** local installs via `paths.sh` (Steam games, workshop mods, CK2 local mods), helper `common/games/hoi4.sh`.
- **Outputs:** rewrites tracked snapshots in `vanilla/`: CK landed titles (per edition), IR `provincenames_l_english.yml` (+replace files), HOI4 parentage (`update_vanilla_parentage` machinery), Vic3 countries/states/cultures/hubs, EU5 provinces/areas/locations/languages/parentage (`update_eu5_files`), Civ5 city-name keys + civilisations (`update_civ5_files`, `get_civ5_assets_dir` probing `Assets` vs `steamassets/assets`).
- **Exit:** no `set -e`; `[[ -z … ]] && return` guards skip absent sources, leaving prior snapshots untouched (staleness risk). Unguarded globs elsewhere can truncate targets — always `git diff vanilla/` after running.
- **Flows:** [snapshot-refresh.md](../flows/snapshot-refresh.md).
