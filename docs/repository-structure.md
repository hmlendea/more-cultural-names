# Repository structure

```text
languages.xml                  Canonical Language catalogue (4,601 records incl. sentinel)
locations.xml                  Canonical LocationEntity catalogue (43,924 records, 206,479 Names)
unused-data/                   Inactive languages (901) / locations (2,695); excluded from builds
scripts/
  build.sh                     Edition catalogue (26 build-edition calls) + packaging; exit 200 on builder failure
  validate-data.sh             845-line validation composition root (empty output = pass)
  update-vanilla-files.sh      Refresh vanilla/ snapshots from local installs
  update-builder.sh            Download/cache external builder into .builder/
  gather-names.sh              Emit LocationEntity XML from GeoNames/Wikidata/exonyms APIs (jq)
  prepare-landed-titles.sh     Landed-titles file -> XML Name records (in-place sed/perl)
  count-localisations.sh       Per-game location counts and coverage ratios (stderr + stdout)
  get-unlinked-languages.sh    Culture/language IDs present in games but absent from languages.xml
  get-uniq-characters.sh       Unique non-ASCII characters used in Name values
  common/
    paths.sh                   All path variables; REPO_DIR=$(pwd); Steam/Paradox location probing
    parser.sh                  IR province-name and Vic3 hub-name lookup helpers
    name_normalisation.sh      nameToLocationId / locationIdToSearcheableId
    utils.sh                   get_variable (indirect expansion)
    games/{civ5,eu5,hoi4,ir,vic3}.sh   Game-family validation helpers
  fixes/fix-gmh-names.sh       One-off regex rewrites of German_Middle_High names in locations.xml
  update-location-links/       {ck3,eu5,hoi4}.sh link-refresh helpers
vanilla/                       35 tracked reference snapshots (landed titles, province names,
                               parentage, cultures/states/hubs, EU5 areas/languages/parentage, Civ5 keys)
extras/<GAME>/                 Per-edition overlays copied over builder output (26 editions)
assets/                        Covers, compatibility graphics, store presentation (not built in)
pages/                         Static Pages site: workshop.html, nexus.html, paradox.html, styles/
.github/workflows/             validate.yml, build.yml, pages.yml, steam-workshop.yml, nexus-mods.yml
.builder/  out/  .work/         Ignored: builder cache, build output, local scratch (never tracked)
```

Dependency direction: canonical XML → shared helpers → top-level scripts → workflows. `vanilla/` and `extras/` are supporting inputs, never sources of truth. See [architecture.md](./architecture.md).
