# Behaviour: play with the mod

Player-facing behaviour, as far as this repository evidences it (in-game selection is the host game's, implemented by the external builder's output):

- Install/subscribe to the edition matching your game + companion mods (Steam Workshop / Nexus Mods / manual zip into the game's mod directory; see `README.md` installation badges and `pages/`).
- Enable it (with its declared dependencies, where the builder emitted `--dep` entries, loaded in the dependency's expected order).
- Place names then vary by the controlling culture/faction/language via fallback chains (`FallbackLanguages`, `FallbackLocations` resolved by the builder into per-game localisation).
- Save-game compatible: adding/removing the mod does not break saves (`README.md` compatibility table). Works on Windows/Linux/macOS and via Steam Play.
- Wrong-looking names most often mean: wrong edition for the installed companion mod, load-order problem, or a missing canonical link — all diagnosed by validation upstream, not in-game.
