# Flow: release publication

```mermaid
sequenceDiagram
    participant M as Maintainer (external step)
    participant R as GitHub Release vX.Y.Z
    participant GH as GitHub Actions
    participant ST as Steam Workshop
    participant NX as Nexus Mods
    M->>R: create release, attach mcn_<GAME>_<VERSION>.zip (26 editions)
    M->>GH: push tag v*.*.* (or manual Nexus dispatch with tag)
    GH->>R: wget asset by matrix GAME + version (serial)
    GH->>ST: upload extracted dir + thumbnail (21 editions)
    GH->>NX: upload zip (25 editions, all but HOI4RT56)
```

Preconditions/failure points: release and assets must exist before the tag-triggered jobs run (download 404 otherwise); asset naming must match exactly; Steam needs `thumbnail.png` inside the extracted mod dir (from `extras/`); secrets must be configured. Jobs are serial (`max-parallel: 1`) and independent per edition — re-run the workflow to retry one edition. Nothing here rebuilds content: stale assets publish stale mods.
