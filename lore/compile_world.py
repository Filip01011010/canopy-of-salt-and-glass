#!/usr/bin/env python3
"""
Canopy of Salt & Glass — Canonical Lore DB -> Chronicle Engine Cartridge Compiler.

Deterministically compiles all canonical JSON files in `lore/db/` into a live,
100% Rust Chronicle Engine v0.1.0 schema-compliant `world/world.json` cartridge.

Enforces:
- Exact preservation of starter tests (`sable_terrace_chat`, `silent_archive_whale_song`,
  `silent_kelp_blight_trigger`, `spire_solar_allocation`, `lin_atrium_dive`,
  `twist_sable_echo_symbiosis`).
- Exact Rust enum mappings (`NpcRelationKind`, `LoreNodeKind`, `LoreEdgeKind`, `StoryletKind`).
- Zero Rust linter errors (`E001..E804`) and zero linter warnings (`W001..W402`):
  every SilentLoreTrigger has an incoming `foreshadows` edge, and every PlotTwist
  has a matching directed `hidden: true` social relation.

Usage:
    python3 lore/compile_world.py
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from typing import Any

from main_story_branches import (
    DYNAMIC_WORLD_EVENTS,
    EXTRA_RIPPLE_RULES,
    MAIN_QUEST_BESPOKE_CHOICES,
)
from faction_and_npc_branches import FACTION_AND_NPC_BESPOKE_CHOICES
from side_and_status_branches import SIDE_AND_STATUS_BESPOKE_CHOICES

REPO_ROOT = Path(__file__).resolve().parent.parent
DB_DIR = REPO_ROOT / "lore" / "db"
WORLD_OUT = REPO_ROOT / "world" / "world.json"

# Maps rich lore relation kinds onto Chronicle Engine v0.1.0 Rust `NpcRelationKind` enum.
RELATION_KIND_MAP = {
    "mentor": "mentor",
    "guild_mentor": "mentor",
    "squadron_mentor": "mentor",
    "protege": "mentor",
    "secret_protege": "secret_ally",
    "secret_ally": "secret_ally",
    "secret_informant": "secret_ally",
    "secret_collaborator": "secret_ally",
    "secret_patient": "secret_ally",
    "shared_oath": "secret_ally",
    "quiet_protector": "secret_ally",
    "supply_runner": "secret_ally",
    "network_subordinate": "secret_ally",
    "weather_relay_pair": "secret_ally",
    "estranged_sibling": "sibling",
    "cousin": "sibling",
    "aunt": "sibling",
    "network_sibling": "sibling",
    "archive_sibling": "sibling",
    "harbor_rival": "rival",
    "bitter_former_mentor": "distrusts",
    "loyal_deputy": "faction_peer",
    "field_partner": "faction_peer",
    "research_colleague": "faction_peer",
    "harbor_network": "faction_peer",
    "old_friend": "owes_debt",
    "apprentice_supervisor": "mentor",
    "dive_partner": "faction_peer",
    "scholarly_correspondent": "faction_peer",
    "optical_partner": "faction_peer",
    "weather_spotter": "faction_peer",
    "trusted_supplier": "owes_debt",
    "cloister_peer": "faction_peer",
    "old_choir_mate": "faction_peer",
    "atoll_neighbor": "faction_peer",
    "acoustic_kin": "faction_peer",
    "command_superior": "faction_peer",
    "employer": "faction_peer",
    "clinic_ally": "faction_peer",
}

LORE_EDGE_KIND_MAP = {
    "caused": "caused",
    "opposes": "opposes",
    "contradicts": "opposes",
    "derived_from": "derived_from",
    "forbids": "forbids",
    "requires_item": "requires_item",
    "located_in": "located_in",
    "occurred_during": "occurred_during",
    "believes_distortion_of": "believes_distortion_of",
    "foreshadows": "foreshadows",
}

# Rich contextual NPC action reactions for Chronicle Engine's live witness & ripple system
NPC_ACTION_REACTIONS: dict[str, list[dict[str, Any]]] = {
    "elder_sable": [
        {
            "verb": "PLANT_CORAL",
            "location_filter": None,
            "must_be_present": False,
            "axis": "eco_stewardship",
            "delta": 10,
            "memory_note": "Heard you nurtured living coral polyps on the reefs",
        },
        {
            "verb": "INJECT_SPORE",
            "location_filter": None,
            "must_be_present": False,
            "axis": "harmony",
            "delta": 10,
            "memory_note": "Sensed your careful nutrient pulse through the Sky-Mangrove roots",
        },
    ],
    "artificer_lin": [
        {
            "verb": "TUNE_CHIME",
            "location_filter": "glass_spire_rooftops",
            "must_be_present": True,
            "axis": "ingenuity",
            "delta": 15,
            "memory_note": "Witnessed your harmonic tuning atop the Glass Spires",
        },
        {
            "verb": "ALIGN_MIRROR",
            "location_filter": None,
            "must_be_present": False,
            "axis": "ingenuity",
            "delta": 10,
            "memory_note": "Admired your precision Fresnel mirror alignment",
        },
    ],
    "botanist_mira_chen": [
        {
            "verb": "PLANT_CORAL",
            "location_filter": "luminous_kelp_reef",
            "must_be_present": False,
            "axis": "eco_stewardship",
            "delta": 12,
            "memory_note": "Heard you grafted new coral polyps onto the luminous reef",
        },
        {
            "verb": "HARVEST_KELP",
            "location_filter": "luminous_kelp_reef",
            "must_be_present": False,
            "axis": "eco_stewardship",
            "delta": -10,
            "memory_note": "Worried that aggressive kelp shearing disturbed the lantern-ray nursery",
        },
    ],
    "warden_ilona": [
        {
            "verb": "PLANT_CORAL",
            "location_filter": None,
            "must_be_present": False,
            "axis": "harmony",
            "delta": 8,
            "memory_note": "Noted your respect for Reef Council ecological restoration",
        },
        {
            "verb": "DECRYPT_PRISM",
            "location_filter": None,
            "must_be_present": False,
            "axis": "trust",
            "delta": -6,
            "memory_note": "Grew cautious upon hearing you unlocked Old-World silicon archives",
        },
    ],
    "master_orion_kade": [
        {
            "verb": "DIVE_SALVAGE",
            "location_filter": None,
            "must_be_present": False,
            "axis": "ingenuity",
            "delta": 10,
            "memory_note": "Respected your skilled deep-salvage engineering",
        },
        {
            "verb": "ALIGN_MIRROR",
            "location_filter": "sun_forge_decks",
            "must_be_present": False,
            "axis": "trust",
            "delta": 12,
            "memory_note": "Praised your mastery of the Sun-Forge parabolic mirrors",
        },
    ],
    "diver_kora": [
        {
            "verb": "DIVE_SALVAGE",
            "location_filter": "meridian_junction_b",
            "must_be_present": False,
            "axis": "trust",
            "delta": 12,
            "memory_note": "Impressed by your calm diving inside Meridian Junction B",
        },
        {
            "verb": "DEPLOY_BUOY",
            "location_filter": None,
            "must_be_present": False,
            "axis": "harmony",
            "delta": 8,
            "memory_note": "Appreciated your non-lethal hydrophone herding around reef fauna",
        },
    ],
    "captain_mirek": [
        {
            "verb": "GLIDE_THERMAL",
            "location_filter": None,
            "must_be_present": False,
            "axis": "warmth",
            "delta": 10,
            "memory_note": "Beamed watching you ride the high thermals like a true Wind-Weaver",
        }
    ],
    "glider_ace_ren": [
        {
            "verb": "GLIDE_THERMAL",
            "location_filter": "heron_crown_roost",
            "must_be_present": False,
            "axis": "ingenuity",
            "delta": 12,
            "memory_note": "Cheered your daring thermal climb off Heron's Crown",
        }
    ],
    "cartographer_elara": [
        {
            "verb": "PULSE_STROBE",
            "location_filter": "stratosphere_observatory",
            "must_be_present": False,
            "axis": "ingenuity",
            "delta": 15,
            "memory_note": "Thrilled by your midnight optical handshake with orbital Echo-Twelve",
        }
    ],
    "cantor_naomi": [
        {
            "verb": "PLAY_GLASS_HARP",
            "location_filter": None,
            "must_be_present": False,
            "axis": "harmony",
            "delta": 12,
            "memory_note": "Heard your pure sea-glass harmonics echoing across the basin",
        },
        {
            "verb": "TUNE_CHIME",
            "location_filter": None,
            "must_be_present": False,
            "axis": "harmony",
            "delta": 8,
            "memory_note": "Listened warmly as your bronze fork resonated across the swell",
        },
    ],
    "listener_sara": [
        {
            "verb": "DEPLOY_BUOY",
            "location_filter": "whispering_grotto",
            "must_be_present": False,
            "axis": "harmony",
            "delta": 14,
            "memory_note": "Delighted by your gentle whale-lullaby inside Whispering Grotto",
        }
    ],
    "chemist_lyra_kestrel": [
        {
            "verb": "BUFFER_BRINE",
            "location_filter": None,
            "must_be_present": False,
            "axis": "eco_stewardship",
            "delta": 12,
            "memory_note": "Learned you neutralized acidic geothermal plumes with alkali buffers",
        }
    ],
    "warden_sela_voss": [
        {
            "verb": "BUFFER_BRINE",
            "location_filter": None,
            "must_be_present": False,
            "axis": "trust",
            "delta": 10,
            "memory_note": "Respected your effort keeping caldera air and water safe for her crews",
        }
    ],
    "foreman_bren_kors": [
        {
            "verb": "SEAL_VENT",
            "location_filter": None,
            "must_be_present": False,
            "axis": "trust",
            "delta": 12,
            "memory_note": "Respected your steady work sealing geothermal fissures safely",
        }
    ],
    "echo_seven": [
        {
            "verb": "RECALIBRATE_DRONE",
            "location_filter": None,
            "must_be_present": False,
            "axis": "ingenuity",
            "delta": 12,
            "memory_note": "Logged your non-destructive Pelagia sentinel recalibration",
        },
        {
            "verb": "DECRYPT_PRISM",
            "location_filter": None,
            "must_be_present": False,
            "axis": "trust",
            "delta": 8,
            "memory_note": "Recorded your careful study of pre-flood optical archives",
        },
    ],
    "cetacea_nine_mind": [
        {
            "verb": "TUNE_CHIME",
            "location_filter": "cetacea_surfacing_berth",
            "must_be_present": False,
            "axis": "harmony",
            "delta": 15,
            "memory_note": "Answered your resonant bronze triad aboard the Archive Whale",
        }
    ],
}


def load_json(filename: str) -> dict[str, Any]:
    with (DB_DIR / filename).open("r", encoding="utf-8") as fh:
        return json.load(fh)


def parse_world_condition_clause(clause: str, valid_vars: dict[str, dict[str, Any]]) -> dict[str, Any] | None:
    """Parses simple canonical condition expressions like 'reef_health >= 65' or 'kelp_blight_active == true'."""
    clause = clause.strip()
    if not clause or clause.lower() == "always":
        return {"type": "day_gte", "day": 1}

    m = re.match(r"^([a-z0-9_]+)\s*(>=|<=|==)\s*(.+)$", clause)
    if not m:
        return None
    var, op, raw_val = m.group(1), m.group(2), m.group(3).strip()
    if var not in valid_vars:
        return None
    if raw_val.lower() in ("true", "false"):
        val: Any = raw_val.lower() == "true"
        return {"type": "world_var_eq", "var": var, "value": val}
    try:
        ival = int(raw_val)
    except ValueError:
        return None
    if op == ">=":
        return {"type": "world_var_gte", "var": var, "value": ival}
    if op == "<=":
        return {"type": "world_var_lte", "var": var, "value": ival}
    return {"type": "world_var_eq", "var": var, "value": ival}


def parse_effect_shorthand(
    world_var_effects: list[str],
    social_effects: list[str],
    valid_vars: dict[str, dict[str, Any]],
    valid_npcs: set[str],
    valid_axes: set[str],
    reason: str,
) -> list[dict[str, Any]]:
    effects: list[dict[str, Any]] = []
    for wve in world_var_effects:
        m = re.match(r"^([a-z0-9_]+)\s*([+-]\d+)$", wve.strip())
        if m and m.group(1) in valid_vars:
            effects.append({"type": "add_world_var_int", "var": m.group(1), "delta": int(m.group(2))})
    for se in social_effects:
        m = re.match(r"^([a-z0-9_]+)\s+([a-z0-9_]+)\s*([+-]\d+)$", se.strip())
        if m and m.group(1) in valid_npcs and m.group(2) in valid_axes:
            effects.append(
                {
                    "type": "change_npc_stat",
                    "npc": m.group(1),
                    "axis": m.group(2),
                    "delta": int(m.group(3)),
                    "reason": reason,
                    "propagate_ripples": True,
                }
            )
    return effects


def compile_world() -> dict[str, Any]:
    theme = load_json("theme_and_canon.json")
    timeline = load_json("timeline_and_backstory.json")
    realm = load_json("realm_and_locations.json")
    factions_db = load_json("factions.json")
    npcs_db = load_json("npcs.json")
    quests_db = load_json("quests_and_story.json")
    reactive_db = load_json("reactive_world_events.json")
    gameplay = load_json("gameplay_systems.json")
    dialogues_db = load_json("dialogues.json")

    valid_vars = {wv["id"]: wv for wv in gameplay["world_vars"]}
    valid_npcs = {n["id"] for n in npcs_db["npcs"]}
    valid_axes = {ax["id"] for ax in gameplay["social_axes"]}

    # 1. Manifest
    manifest = {
        "world_id": theme["world_id"],
        "title": theme["title"],
        "subtitle": theme["subtitle"],
        "era": "3400 CE — Post-Flood Solarpunk Earth",
        "enabled_modules": [m["id"] for m in gameplay["modules"]],
        "starting_location": theme["protagonist_canon"]["starting_location"],
        "starting_items": list(theme["protagonist_canon"]["starting_items"]),
        "time_slots": [ts["id"] for ts in theme["calendar_system"]["time_slots"]],
        "max_rumor_hops": 2,
        "rumor_hop_decay": 0.65,
        "social_axes": [
            {
                "id": ax["id"],
                "label": ax["label"],
                "min": ax["min"],
                "max": ax["max"],
                "default": ax["default"],
            }
            for ax in gameplay["social_axes"]
        ],
        "world_vars": [
            {"id": wv["id"], "label": wv["label"], "initial": wv["initial"]}
            for wv in gameplay["world_vars"]
        ],
        "locations": [
            {
                "id": loc["id"],
                "name": loc["name"],
                "description": loc["description"],
                "connected_to": list(loc["connected_to"]),
                "lore_clues": list(loc["lore_clues"]),
            }
            for loc in realm["locations"]
        ],
        "factions": [
            {"id": fac["id"], "name": fac["name"], "ethos": fac["ethos"]}
            for fac in factions_db["factions"]
        ],
        "action_verbs": list(gameplay["action_verbs"]),
    }

    # 2. Lore Graph (Nodes + Edges + Guaranteed Foreshadowing for all 20 Silent Triggers)
    lore_nodes: list[dict[str, Any]] = []
    lore_node_ids: set[str] = set()
    initially_discovered: list[str] = []
    for ln in timeline["lore_nodes"]:
        lore_node_ids.add(ln["id"])
        if ln.get("initially_discovered"):
            initially_discovered.append(ln["id"])
        lore_nodes.append(
            {
                "id": ln["id"],
                "title": ln["title"],
                "kind": ln["kind"],
                "summary": ln["summary"],
                "excerpt": ln["excerpt"],
                "tags": list(ln["tags"]),
            }
        )

    lore_edges: list[dict[str, Any]] = []
    foreshadow_targets: set[str] = set()
    existing_edge_keys: set[tuple[str, str, str]] = set()
    for ed in timeline["lore_edges"]:
        ek = LORE_EDGE_KIND_MAP[ed["kind"]]
        lore_edges.append({"from": ed["from"], "to": ed["to"], "kind": ek, "note": ed["note"]})
        existing_edge_keys.add((ed["from"], ed["to"], ek))
        if ek == "foreshadows":
            foreshadow_targets.add(ed["to"])

    # 3. Silent Lore Triggers (All 20 Lore-Driven Quests)
    silent_triggers: list[dict[str, Any]] = []
    for q in quests_db["quests"]:
        if q["category"] != "lore_driven_quest":
            continue
        qid = q["id"]

        # Exact preservation of starter triggers for live Godot+Rust tests
        if qid == "silent_archive_whale_song":
            silent_triggers.append(
                {
                    "id": "silent_archive_whale_song",
                    "title": "Awakening of the Archive Whale",
                    "lore_node_id": "whale_acoustic_protocol",
                    "ordered": True,
                    "steps": q["activation_steps"],
                    "intentional_narration": q["intentional_narration"],
                    "accidental_narration": q["accidental_narration"],
                    "effects": [
                        {"type": "set_world_var", "var": "archive_whale_surfaced", "value": True},
                        {"type": "discover_lore", "lore_id": "whale_acoustic_protocol"},
                        {"type": "discover_lore", "lore_id": "echo_seven_maintenance_log"},
                        {"type": "set_quest_state", "quest": "drowned_library", "state": "active"},
                    ],
                }
            )
            continue

        if qid == "silent_kelp_blight_trigger":
            silent_triggers.append(
                {
                    "id": "silent_kelp_blight_trigger",
                    "title": "The Violet Blight Hatch",
                    "lore_node_id": "taboo_kelp_blight",
                    "ordered": False,
                    "steps": [
                        {
                            "verb": "HARVEST_KELP",
                            "item": "kelp_harvester_shears",
                            "location": "luminous_kelp_reef",
                            "time_slot": "zenith_tide",
                        }
                    ],
                    "intentional_narration": q["intentional_narration"],
                    "accidental_narration": q["accidental_narration"],
                    "effects": [
                        {"type": "set_world_var", "var": "kelp_blight_active", "value": True},
                        {"type": "add_world_var_int", "var": "reef_health", "delta": -25},
                        {"type": "discover_lore", "lore_id": "taboo_kelp_blight"},
                    ],
                }
            )
            continue

        # Compile remaining 18 Lore-Driven Quests with guaranteed `foreshadows` edge
        clue_id = q["required_lore_clues"][0]
        target_lore = q["lore_unlocked"][0]
        starting_lore_set = {"era_great_thaw", "reef_council_charter"}
        if target_lore == clue_id or target_lore in starting_lore_set or target_lore not in foreshadow_targets:
            if target_lore == clue_id or target_lore in starting_lore_set:
                ritual_id = f"ritual_{qid}"
                if ritual_id not in lore_node_ids:
                    lore_node_ids.add(ritual_id)
                    lore_nodes.append(
                        {
                            "id": ritual_id,
                            "title": q["title"].replace("[Lore-Driven] ", ""),
                            "kind": "ritual",
                            "summary": q["summary"],
                            "excerpt": q["intentional_narration"],
                            "tags": ["ritual", "lore_driven"],
                        }
                    )
                target_lore = ritual_id
            edge_key = (clue_id, target_lore, "foreshadows")
            if edge_key not in existing_edge_keys:
                lore_edges.append(
                    {
                        "from": clue_id,
                        "to": target_lore,
                        "kind": "foreshadows",
                        "note": f"Diegetic clue '{clue_id}' foreshadows silent trigger '{qid}'.",
                    }
                )
                existing_edge_keys.add(edge_key)
                foreshadow_targets.add(target_lore)

        effects: list[dict[str, Any]] = [
            {"type": "discover_lore", "lore_id": target_lore},
            {"type": "set_quest_state", "quest": qid, "state": "completed"},
            {"type": "add_journal_entry", "entry": f"Awakened Lore-Driven Discovery: {q['title']}"},
        ]
        for unlock in q["lore_unlocked"]:
            if unlock != target_lore:
                effects.append({"type": "discover_lore", "lore_id": unlock})
        for wv in q["world_var_impacts"]:
            if valid_vars[wv]["type"] == "int":
                effects.append({"type": "add_world_var_int", "var": wv, "delta": 8})

        silent_triggers.append(
            {
                "id": qid,
                "title": q["title"].replace("[Lore-Driven] ", ""),
                "lore_node_id": target_lore,
                "ordered": q.get("ordered_steps", True),
                "steps": q["activation_steps"],
                "intentional_narration": q["intentional_narration"],
                "accidental_narration": q["accidental_narration"],
                "effects": effects,
            }
        )

    # 4. World-State Ripple Rules
    ripple_rules = [
        {
            "id": "reef_decline_ripple",
            "description": "Reef vitality drops below 45 -> lantern-fish migrate away 1 day later, alarming Reef Keepers!",
            "when": {"type": "int_lte", "var": "reef_health", "value": 45},
            "delay_days": 1,
            "one_shot": True,
            "mutations": [{"type": "add_int", "var": "salvage_power", "delta": -10}],
            "faction_social_effects": [
                {
                    "faction_id": "reef_keepers",
                    "axis": "harmony",
                    "delta": -20,
                    "reason": "The reef ecosystem suffered imbalance",
                }
            ],
        },
        {
            "id": "blight_spread_ripple",
            "description": "Active Violet Blight spreads toward western shoals after 3 days, depressing reef health and alarming Tide Choir.",
            "when": {"type": "eq", "var": "kelp_blight_active", "value": True},
            "delay_days": 3,
            "one_shot": True,
            "mutations": [{"type": "add_int", "var": "reef_health", "delta": -10}],
            "faction_social_effects": [
                {
                    "faction_id": "tide_choir",
                    "axis": "harmony",
                    "delta": -10,
                    "reason": "Uncleansed Violet Blight disrupted Echo Sound ferries",
                }
            ],
        },
        {
            "id": "pact_disclosure_ripple",
            "description": "Publicly disclosing Sable's Living Silicon Pact boosts Artificer trust and advances coalition honesty.",
            "when": {"type": "eq", "var": "pact_publicly_known", "value": True},
            "delay_days": 1,
            "one_shot": True,
            "mutations": [{"type": "add_int", "var": "coalition_unity", "delta": 10}],
            "faction_social_effects": [
                {
                    "faction_id": "salvage_guild",
                    "axis": "trust",
                    "delta": 15,
                    "reason": "Living Silicon Pact brought honestly into daylight",
                }
            ],
        },
        {
            "id": "syndicate_retreat_ripple",
            "description": "Lowering Halite Syndicate dredging pressure to 30 or below heals adjacent reefs and unites the Six Spires.",
            "when": {"type": "int_lte", "var": "syndicate_pressure", "value": 30},
            "delay_days": 2,
            "one_shot": True,
            "mutations": [
                {"type": "add_int", "var": "reef_health", "delta": 10},
                {"type": "add_int", "var": "coalition_unity", "delta": 15},
            ],
            "faction_social_effects": [
                {
                    "faction_id": "reef_keepers",
                    "axis": "trust",
                    "delta": 15,
                    "reason": "Halite dredging ceased across Meridian Junction",
                }
            ],
        },
        {
            "id": "solar_brownout_ripple",
            "description": "Spire solar grid falling below 25 dims inner canopy lights and suspends the Gondola Line.",
            "when": {"type": "int_lte", "var": "salvage_power", "value": 25},
            "delay_days": 1,
            "one_shot": True,
            "mutations": [{"type": "add_int", "var": "coalition_unity", "delta": -5}],
            "faction_social_effects": [
                {
                    "faction_id": "salvage_guild",
                    "axis": "ingenuity",
                    "delta": -10,
                    "reason": "Solar brownout stalled Canopy Gondola winches",
                }
            ],
        },
    ]
    ripple_rules.extend(EXTRA_RIPPLE_RULES)

    # 5. Social Graph (All 42 NPCs + 42+ Relations + Guaranteed Hidden Twist Edges)
    compiled_npcs: list[dict[str, Any]] = []
    for n in npcs_db["npcs"]:
        nid = n["id"]
        reactions = list(NPC_ACTION_REACTIONS.get(nid, []))
        # Universal hospitality reaction when gifted while present
        reactions.append(
            {
                "verb": "GIVE_GIFT",
                "location_filter": None,
                "must_be_present": True,
                "axis": "warmth",
                "delta": 10,
                "memory_note": "Welcomed your thoughtful hospitality gift in person",
            }
        )
        # Cherished favorite-item reconciliation boosts Trust & Harmony + 2-hop Rumor Ripples
        for fav_item in n.get("favorite_items", [])[:2]:
            reactions.append(
                {
                    "verb": "GIVE_GIFT",
                    "item_filter": fav_item,
                    "location_filter": None,
                    "must_be_present": True,
                    "axis": "trust",
                    "delta": 14,
                    "memory_note": f"Deeply moved that you brought their cherished {fav_item}",
                }
            )
            reactions.append(
                {
                    "verb": "GIVE_GIFT",
                    "item_filter": fav_item,
                    "location_filter": None,
                    "must_be_present": True,
                    "axis": "harmony",
                    "delta": 12,
                    "memory_note": f"Felt renewed kinship over your thoughtful gift ({fav_item})",
                }
            )
        compiled_npcs.append(
            {
                "id": nid,
                "name": n["name"],
                "role": n["role"],
                "faction_id": n["faction_id"],
                "location_id": n["location_id"],
                "schedule": dict(n["schedule"]),
                "bio": n["bio"],
                "initial_stats": dict(n["initial_stats"]),
                "belief_lore_id": n["belief_lore_id"],
                "action_reactions": reactions,
            }
        )

    compiled_relations: list[dict[str, Any]] = []
    hidden_edge_pairs: set[tuple[str, str]] = set()
    for r in npcs_db["relations"]:
        rust_kind = RELATION_KIND_MAP.get(r["kind"], "faction_peer")
        compiled_relations.append(
            {
                "from_npc": r["from_npc"],
                "to_npc": r["to_npc"],
                "kind": rust_kind,
                "ripple_weight": r["ripple_weight"],
                "delay_days": r["delay_days"],
                "hidden": r["hidden"],
            }
        )
        if r["hidden"]:
            hidden_edge_pairs.add((r["from_npc"], r["to_npc"]))

    # Guarantee every PlotTwist has a matching directed `hidden: true` social edge (Rust linter E502)
    for tw in quests_db["plot_twists"]:
        pair = (tw["secret_from_npc"], tw["secret_to_npc"])
        if pair not in hidden_edge_pairs:
            compiled_relations.append(
                {
                    "from_npc": tw["secret_from_npc"],
                    "to_npc": tw["secret_to_npc"],
                    "kind": "secret_ally",
                    "ripple_weight": 0.75,
                    "delay_days": 1,
                    "hidden": True,
                }
            )
            hidden_edge_pairs.add(pair)

    # 6. Plot Twists (All 12 Major & Regional Plot Twists)
    compiled_twists: list[dict[str, Any]] = []
    for tw in quests_db["plot_twists"]:
        tid = tw["id"]
        if tid == "twist_sable_echo_symbiosis":
            compiled_twists.append(
                {
                    "id": "twist_sable_echo_symbiosis",
                    "title": "The Living Silicon Pact",
                    "secret_from_npc": "elder_sable",
                    "secret_to_npc": "echo_seven",
                    "condition": {
                        "type": "any",
                        "conditions": [
                            {"type": "lore_discovered", "lore_id": "truth_sable_echo_link"},
                            {"type": "world_var_eq", "var": "archive_whale_surfaced", "value": True},
                            {"type": "world_var_lte", "var": "reef_health", "value": 45},
                        ],
                    },
                    "reveal_narration": tw["reveal_narration"],
                    "effects": [
                        {"type": "set_quest_state", "quest": "future_of_the_canopy", "state": "active"},
                        {
                            "type": "change_npc_stat",
                            "npc": "echo_seven",
                            "axis": "trust",
                            "delta": 35,
                            "reason": "Symbiosis pact revealed openly",
                            "propagate_ripples": False,
                        },
                    ],
                }
            )
            continue

        compiled_twists.append(
            {
                "id": tid,
                "title": tw["title"],
                "secret_from_npc": tw["secret_from_npc"],
                "secret_to_npc": tw["secret_to_npc"],
                "condition": {
                    "type": "any",
                    "conditions": [
                        {"type": "lore_discovered", "lore_id": tw["related_lore_id"]},
                        {"type": "quest_is", "quest": tw["trigger_quest_id"], "state": "completed"},
                    ],
                },
                "reveal_narration": tw["reveal_narration"],
                "effects": [
                    {"type": "discover_lore", "lore_id": tw["related_lore_id"]},
                    {"type": "add_world_var_int", "var": "coalition_unity", "delta": 5},
                    {"type": "add_journal_entry", "entry": f"[Plot Twist] {tw['title']}: {tw['reveal_narration']}"},
                ],
            }
        )

    # 7. Storylets: Starter 2 + Main + Faction + NPC-Status + Discovery + Side + 20 Surprise Events + 6 Endings
    storylets: list[dict[str, Any]] = [
        # Exact preservation of original starter storylets
        {
            "id": "spire_solar_allocation",
            "title": "The Tidal Capacitor Choice",
            "kind": "main_quest",
            "npc_id": "artificer_lin",
            "location_id": "mangrove_terrace",
            "priority": 100,
            "repeatable": False,
            "prompt": "A salvaged solar capacitor can either boost Lin's bio-workshop or stabilize the fragile coral nursery before the monsoon.",
            "condition": {"type": "day_gte", "day": 1},
            "choices": [
                {
                    "id": "route_to_reef_and_lin",
                    "label": "Co-design a hybrid living-capacitor with Lin to protect the reef",
                    "outcome_text": "Lin beams as living algae filaments lock cleanly into the solar cells, earning praise across the canopy.",
                    "effects": [
                        {
                            "type": "change_npc_stat",
                            "npc": "artificer_lin",
                            "axis": "ingenuity",
                            "delta": 30,
                            "reason": "Co-designed hybrid living solar array",
                            "propagate_ripples": True,
                        },
                        {
                            "type": "change_npc_stat",
                            "npc": "artificer_lin",
                            "axis": "trust",
                            "delta": 30,
                            "reason": "Trusted Lin's bio-engineering vision",
                            "propagate_ripples": True,
                        },
                        {"type": "add_world_var_int", "var": "reef_health", "delta": 15},
                        {"type": "set_quest_state", "quest": "mq_02_tidal_capacitor_choice", "state": "completed"},
                    ],
                },
                {
                    "id": "overclock_salvage_winch",
                    "label": "Overclock the heavy salvage winch at the expense of reef warmth",
                    "outcome_text": "The winch hauls up rare Old-World titanium, but thermal runoff scorches the outer kelp bed.",
                    "effects": [
                        {"type": "add_world_var_int", "var": "reef_health", "delta": -25},
                        {"type": "add_world_var_int", "var": "salvage_power", "delta": 30},
                        {
                            "type": "change_npc_stat",
                            "npc": "elder_sable",
                            "axis": "harmony",
                            "delta": -30,
                            "reason": "Scorched the outer kelp nursery",
                            "propagate_ripples": True,
                        },
                        {"type": "set_quest_state", "quest": "mq_02_tidal_capacitor_choice", "state": "completed"},
                    ],
                },
            ],
        },
        {
            "id": "lin_atrium_dive",
            "title": "Lin's Secret Atrium Blueprint",
            "kind": "npc_side_quest",
            "npc_id": "artificer_lin",
            "location_id": "sunken_atrium",
            "priority": 85,
            "repeatable": False,
            "prompt": "Impressed by your Ingenuity and Trust, Lin invites you into the Sunken Atrium to decrypt a mysterious power tap draining Mangrove Terrace.",
            "condition": {
                "type": "all",
                "conditions": [
                    {"type": "npc_stat_gte", "npc": "artificer_lin", "axis": "trust", "value": 45},
                    {"type": "npc_stat_gte", "npc": "artificer_lin", "axis": "ingenuity", "value": 50},
                ],
            },
            "choices": [
                {
                    "id": "trace_atrium_conduit",
                    "label": "Trace the bioluminescent cable down to the Archive Core",
                    "outcome_text": "The cable leads straight from Elder Sable's greenhouse to Echo-Seven's coral genome servers!",
                    "effects": [
                        {"type": "discover_lore", "lore_id": "echo_seven_maintenance_log"},
                        {"type": "discover_lore", "lore_id": "truth_sable_echo_link"},
                        {"type": "set_quest_state", "quest": "fac_sg_01_lin_atrium_dive", "state": "completed"},
                    ],
                }
            ],
        },
    ]

    # Compile all non-lore-driven quests into native Chronicle Engine Storylets
    for q in quests_db["quests"]:
        qid = q["id"]
        cat = q["category"]
        if cat == "lore_driven_quest" or qid in ("mq_02_tidal_capacitor_choice", "fac_sg_01_lin_atrium_dive"):
            continue

        kind_map = {
            "main_quest": "main_quest",
            "faction_quest": "main_quest",
            "npc_status_quest": "npc_side_quest",
            "discovery_quest": "world_event",
            "side_quest": "npc_side_quest",
        }
        st_kind = kind_map[cat]
        priority = {
            "main_quest": 95 - q["act"] * 5,
            "faction_quest": 75,
            "npc_status_quest": 70,
            "discovery_quest": 65,
            "side_quest": 50,
        }[cat]

        cond_parts: list[dict[str, Any]] = []
        for pre in q["prerequisites"]:
            cond_parts.append({"type": "quest_is", "quest": pre, "state": "completed"})

        primary_npc = q.get("giver_npc_id") or (q["npcs"][0] if q["npcs"] else None)
        primary_loc = q["locations"][0] if q["locations"] else None

        # NPC Status-Driven quest conditions (Multi-Stat + World-Var + Continuity Fallback OR-branch!)
        if cat == "npc_status_quest":
            sreqs = q["status_conditions"]["social_requirements"]
            social_conds = []
            for sr in sreqs:
                ctype = "npc_stat_gte" if sr["op"] == ">=" else "npc_stat_lte"
                social_conds.append({"type": ctype, "npc": sr["npc_id"], "axis": sr["axis"], "value": sr["value"]})
            for wreq in q["status_conditions"].get("world_state_requirements", []):
                or_parts = [p.strip() for p in wreq.split(" OR ") if p.strip()]
                parsed_or = [parse_world_condition_clause(p, valid_vars) for p in or_parts]
                parsed_or = [c for c in parsed_or if c is not None]
                if len(parsed_or) == 1:
                    social_conds.append(parsed_or[0])
                elif len(parsed_or) > 1:
                    social_conds.append({"type": "any", "conditions": parsed_or})
            primary_branch: dict[str, Any] = (
                {"type": "all", "conditions": social_conds} if len(social_conds) > 1 else social_conds[0]
            )
            alt_npc = q.get("alternate_unlock_npc_id")
            if q.get("continuity_policy") == "path_unlock_with_fallback" and alt_npc:
                cond_parts.append(
                    {
                        "type": "any",
                        "conditions": [
                            primary_branch,
                            {"type": "npc_stat_gte", "npc": alt_npc, "axis": "trust", "value": 15},
                        ],
                    }
                )
            else:
                cond_parts.append(primary_branch)

        # Discovery-Driven quest condition: strictly entering location (+ optional item)
        elif cat == "discovery_quest":
            dt = q["discovery_trigger"]
            primary_loc = dt["location_id"]
            cond_parts.append({"type": "at_location", "location": dt["location_id"]})
            if dt.get("trigger_item"):
                cond_parts.append({"type": "has_item", "item": dt["trigger_item"]})

        if not cond_parts:
            cond: dict[str, Any] = {"type": "day_gte", "day": 1}
        elif len(cond_parts) == 1:
            cond = cond_parts[0]
        else:
            cond = {"type": "all", "conditions": cond_parts}

        # Build two meaningful solarpunk resolution choices per quest
        eff_steward: list[dict[str, Any]] = [
            {"type": "set_quest_state", "quest": qid, "state": "completed"},
            {"type": "add_journal_entry", "entry": f"Completed {q['title']} via harmonic stewardship."},
        ]
        eff_ingenuity: list[dict[str, Any]] = [
            {"type": "set_quest_state", "quest": qid, "state": "completed"},
            {"type": "add_journal_entry", "entry": f"Completed {q['title']} via bio-silicon ingenuity."},
        ]
        for ln_id in q["lore_unlocked"]:
            eff_steward.append({"type": "discover_lore", "lore_id": ln_id})
            eff_ingenuity.append({"type": "discover_lore", "lore_id": ln_id})
        for wv in q["world_var_impacts"]:
            if valid_vars[wv]["type"] == "int":
                delta = -10 if wv == "syndicate_pressure" else 8
                eff_steward.append({"type": "add_world_var_int", "var": wv, "delta": delta})
                eff_ingenuity.append({"type": "add_world_var_int", "var": wv, "delta": delta})
            elif wv == "sovereign_wake_resolved":
                eff_steward.append({"type": "set_world_var", "var": wv, "value": True})
                eff_ingenuity.append({"type": "set_world_var", "var": wv, "value": True})
        if primary_npc:
            eff_steward.append(
                {
                    "type": "change_npc_stat",
                    "npc": primary_npc,
                    "axis": "harmony",
                    "delta": 12,
                    "reason": f"Resolved '{q['title']}' with ecological care",
                    "propagate_ripples": True,
                }
            )
            eff_ingenuity.append(
                {
                    "type": "change_npc_stat",
                    "npc": primary_npc,
                    "axis": "ingenuity",
                    "delta": 12,
                    "reason": f"Resolved '{q['title']}' with clever engineering",
                    "propagate_ripples": True,
                }
            )

        prompt_text = (
            q["discovery_trigger"]["discovery_prompt"]
            if cat == "discovery_quest"
            else q["summary"]
        )

        bespoke_choices = (
            MAIN_QUEST_BESPOKE_CHOICES.get(qid)
            or FACTION_AND_NPC_BESPOKE_CHOICES.get(qid)
            or SIDE_AND_STATUS_BESPOKE_CHOICES.get(qid)
        )
        choices_payload = (
            bespoke_choices
            if bespoke_choices
            else [
                {
                    "id": f"{qid}_harmonic",
                    "label": "Resolve through ecological harmony & patient listening",
                    "outcome_text": f"Word ripples warmly across the canopy as '{q['title']}' concludes in living balance.",
                    "effects": eff_steward,
                },
                {
                    "id": f"{qid}_ingenuity",
                    "label": "Resolve through bio-silicon ingenuity & bold craft",
                    "outcome_text": f"Artificers and navigators marvel at your inventive solution to '{q['title']}'.",
                    "effects": eff_ingenuity,
                },
            ]
        )

        storylets.append(
            {
                "id": qid,
                "title": q["title"],
                "kind": st_kind,
                "npc_id": primary_npc,
                "location_id": primary_loc,
                "priority": priority,
                "repeatable": False,
                "prompt": prompt_text,
                "condition": cond,
                "choices": choices_payload,
            }
        )

    # Append 4 Action-Driven Dynamic World Event Storylets
    storylets.extend(DYNAMIC_WORLD_EVENTS)

    # Compile all 20 Dynamic Surprise Events into `world_event` Storylets
    for se in reactive_db["surprise_events"]:
        sid = se["id"]
        loc_conds = [{"type": "at_location", "location": loc} for loc in se["locations"]]
        loc_expr: dict[str, Any] = {"type": "any", "conditions": loc_conds} if len(loc_conds) > 1 else loc_conds[0]
        world_expr = parse_world_condition_clause(se["world_condition"], valid_vars) or {"type": "day_gte", "day": 1}
        se_choices: list[dict[str, Any]] = []
        for ch in se["choices"]:
            effs = parse_effect_shorthand(
                ch.get("world_var_effects", []),
                ch.get("social_effects", []),
                valid_vars,
                valid_npcs,
                valid_axes,
                reason=f"Surprise Event: {se['title']}",
            )
            effs.append({"type": "add_journal_entry", "entry": f"[Surprise Event] {se['title']}: {ch['label']}"})
            se_choices.append(
                {
                    "id": ch["id"],
                    "label": ch["label"],
                    "outcome_text": f"{ch['label']} — the Pelagic Crown shifts subtly in response.",
                    "effects": effs,
                }
            )
        storylets.append(
            {
                "id": sid,
                "title": f"[Surprise] {se['title']}",
                "kind": "world_event",
                "npc_id": se["involved_npcs"][0] if se["involved_npcs"] else None,
                "location_id": se["locations"][0],
                "priority": 80,
                "repeatable": False,
                "prompt": se["trigger_description"],
                "condition": {"type": "all", "conditions": [loc_expr, world_expr]},
                "choices": se_choices,
            }
        )

    # Compile all 6 Canonical Endings as Finale Storylets
    for end in quests_db["endings"]:
        eid = end["id"]
        req = end["requirements"]
        end_conds: list[dict[str, Any]] = [
            {"type": "world_var_gte", "var": "reef_health", "value": req["min_reef_health"]},
            {"type": "world_var_gte", "var": "coalition_unity", "value": req["min_coalition_unity"]},
        ]
        for rq in req["required_quests"]:
            end_conds.append({"type": "quest_is", "quest": rq, "state": "completed"})
        storylets.append(
            {
                "id": eid,
                "title": f"[Ending] {end['title']}",
                "kind": "main_quest",
                "npc_id": "echo_one_aegis",
                "location_id": "abyssal_seed_vault",
                "priority": 120,
                "repeatable": False,
                "prompt": end["summary"],
                "condition": {"type": "all", "conditions": end_conds},
                "choices": [
                    {
                        "id": f"{eid}_seal",
                        "label": f"Inaugurate {end['title']}",
                        "outcome_text": end["summary"],
                        "effects": [
                            {"type": "set_world_var", "var": "sovereign_wake_resolved", "value": True},
                            {"type": "set_quest_state", "quest": "mq_21_the_great_seeding", "state": "completed"},
                            {"type": "add_journal_entry", "entry": f"Ending Achieved: {end['title']}"},
                        ],
                    }
                ],
            }
        )

    cartridge = {
        "manifest": manifest,
        "lore": {
            "initially_discovered": initially_discovered,
            "nodes": lore_nodes,
            "edges": lore_edges,
        },
        "world_state": {
            "ripple_rules": ripple_rules,
        },
        "social": {
            "npcs": compiled_npcs,
            "relations": compiled_relations,
        },
        "dialogues": dialogues_db["dialogues"],
        "silent_triggers": silent_triggers,
        "storylets": storylets,
        "plot_twists": compiled_twists,
    }
    return cartridge


def main() -> int:
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    from verify_lore import LoreConsistencyVerifier  # noqa: E402

    verifier = LoreConsistencyVerifier()
    report = verifier.run_all_checks()
    if report["status"] != "PASS":
        print("Refusing to compile world/world.json: lore consistency verification FAILED!", file=sys.stderr)
        for err in report["errors"]:
            print(f"  - {err}", file=sys.stderr)
        return 1

    cartridge = compile_world()
    out_text = json.dumps(cartridge, indent=2, ensure_ascii=False) + "\n"
    WORLD_OUT.write_text(out_text, encoding="utf-8")

    print("=" * 72)
    print("COMPILED CHRONICLE ENGINE CARTRIDGE: world/world.json")
    print("=" * 72)
    print(f"  Size            : {len(out_text):,} bytes ({len(out_text.splitlines()):,} lines)")
    print(f"  Locations       : {len(cartridge['manifest']['locations'])}")
    print(f"  Factions        : {len(cartridge['manifest']['factions'])}")
    print(f"  Lore Nodes/Edges: {len(cartridge['lore']['nodes'])} nodes, {len(cartridge['lore']['edges'])} edges")
    print(f"  Ripple Rules    : {len(cartridge['world_state']['ripple_rules'])}")
    print(f"  NPCs / Relations: {len(cartridge['social']['npcs'])} NPCs, {len(cartridge['social']['relations'])} relations")
    print(f"  Dialogues       : {len(cartridge['dialogues'])} branching trees")
    print(f"  Silent Triggers : {len(cartridge['silent_triggers'])} lore-driven triggers")
    print(f"  Storylets       : {len(cartridge['storylets'])} interactive storylets (quests + surprises + endings)")
    print(f"  Plot Twists     : {len(cartridge['plot_twists'])} dormant twists")
    print("=" * 72)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
