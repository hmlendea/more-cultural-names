# Flow: build and packaging

```mermaid
flowchart TD
    A[build.sh PATCH?] --> B[Version YY.DDD.PATCH + checksum]
    B --> C{--skip-updates?}
    C -->|no| D[update-builder.sh + update-vanilla-files.sh]
    C -->|yes| E{--skip-validation?}
    D --> E
    E -->|no| F[validate-data.sh]
    F -->|output| G[exit 1]
    F -->|empty| H[per edition]
    E -->|yes| H
    H --> I{checksum matches out/?}
    I -->|yes| J[skip edition]
    I -->|no| K[builder run]
    K -->|no out dir| L[exit 200]
    K --> M[copy extras + zip + checksum]
    J --> N{more editions?}
    M --> N
    N -->|yes| H
    N -->|no| O[count-localisations.sh + print version]
```

Causal notes: builder version in the checksum is read **before** refresh, so a builder update alone may not invalidate editions until the next run/patch bump; `extras/` and snapshot changes are likewise invisible to reuse. Zip contents: `<ID>/` always, `<ID>.mod` except Civ5. Outputs are consumed by the external release step, never uploaded by this flow.
