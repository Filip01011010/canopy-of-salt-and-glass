# Canopy of Salt & Glass — Canonical Lore & Reactive Consistency Database (v2.0)

This directory (`lore/`) is the **Single Source of Truth** and **Automated Consistency Verification Database** for *Canopy of Salt & Glass* (`3400 CE — Post-Flood Solarpunk Vertical Archipelagos`).

## Directory Layout

| Path | Role |
|---|---|
| `lore/db/theme_and_canon.json` | Core theme, visual/audio pillars, Pelagic Tide calendar, 4 time slots, protagonist canon, glossary, and enforced canon invariants (`INV_*`). |
| `lore/db/timeline_and_backstory.json` | 7 Ages, 28 dated historical events (2075–3400 CE), 34 Lore Graph nodes, and 18 myth-vs-truth (`believes_distortion_of`, `foreshadows`, `contradicts`) edges. |
| `lore/db/realm_and_locations.json` | The Pelagic Crown realm, 6 vertical strata, 8 regions, 38 interconnected locations (including 9 hidden discovery zones), and 7 reactive public transit routes. |
| `lore/db/factions.json` | 6 major factions with founding dates, leaders, HQs, ethos, core truths, blind spots, diplomacy matrix, and rank ladders. |
| `lore/db/vehicles.json` | 24 traversal craft & public transportation systems (gliders, skiffs, submersibles, stealth current-gliders, bio-dirigibles, cable gondolas, diving lifts, and Archive Whales). |
| `lore/db/npcs.json` | 42 reactive named NPCs with 4-slot schedules, 5-axis initial stats, `reactive_profile` behavior matrices (ally, alienated fallback, crisis schedule override), and 42 social graph edges. |
| `lore/db/enemies_and_hazards.json` | 34 non-violent threats: ecological anomalies, ambient hazards, rogue constructs, pelagic fauna, Syndicate tactical units, and 7 apex bosses (including 2 optional super-bosses). |
| `lore/db/items_and_crafting.json` | 56 canonical tools, acoustic gear, social gifts, faction credentials, bio-materials, legendary relics, and DAG-verified crafting recipes. |
| `lore/db/quests_and_story.json` | 5-Act campaign + **115 quests (~87+ hours)** spanning Main Storyline, Faction Arcs, **20 Lore-Driven Quests**, **23 NPC Status-Driven Quests**, **18 Discovery-Driven Quests**, Side Tasks, **12 Plot Twists**, and **6 Endings**. |
| `lore/db/reactive_world_events.json` | **20 Dynamic Surprise Events**, **10 Systemic World Mutation Rules**, **5 NPC Behavioral Posture Tiers**, and **10 Verified Anti-Soft-Lock Continuity Contracts**. |
| `lore/db/dialogues.json` | **20 multi-node branching NPC dialogue trees** covering all 6 factions, Archive AIs, `[Lore]` checks, `[Status]` branches, and Act V resolutions. |
| `lore/db/gameplay_systems.json` | Chronicle Engine 5-layer mapping, 5 quest trigger paradigms, 5 social axes, 9 world vars, 4 Tier-3 modules, 15 action verbs, ripple rules, and dual-rhythm mobile loops. |
| `lore/verify_lore.py` | Zero-dependency Python 3 consistency verifier checking foreign keys, graph connectivity, DAGs, canon guardrails, lore-driven sequences, continuity contracts, playtime floor, and `world/world.json` sync. |
| `lore/compile_world.py` | Compiles all 12 canonical JSON files in `lore/db/` deterministically into the live Rust Chronicle Engine `world/world.json` cartridge (verified 0 errors / 0 warnings via `chronicle-cli lint`). |
| `lore/generate_bible.py` | Deterministically renders `lore/LORE_BIBLE.md` from `lore/db/*.json` only after all verification suites pass. |
| `lore/LORE_BIBLE.md` | Complete human-readable Master Lore Bible generated directly from `lore/db/`. |

## Workflow & Verification Commands

```bash
# 1. Run full consistency & world/world.json sync verification
python3 lore/verify_lore.py --summary

# 2. Compile lore/db/*.json -> live Chronicle Engine world/world.json cartridge
python3 lore/compile_world.py

# 3. Query any canonical entity ID and inspect all cross-references across databases
python3 lore/verify_lore.py --lookup elder_sable
python3 lore/verify_lore.py --lookup silent_orbital_zenith_ping
python3 lore/verify_lore.py --lookup cont_05_halite_caldera_access

# 4. Export machine-readable audit report (ideal for CI checks)
python3 lore/verify_lore.py --json-report

# 5. Regenerate LORE_BIBLE.md after updating any JSON file in lore/db/
python3 lore/generate_bible.py
```

## Consistency Guarantees Enforced by `verify_lore.py`
1. **Zero Broken Foreign Keys** across all 11 canonical JSON databases.
2. **Symmetric, 100% Connected Realm Graph** across all 38 locations + 7 transit routes.
3. **Acyclic Progression** for crafting recipes and all 115 quest prerequisite DAGs.
4. **Lore-Driven Quest Integrity**: Every `lore_driven_quest` specifies valid diegetic `required_lore_clues`, exact in-world `activation_steps` (`verb`, `item`, `location`, `time_slot`), and intentional vs. accidental narration.
5. **NPC Status & Continuity Safety**: Every `npc_status_quest` specifies valid social/world triggers and `continuity_policy`; every `continuity_contract` guarantees distinct fallback NPCs so alienating any character never soft-locks the main storyline.
6. **Discovery & Surprise Integrity**: Every `discovery_quest`, `surprise_event`, and `world_mutation_rule` resolves against valid locations, vehicles, time slots, items, and NPCs.
7. **Solarpunk Canon Guardrails & Live Cartridge Sync**: Enforces zero lethal violence/magic (`INV_NON_VIOLENT_SOLARPUNK`, `INV_NO_MAGIC_HARD_BIOTECH`), playtime `>= 50.0 hours`, and zero drift with `world/world.json`.
