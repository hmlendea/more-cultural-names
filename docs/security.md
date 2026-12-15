# Security (supplement)

Complements root-level guidance in [README.md](../README.md) (there is no root `SECURITY.md`). No personal data is processed into mod artefacts; the attack surface is supply-chain and credential handling.

## Trust boundaries

- **Downloaded builder binary:** `scripts/update-builder.sh` fetches the latest `hmlendea/more-cultural-names-builder` release (`linux-x64.zip`) via `curl`/`wget` with no digest/signature verification, then `build.sh` executes it. Acceptable only in maintainer/CI contexts that already trust that repository; a compromised release executes with runner privileges.
- **Third-party Actions:** `actions/checkout` (v2 in validate/build, v4 in pages), `hmlendea/steam-workshop-update@latest` (mutable ref), `Nexus-Mods/upload-action@v1.0.0-beta.11` (pinned), Pages actions (v3/v5). Mutable refs are the weakest link.
- **Store secrets:** `STEAM_USERNAME`, `STEAM_PASSWORD`, `STEAM_2FASEED`, `NEXUSMODS_API_KEY` exist only as Actions secrets; never hard-code, echo, or commit them. Steam 2FA seed handling follows the upload action's own model — treat the seed secret as a full credential.
- **Local filesystem:** `paths.sh` probes `HOME`-relative Steam/Paradox trees; snapshot scripts read (and `prepare-landed-titles.sh` rewrites) files under them. Run scripts only against installations you intend to read/mutate.
- **External data APIs:** `gather-names.sh` queries GeoNames (username embedded in script as a free-tier identifier), Wikidata, and `exonyms.nucilandia.ro`; responses are treated as editorial input and sorted into XML, so review generated entries before committing.

## Mitigations in place / recommended

Secrets via Actions only; `pages.yml` grants least-privilege permissions (`contents: read`, `pages: write`, `id-token: write`) with a dedicated concurrency group; store uploads are serialised (`max-parallel: 1`) which also rate-limits auth. Recommended when touching workflows: pin the Steam action to a commit SHA, verify builder downloads, and rotate store secrets after any suspected log exposure.
