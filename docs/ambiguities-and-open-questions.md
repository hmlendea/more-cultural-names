# Ambiguities and open questions

## Known gaps (observed)

- **Release creation is missing in-repo.** No workflow creates the GitHub Release or uploads `out/` archives; store workflows assume it exists. Owner/process undocumented beyond root `ARCHITECTURE.md` noting it as external/manual.
- **`build.yml` validation likely lacks `xmlstarlet`.** It runs `validate-data.sh` without installing xmlstarlet (unlike `validate.yml`); verify whether the runner image provides it or the step is vacuous/failing.
- **Stale matrix description in root `ARCHITECTURE.md`** (19 Steam / 22 editions) vs current workflows/scripts (Steam 21, Nexus 25, build 26, HOI4RT56 built but not on Nexus). Root doc flagged for its owner; `docs/` records current counts.
- **No root `SECURITY.md`, `ROADMAP.md`, `PRIVACY.md`.** `docs/INDEX.md` references their absence rather than fabricating them.
- **Commented-out checks:** IR missing-location and HOI4 missing-location checks are disabled in `validate-data.sh`; surplus checks remain active. Intentional or pending is undocumented.
- **`CK3SoW_VANILLA_LANDED_TITLES_FILE` indirection** in `build.sh` vs `${VANILLA_FILES_DIR}/ck3sow_landed_titles.txt` used elsewhere — equivalent today.
- **Legacy/unbuilt game IDs** (EU1–EU4, CK1, HOI1–3, Vic1/2, DH/AOD/FTG/MOTE/Sen/EUR, CK2TWK, CK3AP/Counterfactuals/RICE/SuccExp/Trinity) exist in data/`paths.sh` with no edition; whether they are parsing aids or vestiges is inferred, not documented in-repo.
- **Builder semantics unverifiable here:** fallback resolution, emitted layouts, `--dep` vs `--dependency` distinction. Treat builder documentation as external truth.
- **`gather-names.sh` GeoNames username** is a hard-coded free-tier identifier in the script; rotation/ownership undocumented.
