# Canopy of Salt & Glass

> Glide between bio-engineered mangrove spires, heal luminous reefs, and awaken drowned pre-flood archives.

**Era**: 3400 CE — Post-Flood Solarpunk Vertical Archipelagos  
**Powered by**: [Chronicle Engine](https://github.com/Filip01011010/chronicle-engine) (`v0.1.0` — Rust 5-Layer World-Graph Core + Godot 4.7.2-stable Android 3D)

## Quick Start
```bash
# Run live Godot 4.7.2 + Native Rust GDExtension tests
godot --headless --path . -s res://tests/run_game_tests.gd

# Export signed Android APK (arm64-v8a & armeabi-v7a with embedded Rust core)
godot --headless --path . --export-debug "Android" build/canopy-of-salt-and-glass-debug.apk

# Pull a newer Chronicle Engine release when ready
./scripts/update_chronicle_engine.sh v0.2.0
```

See [`GAME_DESIGN.md`](GAME_DESIGN.md) for the full design spec, [`HANDOFF.md`](HANDOFF.md) for active milestones, and [`lore/LORE_BIBLE.md`](lore/LORE_BIBLE.md) (backed by [`lore/db/`](lore/db/) and `python3 lore/verify_lore.py`) for the canonical 87+ hour Reactive Lore & Consistency Database.
