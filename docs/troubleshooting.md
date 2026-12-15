# Troubleshooting

| Symptom | Likely cause | Remedy |
|---|---|---|
| Validation prints nothing in CI `build.yml` but fails locally (or vice versa) | `build.yml` lacks an `xmlstarlet` install step | Use `validate.yml` job semantics locally (`apt install xmlstarlet`); treat `build.yml` gap as known — see ambiguities |
| "… is missing" for titles you can see in-game | Stale `vanilla/` snapshot | `bash scripts/update-vanilla-files.sh` (needs local installs), then re-validate; or the link genuinely absent from `locations.xml` |
| Game check silently passes with no local install | Missing cultures/localisation dirs → guarded early-return | Install game/mod or accept reduced coverage; never conclude "data correct" |
| Build skips an edition whose inputs you changed | Checksum covers only root XML + version + pre-refresh builder version | Bump patch arg (`build.sh 1`) or `rm -rf out/<GAME>` |
| `ERROR: Failed to build the <GAME> edition!` (exit 200) | Builder missing output dir: builder cache stale/absent or CLI mismatch | `bash scripts/update-builder.sh`, rebuild without `--skip-updates` |
| Paths resolve to wrong/nonexistent dirs | Scripts not run from repository root, or Steam root probing mismatch | `cd` to repo root; check `paths.sh` probing order vs your layout |
| Store workflow fails at `wget` | GitHub Release asset for the tag missing/misnamed (`mcn_<GAME>_<VERSION>.zip`) | Create release `v<VERSION>` with all archives, re-run |
| Steam upload fails on one edition | Item/thumbnail/matrix mismatch, auth/2FA secret issue | Check matrix entry, `extras/<GAME>/thumbnail.png`, secrets names |
| Names look wrong in-game but validation passes | Builder fallback semantics or overlay (`extras/`) issue, load order | Inspect `out/<GAME>` output; check edition actually enabled/loads after its dependency mods |
| `prepare-landed-titles.sh` mangled a file | It rewrites in place with sed/perl | `git diff`/restore the file; re-run on a copy |
| Encoding artefacts (mojibake) in CK titles | Windows-1252 source not transcoded | Validation/build transcode via `file`+`iconv`; ensure snapshots are the refreshed ones |

Rule of thumb: validation output is the specification — fix data/snapshots until it is empty, rather than editing checks to silence it.
