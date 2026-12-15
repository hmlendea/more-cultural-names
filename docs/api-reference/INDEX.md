# Script and workflow reference index

This repository has no HTTP API, controllers, authentication schemes, or rate limiting. Its public surface is (a) shell script entry points with CLI contracts, and (b) GitHub Actions workflows. Each script below is documented like an endpoint: invocation, inputs, outputs, exit behaviour, errors, and flow links.

## Summary

| Invocation | Type | Purpose | Document |
|---|---|---|---|
| `bash scripts/build.sh [PATCH] [--skip-updates] [--skip-validation]` | Script | Build/zip all 26 editions | [build.md](./build.md) |
| `bash scripts/validate-data.sh` | Script | Validate data+links; empty stdout = pass | [validate-data.md](./validate-data.md) |
| `bash scripts/update-vanilla-files.sh` | Script | Refresh `vanilla/` snapshots | [update-vanilla-files.md](./update-vanilla-files.md) |
| `bash scripts/gather-names.sh NAME [--geonamesid ID] [--wikidataid ID]` | Script | Print `LocationEntity` draft | [gather-names.md](./gather-names.md) |
| `bash scripts/prepare-landed-titles.sh FILE GAME` | Script | In-place landed-titles → XML names | [prepare-landed-titles.md](./prepare-landed-titles.md) |
| `update-builder.sh` · `count-localisations.sh` · `get-unlinked-languages.sh` · `get-uniq-characters.sh` · `fixes/fix-gmh-names.sh` · `update-location-links/*.sh` | Scripts | Maintenance/reporting | [maintenance-scripts.md](./maintenance-scripts.md) |
| `.github/workflows/validate.yml` | Workflow | CI: data validation + shellcheck | [workflows.md](./workflows.md) |
| `.github/workflows/build.yml` | Workflow | CI: validate + download builder + build | [workflows.md](./workflows.md) |
| `.github/workflows/pages.yml` | Workflow | Deploy `pages/` to GitHub Pages | [workflows.md](./workflows.md) |
| `.github/workflows/steam-workshop.yml` | Workflow | Publish 21 editions to Steam (tag) | [workflows.md](./workflows.md) |
| `.github/workflows/nexus-mods.yml` | Workflow | Publish 25 editions to Nexus (tag/manual) | [workflows.md](./workflows.md) |
| `.builder/MoreCulturalNamesBuilder --lang … --loc … --game …` | External binary | Emit one edition | [build.md](./build.md) |

Related: [flows/](../flows/build-and-packaging.md), [components/](../components/shell-automation.md), [data-model.md](../data-model.md). Auth: only store-workflow secrets (see [security.md](../security.md)); script "auth" is local filesystem access.
