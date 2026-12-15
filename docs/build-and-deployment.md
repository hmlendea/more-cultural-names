# Build and deployment

## Build

`bash scripts/build.sh [PATCH] [--skip-updates] [--skip-validation]` from the repository root (full sequence: [flows/build-and-packaging.md](./flows/build-and-packaging.md)).

1. Compute `VERSION=YY.DDD.PATCH`, checksum over root XML + version + cached builder version.
2. Unless skipped: refresh builder (`update-builder.sh`) and snapshots (`update-vanilla-files.sh`).
3. Unless skipped: validate; any output aborts with exit 1.
4. Per edition: reuse if `out/<GAME>/checksum.sha512` matches, else invoke `.builder/MoreCulturalNamesBuilder --lang … --loc … --game … --game-version … --id … --name … --ver … --out out/ [args]`, copy `extras/<GAME>/` over output, zip (`./<ID>` + `./<ID>.mod`, or only `./<ID>` for Civ5) to `out/mcn_<GAME>_<VERSION>.zip`, record checksum. Missing output directory exits 200.
5. Run `count-localisations.sh`; print `Mod version: …`.

## Release hand-off (the gap to know)

No workflow creates a GitHub Release or uploads `out/` artefacts; CI `build.yml` builds and discards. A maintainer/external process must create release `v<VERSION>` containing all `mcn_<GAME>_<VERSION>.zip` assets. Only then do `steam-workshop.yml` (tag-triggered, 21 editions) and `nexus-mods.yml` (tag or manual `tag` input, 25 editions) succeed — both `wget` the archive by exact URL and fail at download if absent/misnamed. See [flows/release-publication.md](./flows/release-publication.md).

## Deployment units / environments

- Local machine (Linux assumed by `paths.sh`): full snapshot refresh requires installed games/mods.
- GitHub Actions `ubuntu-latest`: validation (xmlstarlet installed) and build (note: `build.yml` does **not** install xmlstarlet before its inline validation step — see [ambiguities-and-open-questions.md](./ambiguities-and-open-questions.md)).
- GitHub Pages: `pages/` deployed on `master` pushes touching deploy conditions, via `pages.yml` (permissions `contents: read`, `pages: write`, `id-token: write`; concurrency group `pages`, no cancel-in-progress).
- Stores: serial matrices (`max-parallel: 1`); Steam uses `hmlendea/steam-workshop-update@latest`, Nexus `Nexus-Mods/upload-action@v1.0.0-beta.11`.

Rollback: re-run a store workflow for an older tag; delete stale `out/<GAME>`/checksum locally to force rebuild. There is no transactional release.
