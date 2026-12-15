# Component: publication and pages

`.github/workflows/`: `validate.yml` (data+shellcheck CI), `build.yml` (CI build, artefacts discarded), `pages.yml` (deploy `pages/`), `steam-workshop.yml` (21 editions), `nexus-mods.yml` (25 editions) — full contracts in [api-reference/workflows.md](../api-reference/workflows.md).

Critical property: publication workflows **consume** `mcn_<GAME>_<VERSION>.zip` release assets; nothing in-repo produces the GitHub Release. Matrices encode per-edition store IDs (`steam_app_id`/`steam_item_id`/`mod_dir_name`; `file_id`/`file_name`) that must stay aligned with `build.sh` IDs and `extras/` layouts (HOI4RT56 is built but published nowhere; Steam omits Civ5/CK2/CK2HIP/CK2RoI as well).

`pages/` is a static Pages site (`workshop.html`, `nexus.html`, `paradox.html`, `styles/*.css`) — distribution landing pages linking to store listings, deployed verbatim. `assets/` holds covers (per-game/mod `assets/covers/*.png`), `compatibility_status.png`, and related graphics referenced from store pages/`README.md`; not part of packages.
