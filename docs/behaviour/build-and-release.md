# Behaviour: build and release

Maintainer loop:

1. `bash scripts/build.sh [PATCH]` — validates, builds unchanged-skip-aware zips for 26 editions in `out/`, prints counts and `Mod version: YY.DDD.PATCH`.
2. Create GitHub Release `v<VERSION>` and attach `out/mcn_<GAME>_<VERSION>.zip` for every edition (external/manual today — no workflow does this).
3. Store workflows publish from those assets: Steam 21 editions, Nexus 25 (all but HOI4RT56), serially. A missing/misnamed asset fails only that edition's job.
4. `pages/` deploys independently on `master` pushes.

Failure behaviour: validation output aborts before any packaging; builder failure exits 200 mid-loop (already-built editions remain in `out/`); store failures are per-edition and re-runnable by tag. See [flows/build-and-packaging.md](../flows/build-and-packaging.md) and [flows/release-publication.md](../flows/release-publication.md).
