# Component: reference snapshots (`vanilla/`)

35 tracked files distilled from installed games/workshop mods by `scripts/update-vanilla-files.sh` (paths from `scripts/common/paths.sh`):

- **Landed titles:** `ck2_`, `ck2hip_`, `ck2roi_`, `ck2twk_`, `ck3_`, `ck3aep_`, `ck3atha_`, `ck3ce_`, `ck3cmh_`, `ck3ibl_`, `ck3mbp_`, `ck3sow_`, `ck3tba_`, `ck3tfe_landed_titles.txt` — fed to validation diffs and to the builder's `--landed-titles`.
- **Imperator:** `ir_`, `irabw_`, `iraoe_`, `irinv_`, `irtba_`, `irti_province_names.yml`.
- **HOI4 parentage:** `hoi4_`, `hoi4mdm_`, `hoi4rt56_`, `hoi4tgw_parentage.txt`.
- **Vic3:** `Vic3_countries.txt`, `Vic3_cultures.txt`, `Vic3_hubs.txt`, `Vic3_states.txt`.
- **EU5:** `EU5_provinces.txt`, `EU5_areas.txt`, `EU5_locations.txt`, `EU5_languages.txt`, `EU5_parentage.txt`.
- **Civ5:** `Civ5_city_names.txt` (TXT_KEY city-name keys, `_ADJ` dropped), `Civ5_civilizations.txt`.

Rules: snapshots are derived, never hand-authored fixes; refresh requires the corresponding local installs (absent sources leave stale files in place); always diff-review after refresh. CK2TWK snapshot exists although no TWK edition is built. Lifecycle: [state-and-persistence.md](../state-and-persistence.md); refresh flow: [flows/snapshot-refresh.md](../flows/snapshot-refresh.md).
