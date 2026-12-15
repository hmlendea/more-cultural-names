# Concurrency and scheduling

Everything is sequential by design; there is no scheduler, queue, lock, or daemon in the repository.

- `build.sh` iterates the 26 editions serially into one shared `out/`, which keeps checksum/reuse logic trivial at the cost of wall-clock time. Disk I/O over XML/snapshots dominates.
- Store workflows declare `max-parallel: 1`: Steam (21 editions) and Nexus (25 editions) upload one edition at a time, which also avoids Steam auth rate-limiting. A failed edition does not block later ones.
- `pages.yml` uses concurrency group `pages` with `cancel-in-progress: false` — deploys queue rather than cancel.
- `gather-names.sh` is the only intra-script parallelism: per-variant API lookups run as background jobs, then `wait`.
- Triggers are event-based only: pushes/PRs/manual dispatch (validate/build/pages), tags `v*.*.*` and manual dispatch (stores). No cron anywhere in `.github/workflows/`.
- Local runs: never run two builds/snapshot refreshes concurrently in one tree — they share `out/`, `.builder/`, and mutate `vanilla/` in place with no locking.
