# Configuration

No config files, environment-variable surface, or XSD. Configuration is code: `scripts/common/paths.sh`, `scripts/build.sh` edition calls, and workflow matrices. Secrets exist only as GitHub Actions secrets.

## Path resolution (`scripts/common/paths.sh`, sourced by every principal script)

`REPO_DIR=$(pwd)` — scripts must run from the repository root. Derived: `SCRIPTS_DIR`, `OUTPUT_DIR=out/`, `EXTRAS_DIR`, `VANILLA_FILES_DIR`, `LANGUAGES_FILE`, `LOCATIONS_FILE`, `UNUSED_*_FILE`.

Steam root probing order: `$HOME/.games/Steam/common` → `$HOME/.local/share/Steam/steamapps/common` → `$HOME/.steam/steam/steamapps/common`. Workshop content dirs per app (CK3 `1158310`, EU4 `236850`, HOI4 `394360`, IR `859580`, Vic3 `529340`) and per-edition mod directories (absolute Steam item IDs) are enumerated here, including editions with no build (`CK3AP`, `CK3Counterfactuals`, `CK3RICE`, `CK3SuccExp`, `CK3Trinity`). Imperator and its local mods dir are located by executable/directory probing. Legacy titles (CK1, EU2/EU3, HOI1–3, Vic1/2, DH, AOD, FTG, MOTE, Sengoku, EUR) have localisation-dir variables used by parsing/normalisation paths.

## Build configuration (`scripts/build.sh`)

| Input | Effect |
|---|---|
| `$1` numeric | Patch component; absent/non-numeric → `0`. Version = `YY.DDD.PATCH`. |
| `--skip-updates` / `--skip-update` | Skip `update-builder.sh` + `update-vanilla-files.sh`. |
| `--skip-validation` / `--skip-validations` | Skip validation gate. |
| `.builder/version.txt` (pre-refresh read) | Part of the edition reuse checksum. |

Checksum = `sha512(root *.xml) + VERSION + BUILDER_VERSION`. It excludes scripts, snapshots, and `extras/` — touch those and you must bump the patch argument or delete `out/<GAME>` to force a rebuild (see [troubleshooting.md](./troubleshooting.md)).

Edition catalogue: 26 explicit `build-edition ID NAME GAME GAME_VERSION [builder args]` calls (Civ5, CK2, CK2HIP, CK2RoI, CK3, CK3AEP, CK3ATHA, CK3CE, CK3CMH, CK3IBL, CK3MBP, CK3SoW, CK3TBA, CK3TFE, EU5, HOI4, HOI4MDM, HOI4RT56, HOI4TGW, IR, IR_ABW, IR_AoE, IR_INV, IR_TBA, IR_TI, Vic3). CK editions pass `--landed-titles <vanilla snapshot> --landed-titles-name <file>` (except CK3SoW, which passes `${CK3SoW_VANILLA_LANDED_TITLES_FILE}`); CK2HIP/CK2RoI/HOI4MDM/HOI4RT56 pass `--dep`/`--dependency`.

## Workflow configuration

- Store matrices are the publication config: Steam 21 entries (`steam_app_id`, `steam_item_id`, `mod_dir_name`), Nexus 25 entries (`file_id`, `file_name`). They intentionally differ: Nexus publishes every built edition except HOI4RT56; Steam additionally omits Civ5, CK2, CK2HIP, and CK2RoI. Verify against [flows/release-publication.md](./flows/release-publication.md) before editing either.
- Secrets (names only): `STEAM_USERNAME`, `STEAM_PASSWORD`, `STEAM_2FASEED`, `NEXUSMODS_API_KEY`.
- `.vscode/settings.json` is editor-local and has no build effect.

Precedence: command-line flags > hard-coded catalogue > derived paths > external defaults (latest builder release). There is no override file to consult when behaviour surprises — read `paths.sh`/`build.sh`.
