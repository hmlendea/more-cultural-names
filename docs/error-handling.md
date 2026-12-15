# Error handling

Failure semantics differ per script — read the caller, not the exit code.

| Situation | Behaviour | Caller effect |
|---|---|---|
| Validation finds a problem | Diagnostic line(s) on stdout; process exits 0 | `build.sh` and CI treat non-empty captured output as failure (`exit 1`); this is the primary gate |
| Builder produces no edition directory | `build.sh` prints `ERROR: Failed to build the <GAME> edition!`, exits `200` | Whole build stops; edition not zipped |
| `gather-names.sh` without `jq` / missing flag value | `[ERROR] …` on stderr, `exit 1` | Only script with `set -euo pipefail` |
| Download/copy failures in `update-builder.sh`, `update-vanilla-files.sh` | No `set -e`, no retry/verification in most scripts; later commands may run on partial state | Stale/empty snapshots or missing builder surface later as validation diffs or build exit 200; recovery is manual re-run |
| Missing local game/mod dirs | Many checks early-return (`[ -f … ]` guards, `[ ! -d … ] && return`); some unguarded globs yield empty input | Validation may pass vacuously for that game — a silent coverage hole, not an error |
| Store download/upload failure | Matrix job fails for that edition only (`max-parallel: 1` serialises, does not couple) | Other editions still publish; re-run the workflow for the failed tag |

Recovery principles: re-run after fixing the root cause (network, install paths, snapshot refresh); delete `out/<GAME>` + `checksum.sha512` to force edition rebuild; delete `.builder/` to force builder re-download; fix diagnostics in XML/snapshots rather than suppressing checks. There is no rollback or transaction — `update-vanilla-files.sh` and `prepare-landed-titles.sh` mutate tracked/working files in place, so `git diff` is the undo view (do not commit without review).
