            # Conversation Handoff — Canopy of Salt & Glass

            - **Antigravity Project**: `Game 2: Canopy of Salt & Glass`
            - **Game Repository**: `https://github.com/Filip01011010/canopy-of-salt-and-glass`
            - **Shared Engine Repository**: `https://github.com/Filip01011010/chronicle-engine` (pinned at `v0.1.0` in `addons/chronicle_engine/VERSION`)

            ## Current State (Already Working & Verified)
            - Standalone Godot 4.7.2 project with live native Rust GDExtension (`ChronicleWorldNode`) pre-bundled for Linux `x86_64`, Android `arm64-v8a`, and Android `armeabi-v7a` inside `addons/chronicle_engine/`.
            - Playable 3D vertical slice hub (`scenes/main.tscn`, `scripts/game_main.gd`) using game-specific stylized shaders, touch controller, Android GPU quality scaler, and ethical monetization singleton.
            - Validated 5-layer World Cartridge (`world/world.json`) and passing live Godot 4.7.2 + Rust end-to-end test (`tests/run_game_tests.gd`).
            - Engine updates: run `./scripts/update_chronicle_engine.sh <version>` whenever a new `chronicle-engine` release ships.

            ## Immediate Next Tasks for This Game's Dedicated Conversation
            1. Build 3D Mangrove Terrace, Glass Spire Rooftops, Luminous Kelp Reef, and Sunken Atrium zones with vertical gliding.
2. Implement solar-wing gliding (`ModSkiffAndGlider`), rooftop wind-chime acoustic puzzle (`ModAcousticChime`), and reef ecology web.
3. Expand NPC cast to 20+ Reef Keepers, Salvage Artificers, divers, and autonomous Archive AI personas.
4. Author 8+ ecological & acoustic silent lore quests (including the surfacing 3D Archive Whale sequence).
