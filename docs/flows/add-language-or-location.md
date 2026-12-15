# Flow: add a language or location

```mermaid
flowchart LR
    A[Discover gap] --> B[Draft names]
    B --> C[Insert into canonical XML]
    C --> D[Link GameIds + fallbacks]
    D --> E[validate-data.sh]
    E -->|diagnostics| D
    E -->|empty| F[Smoke build + inspect out/]
```

1. **Discover:** `get-unlinked-languages.sh` (culture IDs in games missing from `languages.xml`); validation "missing" diagnostics (missing titles, surplus links); `count-localisations.sh` coverage figures.
2. **Draft:** `gather-names.sh` for a new place (GeoNames/Wikidata/exonyms), `prepare-landed-titles.sh` for bulk CK titles, or hand-author. Location IDs derive from default names via `nameToLocationId` — match that normalisation or validation's search maps will not find your record.
3. **Insert/link:** `Language` needs resolvable fallbacks; `LocationEntity` needs per-game `GameId`s (comment = upstream default name) and `Name/@language` pointing at canonical language IDs. Move records out of `unused-data/` when activating.
4. **Validate → fix → smoke-build.** For a new game/edition, additionally: paths, snapshot generation, `build-edition` entry, `extras/`, validation branch, store matrices ([change-guide.md](../change-guide.md)).
