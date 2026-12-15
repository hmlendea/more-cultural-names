# Flow: validation

```mermaid
sequenceDiagram
    participant U as Maintainer / CI
    participant V as validate-data.sh
    participant X as languages.xml + locations.xml (+ unused-data)
    participant S as vanilla/ snapshots + local installs
    participant H as common/games helpers
    U->>V: bash scripts/validate-data.sh | tr '\0' '\n'
    V->>X: xmlstarlet extract IDs, fallbacks, referenced languages
    V->>V: build O(1) normalised maps (LOC/UNUSED/CK/VALUE/DEFAULT)
    V->>S: diff GameId sets vs snapshots (missing + surplus)
    V->>H: dispatch Civ5/EU5/HOI4/IR/Vic3 checks
    H-->>V: diagnostics
    V-->>U: empty stdout (pass) or diagnostic lines (fail at caller)
```

1. **Collect:** language/location IDs, unlinked IDs, referenced `Name/@language`, fallback targets, CK game IDs, name values, default-name comments.
2. **Index:** associative maps keyed by lower-cased ID with `_`/`-` stripped (CK map also strips the 2-char title prefix), mirroring `name_normalisation.sh` semantics.
3. **Check:** duplicates (IDs + external IDs); dangling references/fallbacks; per-game bidirectional link diffs — CK titles skip `_color` and excluded prefixes and resolve default names via last-definition-wins localisation maps (Windows-1252 transcoded when detected); language links via culture/`name_list` sets.
4. **Report:** stdout only, exit 0. `build.sh`/CI fail on non-empty captured output.

Branches/failures: absent local dirs skip their checks silently; IR/HOI4 missing-location checks are commented out; a stale snapshot presents identically to a data bug (refresh first when in doubt). See [testing.md](../testing.md).
