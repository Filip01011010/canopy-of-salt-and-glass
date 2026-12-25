"""
Bespoke Act I-V Main Story Branching Choices, Equipment Unlocks, Action-Driven World Events,
and Additional Ripple Rules for Canopy of Salt & Glass (v0.3.0).

Imported by `lore/compile_world.py` to replace generic quest choices with canon-authentic
narrative decisions that mutate world_vars, grant equippable solarpunk gear, and ripple
across the 42-NPC social graph.
"""

from __future__ import annotations
from typing import Any


def _npc_eff(npc: str, axis: str, delta: int, reason: str, ripples: bool = True) -> dict[str, Any]:
    return {
        "type": "change_npc_stat",
        "npc": npc,
        "axis": axis,
        "delta": delta,
        "reason": reason,
        "propagate_ripples": ripples,
    }


# Bespoke multi-choice decisions for Main Story Quests across Acts I-V
MAIN_QUEST_BESPOKE_CHOICES: dict[str, list[dict[str, Any]]] = {
    "mq_01_tea_beneath_canopy": [
        {
            "id": "mq01_share_tea_listen",
            "label": "Share jasmine-kelp tea with Elder Sable and inspect Buoy Seven's chime markings",
            "outcome_text": "Sable smiles warmly and slips a Coral Spore Ampoule into your satchel; Skiffwright Toma waves you toward the western reef.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_01_tea_beneath_canopy", "state": "completed"},
                {"type": "discover_lore", "lore_id": "diver_nursery_buoy"},
                {"type": "give_item", "item": "coral_spore_ampoule"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 5},
                _npc_eff("elder_sable", "warmth", 15, "Shared tea and listened patiently beneath the Sky-Mangroves"),
                _npc_eff("elder_sable", "trust", 10, "Accepted the Courier's reef stewardship charge"),
            ],
        },
        {
            "id": "mq01_press_salvage_question",
            "label": "Ask bluntly why the terrace's solar wiring looks far older than the Charter allows",
            "outcome_text": "Sable's expression tightens briefly, but Scribe Corin discreetly notes your sharp eye and hands you an Optical Lens shard.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_01_tea_beneath_canopy", "state": "completed"},
                {"type": "discover_lore", "lore_id": "diver_nursery_buoy"},
                {"type": "give_item", "item": "opti_decryptor_lens"},
                _npc_eff("elder_sable", "trust", -5, "Pressed Elder Sable early about forbidden pre-flood conduits"),
                _npc_eff("artificer_lin", "ingenuity", 15, "Spotted the hidden Old-World wiring beneath Mangrove Terrace"),
            ],
        },
    ],
    "mq_03_drowned_library": [
        {
            "id": "mq03_board_with_sara_lin",
            "label": "Invite both Listener Sara and Lin Maris aboard Cetacea-IX's surfaced library hatch",
            "outcome_text": "Artificer and Tide Choir stand side-by-side inside the warm golden crystal stacks, uniting two guilds in awe.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_03_drowned_library", "state": "completed"},
                {"type": "set_world_var", "var": "archive_whale_surfaced", "value": True},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 10},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 10},
                {"type": "discover_lore", "lore_id": "whale_acoustic_protocol"},
                _npc_eff("cetacea_nine_mind", "harmony", 18, "Shared the Drowned Library peacefully across factions"),
                _npc_eff("listener_sara", "warmth", 12, "Invited the Tide Choir aboard Cetacea-IX"),
            ],
        },
        {
            "id": "mq03_decrypt_alone_quietly",
            "label": "Enter Cetacea-IX alone to decrypt the Pelagia maintenance log without alarming the Council",
            "outcome_text": "Cetacea-IX hums softly as you copy the hidden maintenance ledger in secret, avoiding premature panic.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_03_drowned_library", "state": "completed"},
                {"type": "set_world_var", "var": "archive_whale_surfaced", "value": True},
                {"type": "discover_lore", "lore_id": "echo_seven_maintenance_log"},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 8},
                _npc_eff("elder_sable", "trust", 12, "Kept the Archive Whale's records discreet"),
                _npc_eff("artificer_lin", "ingenuity", 12, "Recovered pristine Pelagia optical telemetry"),
            ],
        },
    ],
    "mq_04_atrium_beneath_roots": [
        {
            "id": "mq04_shield_pact_gradual",
            "label": "Agree to shield Echo-Seven's Living Silicon Pact while guiding Sable toward honest reform",
            "outcome_text": "Echo-Seven's golden hologram bows gratefully; Elder Sable entrusts you with the root-cistern keys.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_04_atrium_beneath_roots", "state": "completed"},
                {"type": "discover_lore", "lore_id": "truth_sable_echo_link"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 8},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 10},
                _npc_eff("elder_sable", "trust", 20, "Protected the Living Silicon Pact from panic"),
                _npc_eff("echo_seven", "trust", 18, "Defended the symbiotic bond beneath Mangrove Terrace"),
            ],
        },
        {
            "id": "mq04_publish_pact_openly",
            "label": "Broadcast the Living Silicon Pact openly to the Reef Council and Sun-Salvage Artificers",
            "outcome_text": "Debate erupts across Mangrove Terrace—Warden Ilona demands an audit, while Artificers cheer the proof of symbiosis!",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_04_atrium_beneath_roots", "state": "completed"},
                {"type": "discover_lore", "lore_id": "truth_sable_echo_link"},
                {"type": "set_world_var", "var": "pact_publicly_known", "value": True},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 12},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 10},
                _npc_eff("artificer_lin", "trust", 20, "Brought the Living Silicon Pact into open daylight"),
                _npc_eff("warden_ilona", "trust", -12, "Challenged the Charter of Pure Growth publicly"),
            ],
        },
    ],
    "mq_05_gales_of_heron_crown": [
        {
            "id": "mq05_soar_with_ren_mirek",
            "label": "Ride the Heron's Crown gale with Ren Solano and earn the Stratosphere Thermal Harness",
            "outcome_text": "Captain Mirek fastens a Tier-2 Stratosphere Thermal Harness across your shoulders—the Wind-Weavers pledge their wings to the Coalition!",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_05_gales_of_heron_crown", "state": "completed"},
                {"type": "give_item", "item": "thermal_glider_harness"},
                {"type": "discover_lore", "lore_id": "sky_weave_migration_map"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 12},
                _npc_eff("captain_mirek", "trust", 18, "Proved courage in the Heron's Crown trade gales"),
                _npc_eff("glider_ace_ren", "warmth", 15, "Flew wingtip-to-wingtip across Sky-Weave Atoll"),
            ],
        },
        {
            "id": "mq05_stabilize_loom_cables",
            "label": "Anchor Tali Nouri's suspension looms first using a Mycelium Grapple Spool",
            "outcome_text": "The sky-bridges hold firm against the squall; Tali gifts you a reinforced Mycelium Grapple Spool and Thermal Harness.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_05_gales_of_heron_crown", "state": "completed"},
                {"type": "give_item", "item": "mycelium_grapple_spool"},
                {"type": "give_item", "item": "thermal_glider_harness"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 10},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 8},
                _npc_eff("weaver_tali", "ingenuity", 18, "Saved the Thermal Loom suspension cables"),
            ],
        },
    ],
    "mq_06_chimes_of_echo_sound": [
        {
            "id": "mq06_harmonize_choir_cloister",
            "label": "Perform a three-part dusk resonance with Cantor Naomi to earn the Sea-Glass Resonance Bow",
            "outcome_text": "Acoustic standing waves shimmer across Echo Sound; Cantor Naomi places the Sea-Glass Resonance Bow in your hands.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_06_chimes_of_echo_sound", "state": "completed"},
                {"type": "give_item", "item": "glass_harp_bow"},
                {"type": "discover_lore", "lore_id": "choir_glass_harmonics"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 10},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 10},
                _npc_eff("cantor_naomi", "harmony", 20, "Harmonized the Cantor Cloister resonance bells"),
            ],
        },
        {
            "id": "mq06_cast_buoys_with_theo",
            "label": "Partner with Bellfounder Theo to cast Harmonic Hydrophone Buoys for the outer channels",
            "outcome_text": "Theo's salt-bronze foundry rings like dawn; you receive both a Sea-Glass Resonance Bow and a Hydrophone Lure Buoy.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_06_chimes_of_echo_sound", "state": "completed"},
                {"type": "give_item", "item": "glass_harp_bow"},
                {"type": "give_item", "item": "hydrophone_lure_buoy"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 8},
                _npc_eff("bellfounder_theo", "ingenuity", 18, "Forged new pelagic hydrophone chimes"),
            ],
        },
    ],
    "mq_07_descent_into_transit_spine": [
        {
            "id": "mq07_pacify_dredge_peacefully",
            "label": "Seal the Brine-Jaw intake valves non-lethally with bio-foam and halt Meridian dredging",
            "outcome_text": "Foreman Bren's crawlers power down safely with zero injuries; Diver Kora cheers as silt clears across the sunken rails.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_07_descent_into_transit_spine", "state": "completed"},
                {"type": "give_item", "item": "opti_decryptor_lens"},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -14},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 8},
                _npc_eff("diver_kora", "trust", 18, "Stopped Halite dredging without harming a soul"),
                _npc_eff("foreman_bren_kors", "trust", 10, "Protected the dredge crew while halting extraction"),
            ],
        },
        {
            "id": "mq07_salvage_pelagia_switch",
            "label": "Reroute Meridian Junction B's pre-flood power relay with Master Orion Kade",
            "outcome_text": "The drowned station lamps flicker back to warm gold, unlocking clean power for the whole Transit Spine.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_07_descent_into_transit_spine", "state": "completed"},
                {"type": "give_item", "item": "opti_decryptor_lens"},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 14},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -8},
                _npc_eff("master_orion_kade", "ingenuity", 18, "Restored Meridian Junction B's photovoltaic grid"),
            ],
        },
    ],
    "mq_08_the_glass_express": [
        {
            "id": "mq08_comfort_echo_five",
            "label": "Listen to Echo-Five's 2168 passenger logs and accept the Pelagia Maintenance Pulse Key",
            "outcome_text": "Warm jazz drifts through the sunken carriage as Echo-Five entrusts you with the Pelagia Recalibration Pulse Wand.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_08_the_glass_express", "state": "completed"},
                {"type": "give_item", "item": "recalibration_pulse_wand"},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 14},
                _npc_eff("echo_five_archivist", "warmth", 22, "Honored the memory of the 2168 Glass Express passengers"),
                _npc_eff("echo_seven", "trust", 12, "Reconnected Echo-Five to the Pelagia Chorus"),
            ],
        },
        {
            "id": "mq08_download_tutor_protocol",
            "label": "Extract the original Pelagia Tutor Protocol showing AIs were built to teach, never rule",
            "outcome_text": "The truth rewrites ten centuries of myth—Echo-Five transfers the Recalibration Pulse Wand and seals its testimony.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_08_the_glass_express", "state": "completed"},
                {"type": "give_item", "item": "recalibration_pulse_wand"},
                {"type": "discover_lore", "lore_id": "sovereign_wake_cipher"},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 12},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 8},
                _npc_eff("echo_five_archivist", "ingenuity", 18, "Recovered the Pelagia Tutor Protocol cleanly"),
            ],
        },
    ],
    "mq_09_gates_of_salt_rim": [
        {
            "id": "mq09_parley_warden_sela",
            "label": "Present diplomatic credentials to Warden Sela Voss and negotiate peaceful Caldera passage",
            "outcome_text": "Sela lowers the Salt-Rim acoustic barrier and equips your dive harness with a Bioluminescent Strobe Lantern.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_09_gates_of_salt_rim", "state": "completed"},
                {"type": "give_item", "item": "biolum_strobe_lantern"},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -12},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 8},
                _npc_eff("warden_sela_voss", "trust", 18, "Entered Halite Caldera through honest parley"),
            ],
        },
        {
            "id": "mq09_slip_cold_eddy_pip",
            "label": "Slip silently through Smuggler Pip's Cold Eddy Tunnel beneath Salt-Rim Checkpoint",
            "outcome_text": "Your craft glides unseen beneath the sodium beacons; Pip tosses you a Biolum Strobe Lantern with a grin.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_09_gates_of_salt_rim", "state": "completed"},
                {"type": "give_item", "item": "biolum_strobe_lantern"},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -10},
                _npc_eff("smuggler_pip", "trust", 18, "Mastered the covert Cold Eddy approach"),
                _npc_eff("broker_cassian", "ingenuity", 12, "Outmaneuvered Salt-Rim checkpoint patrols without conflict"),
            ],
        },
    ],
    "mq_12_drift_under_violet": [
        {
            "id": "mq12_heal_raft_mycelium",
            "label": "Distribute Spore-Splicer Pipettes with Mira Chen and Nolan Drift along the western rafts",
            "outcome_text": "Alkaline mycelium curtains bloom luminous emerald, pushing the violet haze back from Drift-Raft Commons!",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_12_drift_under_violet", "state": "completed"},
                {"type": "give_item", "item": "spore_splicer_pipette"},
                {"type": "set_world_var", "var": "kelp_blight_active", "value": False},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 14},
                _npc_eff("steward_kael_drift", "eco_stewardship", 20, "Protected Drift-Raft Commons from the Violet Blight"),
                _npc_eff("botanist_mira_chen", "harmony", 15, "Restored the western kelp nurseries"),
            ],
        },
    ],
    "mq_15_heart_of_violet_nexus": [
        {
            "id": "mq15_counterphase_symphony",
            "label": "Harmonize the Counter-Phase Glass Resonator with Choir and Reef Keepers to dissolve the Nexus",
            "outcome_text": "Violet spores shatter into harmless shimmering salt-dew! The western reefs breathe clean once more.",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_15_heart_of_violet_nexus", "state": "completed"},
                {"type": "give_item", "item": "counterphase_resonator"},
                {"type": "set_world_var", "var": "kelp_blight_active", "value": False},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 18},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 10},
                _npc_eff("botanist_mira_chen", "eco_stewardship", 20, "Dissolved the Violet Nexus peacefully"),
                _npc_eff("cantor_naomi", "harmony", 18, "Conducted the Counter-Phase cleansing chord"),
            ],
        },
    ],
    "mq_16_council_of_six_spires": [
        {
            "id": "mq16_forge_six_spire_charter",
            "label": "Unite all six factions under the Symbiotic Millennium Charter using Maren Solis's proof",
            "outcome_text": "Woven pennants from every spire rise together over Mangrove Terrace—the Six-Spire Coalition stands united!",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_16_council_of_six_spires", "state": "completed"},
                {"type": "set_world_var", "var": "pact_publicly_known", "value": True},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 22},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -15},
                _npc_eff("elder_sable", "warmth", 18, "Healed the schism between Keepers and Artificers"),
                _npc_eff("warden_ilona", "trust", 20, "Reconciled Council orthodoxy with living truth"),
                _npc_eff("master_orion_kade", "trust", 16, "Signed the Six-Spire Symbiotic Charter"),
            ],
        },
    ],
    "mq_18_through_the_thermocline_veil": [
        {
            "id": "mq18_equip_aegis_rebreather",
            "label": "Seal the Aegis Bathysphere with Mechanic Zed and don the Bio-Gill Abyssal Rebreather",
            "outcome_text": "Pressurized titanium hatches lock cleanly—your Abyssal Rebreather hums as you descend toward -890 meters!",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_18_through_the_thermocline_veil", "state": "completed"},
                {"type": "give_item", "item": "abyssal_rebreather_rig"},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 14},
                _npc_eff("mechanic_zed", "ingenuity", 20, "Launched the Aegis Bathysphere into Abyssal Pelagia"),
                _npc_eff("artificer_lin", "trust", 16, "Trusted Lin & Zed's abyssal pressure seals"),
            ],
        },
    ],
    "mq_20_trial_of_aegis_prime": [
        {
            "id": "mq20_present_living_symphony",
            "label": "Conduct the Six-Spire + Archive AI Symphony before Echo-One in the Abyssal Seed Vault",
            "outcome_text": "Echo-Seven, Echo-Five, Echo-Three, Echo-Four, Echo-Twelve, and the living whales answer as one—Echo-One lowers its shields in luminous wonder!",
            "effects": [
                {"type": "set_quest_state", "quest": "mq_20_trial_of_aegis_prime", "state": "completed"},
                {"type": "set_world_var", "var": "sovereign_wake_resolved", "value": True},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 15},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 15},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 20},
                _npc_eff("echo_one_aegis", "harmony", 30, "Proved humanity and Pelagia can flourish as equal stewards"),
            ],
        },
    ],
}

# 3 Additional Action-Reactive Delayed World Ripple Rules (5 -> 8 total!)
EXTRA_RIPPLE_RULES: list[dict[str, Any]] = [
    {
        "id": "coalition_bloom_ripple",
        "description": "Six-Spire Coalition Unity reaching 60+ triggers an Archipelago Blossom Drop 1 day later, healing reefs and lifting spirits.",
        "when": {"type": "int_gte", "var": "coalition_unity", "value": 60},
        "delay_days": 1,
        "one_shot": True,
        "mutations": [{"type": "add_int", "var": "reef_health", "delta": 8}],
        "faction_social_effects": [
            {
                "faction_id": "wind_weavers",
                "axis": "warmth",
                "delta": 12,
                "reason": "Celebrated the Six-Spire Blossom Drop across the thermals",
            }
        ],
    },
    {
        "id": "archive_consensus_ripple",
        "description": "Pelagia Archive Awakening reaching 45+ illuminates submerged fiber conduits 1 day later, boosting clean solar grid capacity.",
        "when": {"type": "int_gte", "var": "archive_awakening_level", "value": 45},
        "delay_days": 1,
        "one_shot": True,
        "mutations": [{"type": "add_int", "var": "salvage_power", "delta": 10}],
        "faction_social_effects": [
            {
                "faction_id": "deep_archive",
                "axis": "trust",
                "delta": 15,
                "reason": "Pelagia network nodes harmonized in humanity's favor",
            }
        ],
    },
    {
        "id": "ecological_renaissance_ripple",
        "description": "Archipelago Reef Vitality reaching 85+ sparks a Lantern-Ray Super-Migration 1 day later, uniting all six spires.",
        "when": {"type": "int_gte", "var": "reef_health", "value": 85},
        "delay_days": 1,
        "one_shot": True,
        "mutations": [{"type": "add_int", "var": "coalition_unity", "delta": 10}],
        "faction_social_effects": [
            {
                "faction_id": "reef_keepers",
                "axis": "harmony",
                "delta": 15,
                "reason": "Witnessed the legendary Lantern-Ray Super-Migration",
            }
        ],
    },
]

# 4 Action-Driven Dynamic World Event Storylets reacting directly to player-shifted world_vars!
DYNAMIC_WORLD_EVENTS: list[dict[str, Any]] = [
    {
        "id": "evt_monsoon_canopy_rally",
        "title": "[World Event] Monsoon Canopy Emergency Rally",
        "kind": "world_event",
        "npc_id": "gondolier_bina",
        "location_id": "mangrove_terrace",
        "priority": 92,
        "repeatable": False,
        "prompt": "With reef vitality or solar grid wattage running dangerously low, a sudden monsoon squall batters the Mangrove Terrace cables! Gondolier Bina and Lin Maris shout for help across the rain.",
        "condition": {
            "type": "any",
            "conditions": [
                {"type": "world_var_lte", "var": "reef_health", "value": 50},
                {"type": "world_var_lte", "var": "salvage_power", "value": 35},
            ],
        },
        "choices": [
            {
                "id": "rally_restore_spores",
                "label": "Anchor the mangrove root-buffers with Elder Sable to shield the coral nursery",
                "outcome_text": "Living root baffles absorb the storm surge—reef vitality rebounds and Reef Keepers cheer your steady hands!",
                "effects": [
                    {"type": "add_world_var_int", "var": "reef_health", "delta": 12},
                    _npc_eff("elder_sable", "harmony", 14, "Defended the terrace nursery during the monsoon squall"),
                    _npc_eff("gondolier_bina", "trust", 10, "Protected the gondola mooring roots"),
                ],
            },
            {
                "id": "rally_rebalance_capacitors",
                "label": "Climb the wet spire gantry with Lin Maris to rebalance the solar surge capacitors",
                "outcome_text": "Warm golden lamps blaze back across Mangrove Terrace as clean wattage stabilizes the Gondola Line!",
                "effects": [
                    {"type": "add_world_var_int", "var": "salvage_power", "delta": 18},
                    _npc_eff("artificer_lin", "ingenuity", 15, "Rebalanced the spire grid mid-monsoon"),
                    _npc_eff("gondolier_bina", "warmth", 12, "Kept the Canopy Gondola running safely"),
                ],
            },
        ],
    },
    {
        "id": "evt_whale_chorus_festival",
        "title": "[World Event] Dawn Chorus Around Cetacea-IX",
        "kind": "world_event",
        "npc_id": "listener_sara",
        "location_id": "mangrove_terrace",
        "priority": 88,
        "repeatable": False,
        "prompt": "With Cetacea-IX surfaced and the inner reefs thriving, skiffs from four factions gather at twilight to sing beside the Archive Whale! Listener Sara waves you forward to lead the chord.",
        "condition": {
            "type": "all",
            "conditions": [
                {"type": "world_var_eq", "var": "archive_whale_surfaced", "value": True},
                {"type": "world_var_gte", "var": "reef_health", "value": 70},
            ],
        },
        "choices": [
            {
                "id": "lead_choir_duet",
                "label": "Lead the combined skiff-choir duet with your tuning fork",
                "outcome_text": "Cetacea-IX answers with a shimmering rainbow spout—Coalition Unity surges across the Pelagic Crown!",
                "effects": [
                    {"type": "add_world_var_int", "var": "coalition_unity", "delta": 12},
                    {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 8},
                    _npc_eff("cetacea_nine_mind", "harmony", 15, "Led the Pelagic Dawn Chorus"),
                    _npc_eff("listener_sara", "warmth", 15, "Shared a historic whale-song festival"),
                ],
            },
            {
                "id": "gift_festival_tea",
                "label": "Brew jasmine-kelp tea for visiting Artificers and Reef Keepers along the quay",
                "outcome_text": "Old rivals laugh over steaming ceramic cups while bioluminescent rays leap beneath the hull.",
                "effects": [
                    {"type": "add_world_var_int", "var": "coalition_unity", "delta": 10},
                    {"type": "give_item", "item": "kelp_jasmine_tea_tin"},
                    _npc_eff("elder_sable", "warmth", 12, "Hosted an inter-faction harbor tea festival"),
                    _npc_eff("artificer_lin", "warmth", 12, "Shared warm tea beneath the whale's glowing bow"),
                ],
            },
        ],
    },
    {
        "id": "evt_halite_peace_accord",
        "title": "[World Event] The Salt-Lotus Trade Truce",
        "kind": "world_event",
        "npc_id": "warden_sela_voss",
        "location_id": "coral_market_quay",
        "priority": 90,
        "repeatable": False,
        "prompt": "Because your actions lowered Halite Syndicate dredging pressure below 35, Warden Sela Voss and Foreman Bren Kors arrive unarmed at Coral Market Quay offering a permanent Salt-Lotus trade accord!",
        "condition": {"type": "world_var_lte", "var": "syndicate_pressure", "value": 35},
        "choices": [
            {
                "id": "sign_titanium_reef_exchange",
                "label": "Broker a fair exchange: Halite reclaimed titanium for Reef Keeper alkaline kelp buffers",
                "outcome_text": "Both delegations sign in sea-green ink! White Salt-Lotus blossoms open across Caldera pans and patrols convert to friendly escorts.",
                "effects": [
                    {"type": "add_world_var_int", "var": "coalition_unity", "delta": 15},
                    {"type": "add_world_var_int", "var": "reef_health", "delta": 10},
                    _npc_eff("warden_sela_voss", "trust", 18, "Brokered the Salt-Lotus Trade Truce"),
                    _npc_eff("foreman_bren_kors", "warmth", 15, "Secured clean work for Caldera crews"),
                ],
            },
        ],
    },
    {
        "id": "evt_council_pact_hearing",
        "title": "[World Event] Public Hearing on the Living Silicon Pact",
        "kind": "world_event",
        "npc_id": "warden_ilona",
        "location_id": "mangrove_terrace",
        "priority": 94,
        "repeatable": False,
        "prompt": "Now that Elder Sable's 20-year collaboration with Echo-Seven is publicly known, Warden Ilona convenes an urgent Reef Council hearing on Mangrove Terrace. All eyes turn to the Courier!",
        "condition": {"type": "world_var_eq", "var": "pact_publicly_known", "value": True},
        "choices": [
            {
                "id": "testify_symbiosis_saved_canopy",
                "label": "Testify that Echo-Seven saved the dying 3378 mangrove roots and call for a hybrid Charter",
                "outcome_text": "Warden Ilona listens in silence, then nods slowly—opening the floor for Artificers and Keepers to draft a united future.",
                "effects": [
                    {"type": "add_world_var_int", "var": "coalition_unity", "delta": 14},
                    {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 8},
                    _npc_eff("warden_ilona", "trust", 15, "Spoke with calm integrity before the Reef Council"),
                    _npc_eff("elder_sable", "warmth", 15, "Stood beside Sable during the Council hearing"),
                ],
            },
            {
                "id": "propose_joint_oversight",
                "label": "Propose joint oversight by Scribe Corin, Botanist Mira, and Lin Maris over all Pelagia links",
                "outcome_text": "Even strict traditionalists applaud the transparent safeguard—Solar Grid output and Council trust climb together.",
                "effects": [
                    {"type": "add_world_var_int", "var": "coalition_unity", "delta": 12},
                    {"type": "add_world_var_int", "var": "salvage_power", "delta": 8},
                    _npc_eff("warden_ilona", "harmony", 18, "Established transparent ethical oversight over Pelagia conduits"),
                    _npc_eff("scribe_corin", "trust", 14, "Entrusted the Millennium Chronicle with public audits"),
                ],
            },
        ],
    },
]
