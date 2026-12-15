# Integrations

| Integration | Direction | Contract | Failure mode |
|---|---|---|---|
| Builder release (GitHub API + download) | Outbound | Latest tag → `more-cultural-names-builder_<v>_linux-x64.zip`; cached in `.builder/version.txt` | Unverified download; stale cache silently reused unless `update-builder.sh` runs |
| GitHub Releases | Inbound (store jobs) | Assets named `mcn_<GAME>_<VERSION>.zip` under tag `v<VERSION>` | Download 404 at publication time; nothing in-repo creates the release |
| Steam Workshop | Outbound | 21-entry matrix (`steam_app_id`, `steam_item_id`, `mod_dir_name`); uploads extracted `<mod_dir_name>/` + `thumbnail.png`, changenote links the release tag | Per-edition job failure; serialised, no retry |
| Nexus Mods | Outbound | 25-entry matrix (`file_id`, `file_name`); uploads zip with version = tag | Per-edition job failure; serialised |
| GitHub Pages | Outbound | Publishes `pages/` (`workshop.html`, `nexus.html`, `paradox.html`) | Previous site remains on failure |
| GeoNames / Wikidata / exonyms API | Outbound (`gather-names.sh`) | Optional `--geonamesid/--wikidataid` plus exonym lookups per language variant; parallel background jobs | Missing `jq` aborts; empty lookups yield fewer `Name` lines — review output |
| Local Steam/Paradox installs | Outbound (read) | Paths probed in `scripts/common/paths.sh`; workshop item IDs per edition | Absent installs → checks skip or snapshots stay stale (see [troubleshooting.md](./troubleshooting.md)) |
| Game hosts (CK2/CK3, HOI4, IR, EU5, Vic3, Civ5 + companion mods) | Outbound (static files) | Descriptor + localisation/font/data layout emitted by builder, overlaid from `extras/` | Surfaces only in-game: parse errors, wrong names, load-order issues |

Authentication: store secrets only (`STEAM_*`, `NEXUSMODS_API_KEY`); GeoNames username is a script constant; no OAuth/API-key config anywhere else.
