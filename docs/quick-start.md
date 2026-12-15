# Quick start

All principal scripts derive the repository root from `pwd`; run them from the repository root.

## Prerequisites

- Bash and GNU userland (`grep`, `sed`, `awk`, `sort`, `diff`, `iconv`, `file`, `perl`)
- `xmlstarlet` (validation; installed in CI by `.github/workflows/validate.yml`)
- `curl`, `wget`, `unzip`, `zip` (builder download and packaging)
- `jq` (only `scripts/gather-names.sh`)
- Network access for the first builder download; afterwards `.builder/` cache suffices
- Optional: local Steam/Paradox installations for `scripts/update-vanilla-files.sh` (see [configuration.md](./configuration.md))

## Validate (the test suite)

```bash
bash scripts/validate-data.sh | tr '\0' '\n'
```

Success is empty output. Any line is a diagnostic and fails CI/build callers (see [testing.md](./testing.md)).

## Build all editions

```bash
bash scripts/build.sh                  # refresh builder + snapshots, validate, build 26 editions
bash scripts/build.sh --skip-validation --skip-updates   # offline/fast rebuild from caches
bash scripts/build.sh 1 --skip-updates # positional arg = patch component of version
```

Version is `YY.DDD.PATCH` (two-digit year, day-of-year, positional patch defaulting to `0`). Packages land in `out/mcn_<GAME>_<VERSION>.zip`; unchanged editions are skipped by checksum. See [flows/build-and-packaging.md](./flows/build-and-packaging.md).

## Shell quality

```bash
shopt -s globstar nullglob; shellcheck **/*.sh --severity error
```

## First contributions

1. Edit `languages.xml`/`locations.xml` only (never `vanilla/` by hand, never `out/`).
2. Validate; fix every diagnostic line.
3. Run `bash scripts/build.sh --skip-validation --skip-updates` to confirm the builder accepts the data.
4. Follow [change-guide.md](./change-guide.md) for linking rules.
