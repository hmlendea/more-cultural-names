# `scripts/build.sh` and the builder binary

## `build.sh [PATCH] [--skip-updates|--skip-update] [--skip-validation|--skip-validations]`

- **Inputs:** positional patch (numeric, default `0`); flags matched as substrings of `$*`. Reads `.builder/version.txt` (pre-refresh), root `*.xml`, `vanilla/` snapshots, `extras/<GAME>/`.
- **Outputs:** `out/<GAME>/` (+ `checksum.sha512`), `out/mcn_<GAME>_<VERSION>.zip`; stdout progress (`> INFO: … already built. Skipping...`), stderr merged only via child scripts; final lines from `count-localisations.sh` and `Mod version: <VERSION>`.
- **Exit:** `1` if validation output non-empty; `200` if a builder run yields no `out/<GAME>/`; otherwise `0` (last command status).
- **Errors:** no `set -e`; update failures may surface later as 200/missing builder. Idempotent per edition via checksum (root XML + version + builder version).
- **Flows:** [build-and-packaging.md](../flows/build-and-packaging.md), [release-publication.md](../flows/release-publication.md).

## Builder invocation (per edition, in `build-edition ID NAME GAME GAME_VERSION [args…]`)

```bash
.builder/MoreCulturalNamesBuilder \
  --lang "$LANGUAGES_FILE" --loc "$LOCATIONS_FILE" \
  --game "$GAME" --game-version "$GAME_VERSION" \
  --id "$ID" --name "$NAME" --ver "$VERSION" --out "$OUTPUT_DIR" "$@"
```

Optional trailing args per edition: `--landed-titles <vanilla snapshot> --landed-titles-name <target filename>` (CK family), `--dep <mod name>` (CK2HIP, CK2RoI), `--dependency <mod name>` (HOI4MDM, HOI4RT56). After success: `cp -rf extras/<GAME>/* out/<GAME>/`, zip `./<ID>` (+ `./<ID>.mod` unless Civ5), write checksum. 26 `build-edition` calls at review: Civ5, CK2, CK2HIP, CK2RoI, CK3, CK3AEP, CK3ATHA, CK3CE, CK3CMH, CK3IBL, CK3MBP, CK3SoW, CK3TBA, CK3TFE, EU5, HOI4, HOI4MDM, HOI4RT56, HOI4TGW, IR, IR_ABW, IR_AoE, IR_INV, IR_TBA, IR_TI, Vic3.
