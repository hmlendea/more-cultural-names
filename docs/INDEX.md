# More Cultural Names documentation

More Cultural Names is a data-centric mod repository: two canonical XML catalogues (`languages.xml`, `locations.xml`) hold language identities and culturally contextual place names, shell scripts validate them against tracked game/mod snapshots, and an external builder binary projects them into 26 game/mod editions (Civ5, CK2, CK3, EU5, HOI4, Imperator: Rome, Vic3 families) that players load as static mod files. No resident service exists; every entry point is a finite batch script or a GitHub Actions workflow.

Last reviewed: 2026-12-15. Owner: repository maintainers. Coverage: all tracked scripts, workflows, canonical data, `vanilla/` snapshots, `extras/` overlays, `assets/`, and `pages/` inspected against implementation. Root documents: [ARCHITECTURE.md](../ARCHITECTURE.md), [README.md](../README.md), [LICENSE](../LICENSE). There is no root `SECURITY.md`, `ROADMAP.md`, or `PRIVACY.md`; see [ambiguities-and-open-questions.md](./ambiguities-and-open-questions.md).

## Start here

- New contributor: [quick-start.md](./quick-start.md), then [repository-overview.md](./repository-overview.md)
- Editing names/languages: [data-model.md](./data-model.md), [change-guide.md](./change-guide.md)
- Building a release: [build-and-deployment.md](./build-and-deployment.md), [flows/build-and-packaging.md](./flows/build-and-packaging.md)

## Deep dive

- Component owners: [components/](./components/canonical-data.md), [architecture.md](./architecture.md), [invariants.md](./invariants.md)
- Debuggers: [flows/](./flows/validation.md), [troubleshooting.md](./troubleshooting.md), [error-handling.md](./error-handling.md)

## Catalogue

| File | Description |
|---|---|
| [quick-start.md](./quick-start.md) | Prerequisites and first validation/build from the repository root |
| [repository-overview.md](./repository-overview.md) | Purpose, scope, boundaries, entry points |
| [repository-structure.md](./repository-structure.md) | Source tree layout and module organisation |
| [architecture.md](./architecture.md) | Elaboration of root `ARCHITECTURE.md` (not a copy) |
| [data-model.md](./data-model.md) | `Language`/`LocationEntity` schema, counts, relationships |
| [configuration.md](./configuration.md) | Paths, flags, edition catalogue, secrets, precedence |
| [build-and-deployment.md](./build-and-deployment.md) | Build, packaging, release hand-off, distribution |
| [testing.md](./testing.md) | Validation-as-test contract, shellcheck, gaps |
| [error-handling.md](./error-handling.md) | Diagnostic/exit-status taxonomy and recovery |
| [logging.md](./logging.md) | Stdout/stderr-only observability; no logging framework |
| [security.md](./security.md) | Trust boundaries, secrets, downloaded-builder risk |
| [dependencies.md](./dependencies.md) | System tools, external builder, Actions, game hosts |
| [integrations.md](./integrations.md) | GitHub Releases, Steam Workshop, Nexus Mods, Pages, data APIs |
| [state-and-persistence.md](./state-and-persistence.md) | Tracked data vs ignored caches (`out/`, `.builder/`) |
| [concurrency-and-scheduling.md](./concurrency-and-scheduling.md) | Serial builds/uploads; no scheduler in-repo |
| [invariants.md](./invariants.md) | Contracts that must remain true |
| [design-decisions.md](./design-decisions.md) | Canonicalisation, shell pipeline, external builder, release assets |
| [change-guide.md](./change-guide.md) | Safe procedures: data edit, new edition, new game family |
| [troubleshooting.md](./troubleshooting.md) | Symptom → cause → remedy |
| [faq.md](./faq.md) | Short answers to recurring questions |
| [ambiguities-and-open-questions.md](./ambiguities-and-open-questions.md) | Stale counts, gaps, unverified builder semantics |
| [documentation-maintenance.md](./documentation-maintenance.md) | Keeping `docs/` and root documents current |
| [api-usage-examples.md](./api-usage-examples.md) | Worked CLI invocations with expected output shape |
| [api-reference/INDEX.md](./api-reference/INDEX.md) | Entry-point (script/workflow) reference index |
| [api-reference/build.md](./api-reference/build.md) | `build.sh` and builder-binary CLI contract |
| [api-reference/validate-data.md](./api-reference/validate-data.md) | `validate-data.sh` inputs, outputs, exit contract |
| [api-reference/update-vanilla-files.md](./api-reference/update-vanilla-files.md) | Snapshot refresh inputs and outputs |
| [api-reference/gather-names.md](./api-reference/gather-names.md) | Name-gathering script flags and API inputs |
| [api-reference/prepare-landed-titles.md](./api-reference/prepare-landed-titles.md) | Landed-titles conversion behaviour |
| [api-reference/maintenance-scripts.md](./api-reference/maintenance-scripts.md) | Builder refresh, counting, reporting, and fix scripts |
| [api-reference/workflows.md](./api-reference/workflows.md) | All five GitHub Actions workflows |
| [behaviour/edit-and-validate-data.md](./behaviour/edit-and-validate-data.md) | Contributor-facing behaviour: edit, validate, inspect gaps |
| [behaviour/build-and-release.md](./behaviour/build-and-release.md) | Maintainer-facing behaviour: build, package, publish |
| [behaviour/play-with-the-mod.md](./behaviour/play-with-the-mod.md) | Player-facing behaviour: install, enable, save compatibility |
| [components/canonical-data.md](./components/canonical-data.md) | `languages.xml` / `locations.xml` deep dive |
| [components/shell-automation.md](./components/shell-automation.md) | Top-level scripts and shared helpers |
| [components/game-family-helpers.md](./components/game-family-helpers.md) | `scripts/common/games/` and `scripts/update-location-links/` |
| [components/external-builder-and-extras.md](./components/external-builder-and-extras.md) | Builder CLI contract and `extras/` overlays |
| [components/reference-snapshots.md](./components/reference-snapshots.md) | `vanilla/` snapshot generation and use |
| [components/publication-and-pages.md](./components/publication-and-pages.md) | Workflows, store matrices, `pages/`, `assets/` |
| [flows/validation.md](./flows/validation.md) | End-to-end validation flow |
| [flows/build-and-packaging.md](./flows/build-and-packaging.md) | End-to-end build/packaging flow |
| [flows/snapshot-refresh.md](./flows/snapshot-refresh.md) | Refreshing `vanilla/` from local installations |
| [flows/release-publication.md](./flows/release-publication.md) | GitHub Release → Steam/Nexus publication |
| [flows/add-language-or-location.md](./flows/add-language-or-location.md) | Adding/link­ing a language or location |
| [flows/gather-names.md](./flows/gather-names.md) | Gathering names for a new location from external APIs |
