# CLI usage examples

All examples run from the repository root. There is no HTTP API; the "API" is these script/builder contracts (see [api-reference/INDEX.md](./api-reference/INDEX.md)).

## Validate

```bash
bash scripts/validate-data.sh | tr '\0' '\n'
# success: no output
# failure example:
#     > CK3: d_example (Example) is missing (but location "example" exists)
```

## Build

```bash
bash scripts/build.sh 1 --skip-updates --skip-validation
# ... > INFO: The CK3 edition was already built. Skipping...
# Mod version: 26.349.1   (YY.DDD.1, date-dependent)
ls out/mcn_CK3_*.zip
```

## Refresh snapshots and builder

```bash
bash scripts/update-builder.sh        # no-op if .builder/version.txt is current
bash scripts/update-vanilla-files.sh  # rewrites vanilla/* from local installs
git diff --stat vanilla/
```

## Find unlinked languages / counts

```bash
bash scripts/get-unlinked-languages.sh   # per-game culture IDs absent from languages.xml
bash scripts/count-localisations.sh      # per-game counts on stderr; totals + coverage % on stdout
bash scripts/get-uniq-characters.sh      # character inventory of Name values
```

## Gather a new location draft

```bash
jq --version   # required
bash scripts/gather-names.sh "A Guarda" --wikidataid Q300433 --geonamesid 3121526
# prints a <LocationEntity> skeleton with Name lines; review, then insert into locations.xml
```

## Convert landed titles

```bash
cp vanilla/ck3_landed_titles.txt /tmp/titles.txt
bash scripts/prepare-landed-titles.sh /tmp/titles.txt CK3   # in-place rewrite; review diff
```
