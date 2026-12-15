# Dependencies

## System tools (contributor machine / CI image)

| Tool | Used by | Notes |
|---|---|---|
| Bash + GNU userland (`grep -P`, `sed`, `awk`, `sort`, `diff`, `tac`) | all scripts | `grep -P` and bash associative arrays/`[[ =~ ]]` require GNU bash + PCRE grep |
| `xmlstarlet` | `validate-data.sh` | Not in the default `ubuntu-latest` image; `validate.yml` installs it, `build.yml` does not (gap) |
| `shellcheck` | CI only (`validate.yml` scripts job) | `--severity error` |
| `curl`, `wget`, `unzip`, `zip` | `update-builder.sh`, `build.sh`, store workflows | Network required unless caches exist |
| `iconv`, `file`, `perl` | encoding detection/transcoding (Windows-1252 CK files), `prepare-landed-titles.sh` multiline rewrites | |
| `jq` | `gather-names.sh` only (hard gate, exits 1 if missing) | |

## External project dependency

`hmlendea/more-cultural-names-builder` — prebuilt Linux binary downloaded to `.builder/MoreCulturalNamesBuilder` (+ `version.txt`). Receives `--lang/--loc/--game/--game-version/--id/--name/--ver/--out` plus optional `--landed-titles/--landed-titles-name/--dep/--dependency`. Its CLI and emitted layouts are compatibility contracts; this repo cannot test them beyond a full build. See [components/external-builder-and-extras.md](./components/external-builder-and-extras.md).

## Platform dependencies

GitHub Actions (checkout, Pages, store upload actions incl. `hmlendea/steam-workshop-update@latest`, `Nexus-Mods/upload-action@v1.0.0-beta.11`); GitHub Releases hosting; Steam Workshop and Nexus Mods APIs; GeoNames/Wikidata/exonyms APIs (`gather-names.sh`); local installs of supported games/mods for snapshot refresh (paths in `scripts/common/paths.sh`). No package manifest (no `package.json`, `*.csproj`, `Cargo.toml`, `requirements.txt`) exists — system packages are the only declaration.
