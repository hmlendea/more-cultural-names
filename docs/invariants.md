# Invariants

Violating any of these breaks builds, validation, publication, or players' games.

1. **Run from repository root.** `REPO_DIR=$(pwd)` in `scripts/common/paths.sh`; every relative path assumes it.
2. **Empty validation output = success.** `validate-data.sh` stdout must stay clean on pass; callers fail on any output.
3. **Canonical IDs are stable.** `Language/Id` and `LocationEntity/Id` are join keys for fallbacks, `Name/@language`, builder, and validation maps. Renames require coordinated data+script changes.
4. **Fallback/referenced IDs exist.** Every `FallbackLanguages/LanguageId`, `FallbackLocations/LocationId`, and `Name/@language` resolves to a canonical record.
5. **Uniqueness.** No duplicate `Id` per catalogue; no duplicate `GeoNamesId`/`PleiadesId`/`WikidataId` where present.
6. **Bidirectional link integrity.** For checked games, `GameId` sets in XML equal upstream snapshot ID sets (missing and surplus both diagnosed; CK title prefixes in the exclusion list and `_color` titles excepted).
7. **XML is truth; snapshots/extras/output are derived.** Never hand-edit `vanilla/` to fix validation — refresh or fix XML. Never edit `out/`.
8. **Checksum scope.** Edition reuse keys only on root XML + version + pre-refresh builder version. Script/snapshot/`extras` changes need a patch bump or cache deletion to take effect.
9. **Archive naming.** `mcn_<GAME>_<VERSION>.zip`, version derived from the `v*.*.*` tag in store workflows. Renaming breaks publication downloads.
10. **Edition/matrix alignment.** `build.sh` (26 editions), Nexus matrix (25: all but HOI4RT56), Steam matrix (21: additionally omits Civ5, CK2, CK2HIP, CK2RoI), `extras/` (26 dirs), and `paths.sh` workshop IDs must be revised together when adding/removing an edition.
11. **No secrets in tracked files.** Credentials only via Actions secrets; builder download is unverified, so only run it in trusted contexts.
12. **Shellcheck-clean at error severity.** `shellcheck **/*.sh --severity error` must pass (CI `scripts` job).
