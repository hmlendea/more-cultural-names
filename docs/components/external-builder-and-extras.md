# Component: external builder and extras

## Builder

`scripts/update-builder.sh` downloads the latest `hmlendea/more-cultural-names-builder` release (`linux-x64` zip) to `.builder/` with `version.txt`; invocation and per-edition arguments are documented in [api-reference/build.md](../api-reference/build.md). The builder owns: per-game file layouts, descriptor generation, localisation emission, language/location fallback resolution, landed-titles application. This repository evidences only its CLI surface and its output-directory existence check (exit 200) — semantics beyond that are external (see [ambiguities-and-open-questions.md](../ambiguities-and-open-questions.md)).

## Extras overlays

`extras/<GAME>/` (26 edition directories) is copied verbatim over builder output (`cp -rf extras/<GAME>/* out/<GAME>/`) before zipping: thumbnails (required by the Steam workflow at `<mod_dir_name>/thumbnail.png`), fonts, fixes, and other edition files. Overlays are tracked editorial content but are **outside** the build checksum — change them with a patch bump or cache deletion. `assets/` (covers/compatibility graphics) is presentation only and is never copied into packages.
