# GitHub Actions workflows

No HTTP surface, auth schemes, or rate limits beyond platform defaults; "auth" below is only the listed secrets.

## `validate.yml` — Validation (push/PR to `master`, manual)

Jobs: `data` (install `xmlstarlet`, run `validate-data.sh`, fail on non-empty output) and `scripts` (`shellcheck **/*.sh --severity error` with globstar+nullglob). `actions/checkout@v2`, `ubuntu-latest`.

## `build.yml` — CI (push to `master`, manual)

Steps: checkout v2 → inline validation (same non-empty-output gate; note no xmlstarlet install step) → `update-builder.sh` → `build.sh --skip-validation --skip-updates`. No artefact upload, no release creation.

## `pages.yml` — GitHub Pages (push `master`, manual)

Permissions `contents: read`, `pages: write`, `id-token: write`; concurrency group `pages`, `cancel-in-progress: false`. Checkout v4 → configure-pages v5 → upload-pages-artifact v3 (`pages/`) → deploy-pages v5.

## `steam-workshop.yml` — Steam Workshop (tags `v*.*.*`)

Serial matrix (`max-parallel: 1`, 21 editions): download `mcn_<GAME>_<VERSION>.zip` from the tag's release, unzip, upload `<GAME>/<mod_dir_name>/` (+ `thumbnail.png`) via `hmlendea/steam-workshop-update@latest`. Secrets: `STEAM_USERNAME`, `STEAM_PASSWORD`, `STEAM_2FASEED`. Excludes Civ5, CK2, CK2HIP, CK2RoI, HOI4RT56.

## `nexus-mods.yml` — Nexus Mods (tags `v*.*.*`, manual with required `tag` input)

Serial matrix (25 editions — all built editions except HOI4RT56): download archive for `${VERSION}`, upload via `Nexus-Mods/upload-action@v1.0.0-beta.11`. Secret: `NEXUSMODS_API_KEY`. Version string is the tag (`v…` kept for Nexus, stripped for the asset name).
