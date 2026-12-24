#!/usr/bin/env python3
"""
Generates the human-readable master Lore Bible (`lore/LORE_BIBLE.md`)
deterministically from the verified canonical database (`lore/db/*.json`).

Running this script guarantees zero drift between `lore/db/` and `lore/LORE_BIBLE.md`.
"""

from __future__ import annotations

import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from verify_lore import LoreConsistencyVerifier  # noqa: E402

OUT_PATH = Path(__file__).resolve().parent / "LORE_BIBLE.md"


def build_bible(verifier: LoreConsistencyVerifier, report: dict) -> str:
    theme = verifier.db["theme"]
    timeline = verifier.db["timeline"]
    realm = verifier.db["realm"]
    factions = verifier.db["factions"]["factions"]
    items = verifier.db["items"]["items"]
    vehicles = verifier.db["vehicles"]["vehicles"]
    enemies_db = verifier.db["enemies"]
    npcs_db = verifier.db["npcs"]
    quests_db = verifier.db["quests"]
    reactive_db = verifier.db["reactive"]
    gameplay = verifier.db["gameplay"]
    m = report["metrics"]

    lines: list[str] = []
    w = lines.append

    w(f"# {theme['title']} — Master Lore Bible & Reactive Source of Truth (v2.0)")
    w("")
    w(f"> *{theme['subtitle']}*  ")
    w(
        f"> **Canonical Year**: {theme['calendar_system']['current_pelagic_year']} | "
        f"**Engine**: {gameplay['engine']['name']} `{gameplay['engine']['version']}` | "
        f"**Verified Playtime Budget**: **{m['total_playtime_hours']:.2f} hours** ({m['quests_total']} quests)"
    )
    w("")
    w("> [!IMPORTANT]")
    w(
        f"> This document is **deterministically generated** from the canonical JSON database in `lore/db/` "
        f"via `python3 lore/generate_bible.py` after passing all **{report['checks_passed']} consistency check suites** "
        f"in `python3 lore/verify_lore.py`. Edit `lore/db/*.json` and re-run both scripts to keep canon 100% synchronized."
    )
    w("")

    # Table of Contents
    w("## Table of Contents")
    w("1. [Theme, Aesthetic Pillars & Canon Invariants](#1-theme-aesthetic-pillars--canon-invariants)")
    w("2. [Backstory, Canonical Timeline (2075–3400 CE) & Lore Graph](#2-backstory-canonical-timeline-20753400-ce--lore-graph)")
    w("3. [The Realm: The Pelagic Crown (8 Regions, 38 Locations & 7 Transit Routes)](#3-the-realm-the-pelagic-crown-8-regions-38-locations--7-transit-routes)")
    w("4. [Factions & Geopolitics (6 Factions)](#4-factions--geopolitics-6-factions)")
    w("5. [Vehicles & Public Transportation Systems (24 Craft)](#5-vehicles--public-transportation-systems-24-craft)")
    w("6. [Reactive Cast of Characters & Social Graph (42 NPCs, 42 Relations)](#6-reactive-cast-of-characters--social-graph-42-npcs-42-relations)")
    w("7. [Enemies, Ecological Anomalies, Rogue Constructs & 7 Apex Bosses (34 Entries)](#7-enemies-ecological-anomalies-rogue-constructs--7-apex-bosses-34-entries)")
    w("8. [Items, Tools, Gifts, Credentials & Relics (56 Entries)](#8-items-tools-gifts-credentials--relics-56-entries)")
    w("9. [Story Spine, All 5 Quest Paradigms (115 Quests), 12 Twists & 6 Endings](#9-story-spine-all-5-quest-paradigms-115-quests-12-twists--6-endings)")
    w("10. [Reactive World Engine: Surprise Events, World Mutations, NPC Postures & Continuity Contracts](#10-reactive-world-engine-surprise-events-world-mutations-npc-postures--continuity-contracts)")
    w("11. [Gameplay Systems & Chronicle Engine Integration](#11-gameplay-systems--chronicle-engine-integration)")
    w("")

    # Section 1: Theme
    w("## 1. Theme, Aesthetic Pillars & Canon Invariants")
    w("")
    w(f"- **Central Thesis**: {theme['theme']['central_thesis']}")
    w(f"- **Core Tension**: {theme['theme']['core_tension']}")
    w(f"- **Visual Identity**: {theme['theme']['aesthetic_pillars']['visual_identity']}")
    w(f"- **Audio Identity**: {theme['theme']['aesthetic_pillars']['audio_identity']}")
    w("")
    w("### Protagonist Canon")
    pc = theme["protagonist_canon"]
    w(f"- **Title / Callsign**: {pc['title']} — `{pc['default_callsign']}` ({pc['age_range']})")
    w(f"- **Background**: {pc['background']}")
    w(f"- **Narrative Role**: {pc['narrative_role']}")
    w(f"- **Starting Location & Gear**: `{pc['starting_location']}` with `{', '.join(pc['starting_items'])}`")
    w("")
    w("### Calendar & Four Daily Time Slots")
    w("| Slot ID | Name | Hours | Lighting Palette | Gameplay Signature |")
    w("|---|---|---|---|---|")
    for ts in theme["calendar_system"]["time_slots"]:
        w(f"| `{ts['id']}` | {ts['name']} | {ts['hours']} | {ts['lighting_palette']} | {ts['gameplay_signature']} |")
    w("")
    w("### Enforced Canon Invariants")
    for inv in theme["canon_invariants"]:
        w(f"- **`{inv['id']}`** (*{inv['severity'].upper()}*): {inv['rule']}")
    w("")
    w("### Pelagic Glossary")
    w("| Term | Canonical Meaning |")
    w("|---|---|")
    for g in theme["glossary"]:
        w(f"| **{g['term']}** | {g['meaning']} |")
    w("")

    # Section 2: Timeline & Lore Graph
    w("## 2. Backstory, Canonical Timeline (2075–3400 CE) & Lore Graph")
    w("")
    w("### The Seven Ages")
    w("| Era ID | Era Name | Years (CE) | Summary |")
    w("|---|---|---|---|")
    for era in timeline["eras"]:
        w(f"| `{era['id']}` | **{era['name']}** | {era['start_year_ce']}–{era['end_year_ce']} | {era['summary']} |")
    w("")
    w(f"### Canonical Historical Events ({m['historical_events']} Events)")
    w("| Year (CE) | Event ID | Title | Visibility | Summary |")
    w("|---:|---|---|---|---|")
    for evt in timeline["historical_events"]:
        w(f"| {evt['year_ce']} | `{evt['id']}` | **{evt['title']}** | `{evt['visibility']}` | {evt['summary']} |")
    w("")
    w(f"### Lore Graph Nodes ({m['lore_nodes']} Nodes) & Truth-vs-Myth Edges ({m['lore_edges']} Edges)")
    w("| Lore ID | Kind | Title | Excerpt |")
    w("|---|---|---|---|")
    for ln in timeline["lore_nodes"]:
        w(f"| `{ln['id']}` | `{ln['kind']}` | **{ln['title']}** | *\"{ln['excerpt']}\"* |")
    w("")
    w("**Canonical Distortion & Foreshadowing Edges:**")
    for ed in timeline["lore_edges"]:
        w(f"- `{ed['from']}` —[`{ed['kind']}`]→ `{ed['to']}`: {ed['note']}")
    w("")

    # Section 3: Realm, Locations & Transit Routes
    w("## 3. The Realm: The Pelagic Crown (8 Regions, 38 Locations & 7 Transit Routes)")
    w("")
    w(f"**Overview**: {realm['realm']['geography_overview']}")
    w("")
    w("### Vertical Strata")
    for st in realm["realm"]["vertical_strata"]:
        w(f"- **`{st['id']}` — {st['label']}**: {st['description']}")
    w("")
    locs_by_region = defaultdict(list)
    for loc in realm["locations"]:
        locs_by_region[loc["region_id"]].append(loc)

    for reg in realm["regions"]:
        w(f"### Region: {reg['name']} (`{reg['id']}` — Act {reg['act_unlock']})")
        w(f"- **Dominant Factions**: `{', '.join(reg['dominant_factions'])}` | **Climate**: {reg['climate']}")
        w(f"- **Overview**: {reg['summary']}")
        w("")
        w("| Location ID | Name | Hidden? | Stratum | Elev. | Note | Connections | Description |")
        w("|---|---|:---:|---|---:|---|---|---|")
        for loc in locs_by_region[reg["id"]]:
            conns = ", ".join(f"`{c}`" for c in loc["connected_to"])
            hid = "Hidden Discovery" if loc.get("discovery_hidden") else "Charted"
            w(f"| `{loc['id']}` | **{loc['name']}** | {hid} | `{loc['stratum']}` | {loc['elevation_m']}m | `{loc['acoustic_note']}` | {conns} | {loc['description']} |")
        w("")

    w("### Public & Specialized Archipelago Transportation Routes")
    w("| Route ID | Name | Vehicle | Operator | Stops | Active Slots | Disruption Rule |")
    w("|---|---|---|---|---|---|---|")
    for tr in realm.get("transit_routes", []):
        stops = " → ".join(f"`{s}`" for s in tr["stops"])
        slots = ", ".join(f"`{s}`" for s in tr["active_time_slots"])
        w(f"| `{tr['id']}` | **{tr['name']}** | `{tr['vehicle_id']}` | `{tr['operator_faction_id']}` | {stops} | {slots} | `{tr['disruption_condition']}` |")
    w("")

    # Section 4: Factions
    w("## 4. Factions & Geopolitics (6 Factions)")
    w("")
    for fac in factions:
        w(f"### {fac['name']} (`{fac['id']}` — Founded {fac['founded_year_ce']} CE)")
        w(f"- **HQ**: `{fac['headquarters_location_id']}` | **Leader**: `{fac['leader_npc_id']}` | **Primary Axes**: `{', '.join(fac['primary_social_axes'])}`")
        w(f"- **Ethos**: *\"{fac['ethos']}\"*")
        w(f"- **Core Truth**: {fac['core_truth']}")
        w(f"- **Blind Spot**: {fac['blind_spot']}")
        w(f"- **Rank Ladder**: {' → '.join(fac['rank_titles'])}")
        w("")

    # Section 5: Vehicles
    w("## 5. Vehicles & Public Transportation Systems (24 Craft)")
    w("")
    w("| Vehicle ID | Name | Class | Tier | Operable | Transit | Speed | Alt / Depth | Faction | Owner | Lore Summary |")
    w("|---|---|---|---:|:---:|:---:|---:|---|---|---|---|")
    for v in vehicles:
        po = "Player" if v["player_operable"] else "NPC/AI"
        tr = "Public" if v.get("is_public_transit") else "Private"
        env = f"+{v['max_altitude_m']}m / -{v['max_depth_m']}m"
        w(f"| `{v['id']}` | **{v['name']}** | `{v['vehicle_class']}` | T{v['tier']} | {po} | {tr} | {v['max_speed_knots']} kt | {env} | `{v['faction_id']}` | `{v['iconic_owner_npc_id']}` | {v['lore_description']} |")
    w("")

    # Section 6: NPCs
    w("## 6. Reactive Cast of Characters & Social Graph (42 NPCs, 42 Relations)")
    w("")
    w("| NPC ID | Name | Role | Faction | Home | Warm Ally Behavior | Alienated / Continuity Fallback |")
    w("|---|---|---|---|---|---|---|")
    for n in npcs_db["npcs"]:
        rp = n["reactive_profile"]
        w(f"| `{n['id']}` | **{n['name']}** | {n['role']} | `{n['faction_id']}` | `{n['location_id']}` | {rp['warm_ally_behavior']} | {rp['alienated_behavior']} |")
    w("")
    w("### Canonical Social Relation Graph (42 Rumor Ripple Edges)")
    w("| From NPC | To NPC | Relation Kind | Weight | Delay | Visibility |")
    w("|---|---|---|---:|---:|---|")
    for r in npcs_db["relations"]:
        vis = "HIDDEN (Plot Twist)" if r["hidden"] else "Public"
        w(f"| `{r['from_npc']}` | `{r['to_npc']}` | `{r['kind']}` | {r['ripple_weight']} | {r['delay_days']}d | {vis} |")
    w("")

    # Section 7: Enemies
    w("## 7. Enemies, Ecological Anomalies, Rogue Constructs & 7 Apex Bosses (34 Entries)")
    w("")
    w(f"> **Non-Violent Solarpunk Manifesto**: {enemies_db['non_violent_combat_manifesto']}")
    w("")
    w("| Enemy ID | Name | Category | Tier | Habitats | Non-Lethal Resolution | Countermeasures |")
    w("|---|---|---|---:|---|---|---|")
    for e in enemies_db["enemies"]:
        habs = ", ".join(f"`{h}`" for h in e["habitat_locations"])
        cms = ", ".join(f"`{c}`" for c in e["countermeasure_items"])
        w(f"| `{e['id']}` | **{e['name']}** | `{e['category']}` | T{e['threat_tier']} | {habs} | {e['non_lethal_resolution']} | {cms} |")
    w("")

    # Section 8: Items
    w("## 8. Items, Tools, Gifts, Credentials & Relics (56 Entries)")
    w("")
    w("| Item ID | Name | Category | Rarity | Module | Recipe | Description |")
    w("|---|---|---|---|---|---|---|")
    for it in items:
        rec = ", ".join(f"`{r}`" for r in it["crafting_recipe"]) if it["crafting_recipe"] else "Harvested / Unique"
        w(f"| `{it['id']}` | **{it['name']}** | `{it['category']}` | `{it['rarity']}` | `{it['required_module']}` | {rec} | {it['description']} |")
    w("")

    # Section 9: Quests, Twists & Endings
    w("## 9. Story Spine, All 5 Quest Paradigms (115 Quests), 12 Twists & 6 Endings")
    w("")
    w(f"**Verified Playtime Total**: **{m['total_playtime_hours']:.2f} hours ({m['total_playtime_minutes']} minutes)** across **{m['quests_total']} DAG-verified quests** (target minimum: {quests_db['minimum_playtime_hours_target']:.1f} hours).")
    w("")
    w("| Quest Category | Count | Estimated Hours |")
    w("|---|---:|---:|")
    for cat, hrs in m["hours_by_category"].items():
        w(f"| `{cat}` | {m['quests_by_category'][cat]} | {hrs:.2f} hrs |")
    w(f"| **TOTAL** | **{m['quests_total']}** | **{m['total_playtime_hours']:.2f} hrs** |")
    w("")
    w("### Five-Act Campaign Architecture")
    for act in quests_db["acts"]:
        hrs = m["hours_by_act"].get(f"act_{act['act']}", 0.0)
        w(f"- **{act['title']}** (*{hrs:.2f} hrs across Act {act['act']}*): {act['summary']}")
    w("")
    w("### Twelve Seeded Major & Regional Plot Twists")
    for tw in quests_db["plot_twists"]:
        w(f"- **Act {tw['act']} [{tw['scope']}] — {tw['title']}** (`{tw['id']}`, edge `{tw['secret_from_npc']} -> {tw['secret_to_npc']}`, quest `{tw['trigger_quest_id']}`): {tw['reveal_narration']}")
    w("")
    w("### Six Canonical Endings")
    for end in quests_db["endings"]:
        req = end["requirements"]
        w(f"- **{end['title']}** (`{end['id']}` | `reef_health >= {req['min_reef_health']}`, `coalition_unity >= {req['min_coalition_unity']}`): {end['summary']}")
    w("")

    # Split Quest Atlas cleanly by Paradigm for crystal clarity
    quests_by_cat = defaultdict(list)
    for q in quests_db["quests"]:
        quests_by_cat[q["category"]].append(q)

    w(f"### 9.1 Main Storyline ({len(quests_by_cat['main_quest'])} Quests)")
    w("| Quest ID | Act | Mins | Title | Prerequisites | Summary |")
    w("|---|---:|---:|---|---|---|")
    for q in quests_by_cat["main_quest"]:
        pr = ", ".join(f"`{p}`" for p in q["prerequisites"]) if q["prerequisites"] else "None"
        w(f"| `{q['id']}` | {q['act']} | {q['estimated_minutes']} | **{q['title']}** | {pr} | {q['summary']} |")
    w("")

    w(f"### 9.2 Lore-Driven Quests — Zero Dialogue Required ({len(quests_by_cat['lore_driven_quest'])} Quests)")
    w("| Quest ID | Act | Mins | Required Lore Clues | In-World Activation Sequence | Summary |")
    w("|---|---:|---:|---|---|---|")
    for q in quests_by_cat["lore_driven_quest"]:
        clues = ", ".join(f"`{c}`" for c in q["required_lore_clues"])
        steps = " → ".join(f"`{s['verb']}({s['target']}) @ {s['location']}/{s['time_slot']}`" for s in q["activation_steps"])
        w(f"| `{q['id']}` | {q['act']} | {q['estimated_minutes']} | {clues} | {steps} | {q['summary']} |")
    w("")

    w(f"### 9.3 NPC Status-Driven Quests — Continuity-Safe ({len(quests_by_cat['npc_status_quest'])} Quests)")
    w("| Quest ID | Act | Mins | Giver NPC | Status & World Conditions | Continuity Policy / Fallback | Summary |")
    w("|---|---:|---:|---|---|---|---|")
    for q in quests_by_cat["npc_status_quest"]:
        sc = q["status_conditions"]
        cond_parts = [f"`{r['npc_id']}.{r['axis']} {r['op']} {r['value']}`" for r in sc["social_requirements"]]
        cond_parts.extend(f"`{wr}`" for wr in sc["world_state_requirements"])
        alt = f"Fallback: `{q['alternate_unlock_npc_id']}`" if q.get("alternate_unlock_npc_id") else "Exclusive Personal Arc"
        w(f"| `{q['id']}` | {q['act']} | {q['estimated_minutes']} | `{q['giver_npc_id']}` | {'; '.join(cond_parts)} | `{q['continuity_policy']}` ({alt}) | {q['summary']} |")
    w("")

    w(f"### 9.4 Discovery-Driven Quests — Pure Exploration ({len(quests_by_cat['discovery_quest'])} Quests)")
    w("| Quest ID | Act | Mins | Discovery Location & Trigger | Summary |")
    w("|---|---:|---:|---|---|")
    for q in quests_by_cat["discovery_quest"]:
        dt = q["discovery_trigger"]
        trig = f"`{dt['type']}` @ `{dt['location_id']}`" + (f" ({dt['time_slot']})" if dt.get("time_slot") else "")
        w(f"| `{q['id']}` | {q['act']} | {q['estimated_minutes']} | {trig} | {q['summary']} |")
    w("")

    w(f"### 9.5 Faction Arcs ({len(quests_by_cat['faction_quest'])} Quests) & Side / Ripple Tasks ({len(quests_by_cat['side_quest'])} Quests)")
    w("| Quest ID | Act | Category | Mins | Title | Prerequisites | Summary |")
    w("|---|---:|---|---:|---|---|---|")
    for q in quests_by_cat["faction_quest"] + quests_by_cat["side_quest"]:
        pr = ", ".join(f"`{p}`" for p in q["prerequisites"]) if q["prerequisites"] else "None"
        w(f"| `{q['id']}` | {q['act']} | `{q['category']}` | {q['estimated_minutes']} | **{q['title']}** | {pr} | {q['summary']} |")
    w("")

    # Section 10: Reactive World Engine
    w("## 10. Reactive World Engine: Surprise Events, World Mutations, NPC Postures & Continuity Contracts")
    w("")
    w(f"### 10.1 Dynamic Surprise Events ({m['surprise_events']} Events)")
    w("| Event ID | Min Act | Condition | Locations | Trigger | Player Possibilities |")
    w("|---|---:|---|---|---|---|")
    for se in reactive_db["surprise_events"]:
        locs = ", ".join(f"`{l}`" for l in se["locations"])
        ch = " / ".join(c["label"] for c in se["choices"])
        w(f"| `{se['id']}` | {se['act_min']} | `{se['world_condition']}` | {locs} | {se['trigger_description']} | {ch} |")
    w("")

    w(f"### 10.2 Systemic World Mutation Rules ({m['world_mutation_rules']} Rules)")
    w("| Rule ID | World Condition | Affected Zones | Environmental Changes | Gameplay & NPC Reactions |")
    w("|---|---|---|---|---|")
    for wm in reactive_db["world_mutation_rules"]:
        locs = ", ".join(f"`{l}`" for l in wm["affected_locations"])
        w(f"| `{wm['id']}` | `{wm['condition']}` | {locs} | {wm['environment_changes']} | {wm['gameplay_effects']} |")
    w("")

    w(f"### 10.3 Reactive NPC Behavioral Posture Tiers ({m['npc_posture_tiers']} Tiers)")
    w("| Tier ID | Stat Range | Dialogue Tone | World & Perk Reaction | Recovery Path |")
    w("|---|---|---|---|---|")
    for pt in reactive_db["npc_posture_tiers"]:
        w(f"| `{pt['id']}` | `{pt['stat_range']}` | {pt['dialogue_behavior']} | {pt['world_interaction']} | {pt['recovery_path']} |")
    w("")

    w(f"### 10.4 Anti-Soft-Lock Continuity Contracts ({m['continuity_contracts']} Verified Guarantees)")
    w("| Contract ID | Milestone Quest | Primary NPC | Fallback Backup NPCs | Alternate Lore / Discovery Route | Guarantee |")
    w("|---|---|---|---|---|---|")
    for cc in reactive_db["continuity_contracts"]:
        fbs = ", ".join(f"`{f}`" for f in cc["fallback_npc_ids"])
        w(f"| `{cc['id']}` | `{cc['milestone_quest_id']}` | `{cc['primary_npc_id']}` | {fbs} | `{cc['alternate_lore_or_discovery_route']}` | {cc['guarantee']} |")
    w("")

    # Section 11: Gameplay Systems
    w("## 11. Gameplay Systems & Chronicle Engine Integration")
    w("")
    w("### Five Quest Trigger Paradigms")
    for par in gameplay.get("quest_trigger_paradigms", []):
        w(f"- **`{par['id']}`** (`{par['category']}`): {par['description']}")
    w("")
    w("### Five Social Axes")
    w("| Axis ID | Label | Range | Default | Narrative Role |")
    w("|---|---|---|---:|---|")
    for ax in gameplay["social_axes"]:
        w(f"| `{ax['id']}` | **{ax['label']}** | {ax['min']}..{ax['max']} | {ax['default']} | {ax['narrative_role']} |")
    w("")
    w("### Global World Variables")
    w("| Var ID | Label | Type | Initial | Description |")
    w("|---|---|---|---|---|")
    for wv in gameplay["world_vars"]:
        w(f"| `{wv['id']}` | **{wv['label']}** | `{wv['type']}` | `{wv['initial']}` | {wv['description']} |")
    w("")
    w("### Tier-3 Mechanics Modules")
    for mod in gameplay["modules"]:
        w(f"- **`{mod['id']}` — {mod['name']}** (Verbs: `{', '.join(mod['verbs'])}`): {mod['gameplay_loop']}")
    w("")
    w("### World-State Ripple Rules")
    for rip in gameplay["ripple_rules"]:
        w(f"- **`{rip['id']}`** (`{rip['trigger_var']} {rip['threshold']}`, delay {rip['delay_days']}d): {rip['description']}")
    w("")
    return "\n".join(lines)


def main() -> int:
    verifier = LoreConsistencyVerifier()
    report = verifier.run_all_checks()
    if report["status"] != "PASS":
        print("Refusing to generate LORE_BIBLE.md: consistency verification FAILED!", file=sys.stderr)
        for err in report["errors"]:
            print(f"  - {err}", file=sys.stderr)
        return 1

    md = build_bible(verifier, report)
    OUT_PATH.write_text(md, encoding="utf-8")
    print(f"Successfully generated {OUT_PATH} ({len(md):,} bytes, {len(md.splitlines()):,} lines) from verified canon.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
