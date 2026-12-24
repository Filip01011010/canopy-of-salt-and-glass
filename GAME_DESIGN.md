            # Canopy of Salt & Glass — Game Design & Architecture Spec

            - **Era & Setting**: 3400 CE — Post-Flood Solarpunk Vertical Archipelagos
            - **Genre**: Stylized 3D Open-Zone Narrative RPG + Social Life-Simulation & Mystery Exploration (Android-First)
            - **Engine**: [Chronicle Engine](https://github.com/Filip01011010/chronicle-engine) `v0.1.0` (Zero-Dep Rust 5-Layer World-Graph Core + Godot 4.7.2-stable GL Compatibility)
            - **Android Package**: `com.chronicleengine.saltglass`

            ## Core Pillars
            - **Dual-Rhythm Mobile Play**: Rewarding both 5-minute daily check-ins (NPC chats, time-slot errands, rumor ripples, quick-save anywhere) and 30-minute deep dives (zone exploration, multi-clue lore mysteries, faction crises).
            - **Ethical Monetization**: Zero forced interstitials, zero pay-to-win, zero energy walls; strictly optional rewarded convenience ads capped at 2/day + cheap **\$1.99–\$2.99 Remove Ads Forever** IAP + future full Region Expansion Chapters.
            - **Visual Identity**: Vibrant sunlit cel-shaded turquoise water, lush vertical greenery, salvaged glass skyscraper crowns, warm mycelium walkways, glowing bioluminescent reefs.
            - **Theme-Specific Choices**: Non-violent solarpunk exploration balancing living biotech stewardship against salvaged Old-World silicon archives.

            ## World-Graph Configuration (`world/world.json`)
            - **Custom Multi-Axis Social Stats**: `harmony, trust, ingenuity, eco_stewardship, warmth`
            - **Enabled Tier-3 Mechanics Modules**: `Mod_Skiff_And_Glider, Mod_Diving_Salvage, Mod_Bio_Crafting, Mod_Ecology_Web`
            - **Starter Cast**:
            - **Elder Sable** (`elder_sable`) — *Reef Council Speaker* (reef_keepers): Graceful botanist guarding the canopy's living architecture—carrying a quiet secret to keep the archipelago alive.
- **Lin Maris** (`artificer_lin`) — *Solar Glider Artificer* (salvage_guild): Inventive diver obsessed with merging pre-flood optics and living cellulose.
- **Archive Node Echo-Seven** (`echo_seven`) — *Autonomous Oceanographic AI* (deep_archive): Patient millennia-old stewardship intelligence maintaining seed banks beneath the sea.

            ## Signature Silent Lore-Triggered Quests (Zero Dialogue Required)
            - **Awakening of the Archive Whale** (`silent_archive_whale_song`, lore `whale_acoustic_protocol`): As the third rooftop wind-chime resonates across the sunset swell, the ocean parts—an ancient, coral-encrusted Archive Whale surfaces silently, opening its golden library hatch!
- **The Violet Blight Hatch** (`silent_kelp_blight_trigger`, lore `taboo_kelp_blight`): Following the marker's warning, you deliberately shear the kelp at high sun—the bloom parts to reveal a buried Old-World fiber conduit leading to the Sunken Atrium.

            ## Seeded Dormant Plot Twist
            - **The Living Silicon Pact** (`twist_sable_echo_symbiosis`, hidden edge `elder_sable -> echo_seven`): A holographic coral blueprint shimmers across the Atrium dome: Elder Sable—fiercest defender of natural purity—has been secretly partnering with Archive AI Echo-Seven for twenty years to keep the archipelago's reefs from dying!

            ## Next Production Milestones
            1. Build 3D Mangrove Terrace, Glass Spire Rooftops, Luminous Kelp Reef, and Sunken Atrium zones with vertical gliding.
2. Implement solar-wing gliding (`ModSkiffAndGlider`), rooftop wind-chime acoustic puzzle (`ModAcousticChime`), and reef ecology web.
3. Expand NPC cast to 20+ Reef Keepers, Salvage Artificers, divers, and autonomous Archive AI personas.
4. Author 8+ ecological & acoustic silent lore quests (including the surfacing 3D Archive Whale sequence).
