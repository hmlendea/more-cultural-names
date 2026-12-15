# Logging and observability

There is no logging framework, log level scheme, structured fields, correlation/tracing, sinks beyond the terminal/CI log, retention, sampling, or audit channel. This file records that absence so future agents do not search for one.

| Aspect | Repository reality |
|---|---|
| Framework / config | None. Plain `echo`/`printf` in shell scripts; GitHub Actions job logs are the only retained record. |
| Levels | Ad hoc prefixes only: `[ERROR]` (`gather-names.sh`), `> INFO:` / `> ERROR:` (build edition reuse/failure), bare diagnostic lines prefixed ` > ` (validation). |
| Channels | Validation diagnostics → stdout (contract: empty = pass; adding output breaks callers). Per-game counts → stderr in `count-localisations.sh` so stdout stays parseable. Errors in `gather-names.sh` → stderr. Everything else → stdout. |
| Correlation | None. A CI run is identified by workflow/job/edition name in the Actions UI. |
| Sinks / retention | Terminal and CI job logs only; no files written except build output/checksums. |
| Redaction | No personal data is logged by design; Steam/Nexus secrets are referenced as `${{ secrets.* }}` and never echoed (see [security.md](./security.md)). |
| Performance | Negligible; scripts are I/O-bound over large text/XML files. `gather-names.sh` runs API lookups in parallel background jobs and `wait`s. |

To diagnose: run the script locally from the repository root and read stdout/stderr; in CI open the failing job's log. Do not add stdout output to `validate-data.sh` (see [testing.md](./testing.md)).
