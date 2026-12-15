# Documentation maintenance

- Root documents (`README.md`, `ARCHITECTURE.md`, `pages/`) and this `docs/` tree are maintained together: when scripts, editions, matrices, or schemas change, update the affected files in the same change (see [change-guide.md](./change-guide.md)).
- Counts in `docs/INDEX.md`, `data-model.md`, and `configuration.md` (languages, locations, names, editions, matrix sizes) are point-in-time; recount before quoting them (`grep -c '<Language>' languages.xml`, etc.).
- `docs/INDEX.md` is the catalogue: add every new file there with a one-line description, grouped as in the current catalogue.
- Do not duplicate root `ARCHITECTURE.md`/`SECURITY.md` content under `docs/`; elaborate and link instead ([architecture.md](./architecture.md), [security.md](./security.md)).
- Verify every repository-relative link resolves before committing; links in `docs/` are relative to `docs/`, in root files relative to root.
- Record unresolved questions in [ambiguities-and-open-questions.md](./ambiguities-and-open-questions.md) rather than guessing in prose.
- Owner: repository maintainers. Review date lives in `docs/INDEX.md`.
