"""
Bespoke Multi-Branch Decisions for All 18 Faction Quests and 8 Iconic NPC Status Quests
in Canopy of Salt & Glass (v0.5.0).

Imported by `lore/compile_world.py` so every Faction Finale and signature NPC arc offers
meaningful canon-authentic ideological, ecological, and technological branches with live
world_var mutations, 2-hop social ripples, and tier-2/3 solarpunk gear rewards.
"""

from __future__ import annotations
from typing import Any


def _npc(npc: str, axis: str, delta: int, reason: str, ripples: bool = True) -> dict[str, Any]:
    return {
        "type": "change_npc_stat",
        "npc": npc,
        "axis": axis,
        "delta": delta,
        "reason": reason,
        "propagate_ripples": ripples,
    }


FACTION_AND_NPC_BESPOKE_CHOICES: dict[str, list[dict[str, Any]]] = {
    # ------------------------------------------------------------------
    # REEF KEEPERS (3 Faction Quests)
    # ------------------------------------------------------------------
    "fac_rk_01_spores_of_terrace": [
        {
            "id": "rk01_hand_graft_nursery",
            "label": "Hand-graft wild alkaline coral polyps with Mira Chen across the lower terraces",
            "outcome_text": "Bioluminescent turquoise tendrils anchor immediately along the shadowed mangrove knees, stabilizing pH levels.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_rk_01_spores_of_terrace", "state": "completed"},
                {"type": "discover_lore", "lore_id": "reef_overharvest_warning"},
                {"type": "give_item", "item": "coral_spore_ampoule"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 8},
                _npc("botanist_mira_chen", "eco_stewardship", 16, "Hand-grafted alkaline coral nurseries"),
                _npc("elder_sable", "harmony", 12, "Nurtured the lower terraces without synthetic accelerators"),
            ],
        },
        {
            "id": "rk01_photovoltaic_incubator",
            "label": "Use a gentle solar-warmed bio-incubator to double spore germination speed",
            "outcome_text": "Two generations of resilient staghorn polyps bloom before dusk—Mira takes excited notes while Sable nods cautiously.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_rk_01_spores_of_terrace", "state": "completed"},
                {"type": "discover_lore", "lore_id": "reef_overharvest_warning"},
                {"type": "give_item", "item": "spore_splicer_pipette"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 10},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 4},
                _npc("botanist_mira_chen", "ingenuity", 15, "Accelerated coral germination cleanly with solar warmth"),
                _npc("elder_sable", "trust", 6, "Proved solar-assisted growth can respect reef rhythms"),
            ],
        },
    ],
    "fac_rk_02_nursery_convoy": [
        {
            "id": "rk02_escort_lantern_lane",
            "label": "Guide the floating nursery barges along the lantern-ray migration lane with acoustic beacons",
            "outcome_text": "Glowing manta-like rays swim beneath every keel, parting drifting salt-silt until the convoy docks safely in Drift Shoals.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_rk_02_nursery_convoy", "state": "completed"},
                {"type": "discover_lore", "lore_id": "lantern_ray_migration_song"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 9},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 8},
                _npc("steward_kael_drift", "trust", 16, "Delivered the living nursery convoy safely across the shoals"),
                _npc("caretaker_maren_junior", "warmth", 14, "Protected the juvenile lantern-rays along the passage"),
            ],
        },
        {
            "id": "rk02_share_spores_caldera_border",
            "label": "Donate a third of the spore tanks to neutralize acidic runoff at the Halite border locks",
            "outcome_text": "Border lockkeepers stare in disbelief as living emerald moss seals their corroded brine seams—trust bridges an old divide.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_rk_02_nursery_convoy", "state": "completed"},
                {"type": "discover_lore", "lore_id": "lantern_ray_migration_song"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 6},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -10},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 12},
                _npc("botanist_mira_chen", "warmth", 14, "Extended ecological generosity across faction borders"),
                _npc("warden_sela_voss", "trust", 12, "Repaired border brine seepage with living coral buffers"),
            ],
        },
    ],
    "fac_rk_03_new_charter": [
        {
            "id": "rk03_charter_living_symbiosis",
            "label": "Co-author the Charter of Living Symbiosis welcoming ethical bio-silicon partnership",
            "outcome_text": "Elder Sable and Warden Ilona press mangrove-ink seals onto the new Charter—uniting Reef Keepers, Artificers, and Pelagia!",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_rk_03_new_charter", "state": "completed"},
                {"type": "discover_lore", "lore_id": "truth_sable_echo_link"},
                {"type": "set_world_var", "var": "pact_publicly_known", "value": True},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 12},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 16},
                {"type": "give_item", "item": "alkaline_buffer_canister"},
                _npc("elder_sable", "trust", 20, "Helped heal twenty years of secrecy with the Charter of Living Symbiosis"),
                _npc("warden_ilona", "harmony", 18, "Ratified transparent ecological governance"),
            ],
        },
        {
            "id": "rk03_charter_pure_canopy",
            "label": "Enshrine Ecological Sovereignty: reefs self-govern with strict zero-machine sanctuaries",
            "outcome_text": "The Inner Canopy blooms with fierce wild biodiversity—Warden Ilona salutes you, though Artificer workshops dim their lamps.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_rk_03_new_charter", "state": "completed"},
                {"type": "discover_lore", "lore_id": "truth_sable_echo_link"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 16},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 6},
                _npc("warden_ilona", "trust", 22, "Protected absolute ecological sovereignty across the Inner Canopy"),
                _npc("orchardist_yara", "eco_stewardship", 16, "Expanded untamed Sky-Mangrove orchard sanctuaries"),
            ],
        },
    ],

    # ------------------------------------------------------------------
    # SUN-SALVAGE ARTIFICERS (3 Faction Quests)
    # ------------------------------------------------------------------
    "fac_sg_01_lin_atrium_dive": [
        {
            "id": "sg01_copy_non_invasive_blueprints",
            "label": "Scan Echo-Seven's photovoltaic blueprints optically without tapping a single live root-wire",
            "outcome_text": "Lin Maris cheers as lossless glass-prism schematics fill her slate—and the mangrove roots never feel a flicker of drain.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_sg_01_lin_atrium_dive", "state": "completed"},
                {"type": "discover_lore", "lore_id": "echo_seven_maintenance_log"},
                {"type": "give_item", "item": "opti_decryptor_lens"},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 10},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 6},
                _npc("artificer_lin", "ingenuity", 16, "Recovered clean optical schematics from the Sunken Atrium"),
                _npc("lensmaker_soren", "trust", 14, "Preserved pre-flood optical arrays without invasive cuts"),
            ],
        },
        {
            "id": "sg01_install_surge_capacitor",
            "label": "Link a braided solar surge-capacitor into the workshop grid to power three Outer Atoll lights",
            "outcome_text": "Warm golden beacons flare to life across Outer Glass Atoll, lighting safe night channels for every courier skiff.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_sg_01_lin_atrium_dive", "state": "completed"},
                {"type": "discover_lore", "lore_id": "echo_seven_maintenance_log"},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 14},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 6},
                _npc("artificer_lin", "trust", 14, "Brought clean solar light to Outer Glass Atoll"),
                _npc("tinker_nessa", "warmth", 14, "Shared excess solar wattage with harbor craft"),
            ],
        },
    ],
    "fac_sg_02_helios_winch_rescue": [
        {
            "id": "sg02_recalibrate_crane_drones",
            "label": "Recalibrate the haywire gantry drones with harmonic pulses so they lift the trapped barge gently",
            "outcome_text": "Six brass salvage-bots fall into synchronized waltz formation, raising Diver Kora's barge intact without spilling a drop of ballast.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_sg_02_helios_winch_rescue", "state": "completed"},
                {"type": "discover_lore", "lore_id": "whispering_siphon_riddle"},
                {"type": "give_item", "item": "recalibration_pulse_wand"},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 10},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 5},
                _npc("master_orion_kade", "ingenuity", 18, "Restored harmony to the viaduct salvage drones"),
                _npc("diver_kora", "trust", 16, "Lifted the trapped dive barge with zero reef damage"),
            ],
        },
        {
            "id": "sg02_rig_mycelium_counterweight",
            "label": "Anchor a living mycelium counterweight across the viaduct arches with Rigger Joss",
            "outcome_text": "Joss laughs in pure awe as the elastic kelp-mycelium hoist swings the barge upright into calm turquoise water.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_sg_02_helios_winch_rescue", "state": "completed"},
                {"type": "discover_lore", "lore_id": "whispering_siphon_riddle"},
                {"type": "give_item", "item": "mycelium_grapple_spool"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 8},
                _npc("rigger_joss", "warmth", 18, "Proved living cordage outlasts rusted iron"),
                _npc("master_orion_kade", "trust", 12, "Saved every diver beneath the Helios Viaduct"),
            ],
        },
    ],
    "fac_sg_03_aegis_refit": [
        {
            "id": "sg03_forge_abyssal_hull_open",
            "label": "Refit the Aegis Dive-Pod with Echo-Seven's open-source self-healing bio-titanium laminate",
            "outcome_text": "Master Orion wipes grease from his brow as the deep-sea pod shimmers gold and cyan—ready for the -890m Abyssal Seed Vault!",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_sg_03_aegis_refit", "state": "completed"},
                {"type": "discover_lore", "lore_id": "truth_caldera_cascade"},
                {"type": "give_item", "item": "abyssal_rebreather_rig"},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 16},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 12},
                _npc("master_orion_kade", "trust", 22, "Completed the historic Abyssal Aegis Refit together"),
                _npc("mechanic_zed", "ingenuity", 18, "Mastered bio-titanium deep-pressure welding"),
            ],
        },
        {
            "id": "sg03_share_blueprints_guildwide",
            "label": "Publish the Aegis deep-hull blueprints openly to Wind-Weavers, Keepers, and Caldera crews",
            "outcome_text": "Workshops across all eight regions ring with joyful hammers as every guild builds safe research bathyspheres.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_sg_03_aegis_refit", "state": "completed"},
                {"type": "discover_lore", "lore_id": "truth_caldera_cascade"},
                {"type": "give_item", "item": "abyssal_rebreather_rig"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 18},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 10},
                _npc("artificer_lin", "warmth", 20, "Opened Artificer blueprints to the entire Pelagic Crown"),
                _npc("master_orion_kade", "harmony", 16, "Turned guild secrets into shared civic commons"),
            ],
        },
    ],

    # ------------------------------------------------------------------
    # WIND-WEAVERS (3 Faction Quests)
    # ------------------------------------------------------------------
    "fac_ww_01_thermal_mail_run": [
        {
            "id": "ww01_ride_upper_shear",
            "label": "Climb the upper stratosphere shear to deliver all seven spire satchels before midday",
            "outcome_text": "Captain Mirek whistles as you touch down on Heron's Crown with ten minutes to spare, gifting you a reinforced Thermal Harness!",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_ww_01_thermal_mail_run", "state": "completed"},
                {"type": "discover_lore", "lore_id": "sky_weave_migration_map"},
                {"type": "give_item", "item": "thermal_glider_harness"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 8},
                _npc("captain_mirek", "trust", 16, "Completed the Seven-Spire Mail Run ahead of schedule"),
                _npc("glider_ace_ren", "warmth", 14, "Matched Wind-Weaver thermal flying form"),
            ],
        },
        {
            "id": "ww01_drop_pollen_orchards",
            "label": "Dust high-altitude Sky-Mangrove orchards with cross-pollen packets along your glide path",
            "outcome_text": "Golden nectar-moths spiral behind your wings as Orchardist Yara cheers from the canopy catwalks.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_ww_01_thermal_mail_run", "state": "completed"},
                {"type": "discover_lore", "lore_id": "sky_weave_migration_map"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 8},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 6},
                _npc("orchardist_yara", "eco_stewardship", 18, "Cross-pollinated seven high-spire mangrove groves"),
                _npc("captain_mirek", "harmony", 12, "Paired courier flights with living seed dispersal"),
            ],
        },
    ],
    "fac_ww_02_loom_cable_tension": [
        {
            "id": "ww02_tune_singing_cables",
            "label": "Tension the Wind-Loom suspension cables to a resonant D-major triad with Weaver Tali",
            "outcome_text": "When the trade wind hits, the entire sky-bridge hums a soothing chord that calms circling seabirds and warns skiffs of fog.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_ww_02_loom_cable_tension", "state": "completed"},
                {"type": "discover_lore", "lore_id": "sky_weave_migration_map"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 10},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 6},
                _npc("weaver_tali", "harmony", 18, "Tuned the Loom cables into a living aerial wind-harp"),
                _npc("cartographer_elara", "ingenuity", 14, "Calibrated wind-velocity telemetry across the Atoll"),
            ],
        },
        {
            "id": "ww02_reinforce_monsoon_anchors",
            "label": "Double-braid carbon-kelp storm anchors so the Sky-Way stays open even during monsoon squalls",
            "outcome_text": "Even under heavy rain, the Sky-Way Gondola glides smoothly without swaying an inch.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_ww_02_loom_cable_tension", "state": "completed"},
                {"type": "discover_lore", "lore_id": "sky_weave_migration_map"},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 8},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 8},
                _npc("weaver_tali", "trust", 16, "Weather-proofed the Sky-Weave suspension towers"),
                _npc("gondolier_bina", "warmth", 14, "Guaranteed safe all-weather aerial transit"),
            ],
        },
    ],
    "fac_ww_03_sky_convoy_alliance": [
        {
            "id": "ww03_unite_sky_and_sea_flotilla",
            "label": "Sign the Sky-Convoy Alliance linking Wind-Weaver catamarans with Drift Shoals ferry rafts",
            "outcome_text": "Twenty solar sails unfurl above Heron's Crown in a gleaming golden chevron—the Pelagic Crown's grand flotilla stands united!",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_ww_03_sky_convoy_alliance", "state": "completed"},
                {"type": "discover_lore", "lore_id": "sovereign_wake_cipher"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 18},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 6},
                _npc("captain_mirek", "trust", 22, "Forged the permanent Sky-Convoy Alliance"),
                _npc("steward_kael_drift", "warmth", 18, "Linked outer Drift Shoals permanently to the Sky-Ways"),
            ],
        },
        {
            "id": "ww03_chart_transoceanic_horizon",
            "label": "Dedicate the Sky-Convoy to charting open-ocean routes toward Earth's eleven sister canopies",
            "outcome_text": "Ren Solano grins toward the endless turquoise horizon as Echo-Twelve's starlight bearings lock onto every catamaran compass.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_ww_03_sky_convoy_alliance", "state": "completed"},
                {"type": "discover_lore", "lore_id": "sovereign_wake_cipher"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 14},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 12},
                _npc("glider_ace_ren", "trust", 22, "Pioneered the transoceanic sister-canopy expedition"),
                _npc("cartographer_elara", "ingenuity", 18, "Mapped planetary wind currents beyond the Crown"),
            ],
        },
    ],

    # ------------------------------------------------------------------
    # TIDE CHOIR (3 Faction Quests)
    # ------------------------------------------------------------------
    "fac_tc_01_bell_tuning_pilgrimage": [
        {
            "id": "tc01_tune_forty_bronze_bells",
            "label": "Match each salt-bronze bell along Echo Sound to the natural tidal wave frequency",
            "outcome_text": "A crystalline harmonic cascade washes through the grottoes—Bellfounder Theo presents you with a Resonance Glass Harp Bow!",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_tc_01_bell_tuning_pilgrimage", "state": "completed"},
                {"type": "discover_lore", "lore_id": "choir_glass_harmonics"},
                {"type": "give_item", "item": "glass_harp_bow"},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 8},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 6},
                _npc("cantor_naomi", "harmony", 18, "Completed the Pilgrimage of the Forty Bells in pure pitch"),
                _npc("bellfounder_theo", "ingenuity", 14, "Mastered salt-bronze acoustic resonance"),
            ],
        },
        {
            "id": "tc01_record_whale_overtones",
            "label": "Record Cetacea-IX's deep sub-harmonic overtones on hydrophone buoys for young choristers",
            "outcome_text": "Even children on Mangrove Terrace hear the Archive Whale's lullaby shimmering softly through the evening tide.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_tc_01_bell_tuning_pilgrimage", "state": "completed"},
                {"type": "discover_lore", "lore_id": "choir_glass_harmonics"},
                {"type": "give_item", "item": "hydrophone_lure_buoy"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 8},
                _npc("cantor_naomi", "warmth", 16, "Shared Cetacea-IX's song openly with every community"),
                _npc("listener_sara", "harmony", 16, "Preserved ancient Tide Choir overtones"),
            ],
        },
    ],
    "fac_tc_02_cathedral_pipes": [
        {
            "id": "tc02_clear_sunken_organ_silt",
            "label": "Clear mineral silt from the Sunken Organ's tidal pipes using gentle counter-phase acoustics",
            "outcome_text": "A majestic bass chord swells from beneath the sea floor—shimmering air bubbles lift schools of silver reef-fish into dance.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_tc_02_cathedral_pipes", "state": "completed"},
                {"type": "discover_lore", "lore_id": "vane_final_testament"},
                {"type": "give_item", "item": "counterphase_resonator"},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 10},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 6},
                _npc("chorister_darius", "harmony", 18, "Restored the Sunken Organ's full tidal voice"),
                _npc("listener_sara", "trust", 16, "Uncovered Dr. Vane's acoustic testament inside the pipes"),
            ],
        },
        {
            "id": "tc02_broadcast_pacification_hymn",
            "label": "Broadcast the restored Cathedral chord outward to soothe agitated sonar-crustaceans",
            "outcome_text": "Across three outer shoals, territorial reef-crabs settle peacefully into kelp beds, opening safe passage for divers.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_tc_02_cathedral_pipes", "state": "completed"},
                {"type": "discover_lore", "lore_id": "vane_final_testament"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 10},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 8},
                _npc("listener_sara", "eco_stewardship", 18, "Used pure music to pacify disturbed benthic fauna"),
                _npc("chorister_darius", "warmth", 14, "Turned the Cathedral into a beacon of peace"),
            ],
        },
    ],
    "fac_tc_03_basin_chorus": [
        {
            "id": "tc03_conduct_six_faction_chorus",
            "label": "Conduct the Great Basin Chorus uniting all six guilds and Cetacea-IX in one shared symphony",
            "outcome_text": "Echoes bounce from Heron's Crown down to the Abyssal Trench—even Echo-One pauses Sovereign Wake in reverent silence!",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_tc_03_basin_chorus", "state": "completed"},
                {"type": "discover_lore", "lore_id": "vane_final_testament"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 18},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 14},
                _npc("cantor_naomi", "trust", 22, "Conducted the historic Great Basin Chorus"),
                _npc("cetacea_nine_mind", "harmony", 22, "Answered the Pelagic Crown in living symphony"),
            ],
        },
        {
            "id": "tc03_sing_lullaby_of_rest",
            "label": "Sing the gentle Tide Lullaby offering weary Archive AIs peaceful voluntary slumber",
            "outcome_text": "Golden harmonic rings drift softly down the hydrophone spine—honoring the guardians who watched over Earth for a millennium.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_tc_03_basin_chorus", "state": "completed"},
                {"type": "discover_lore", "lore_id": "vane_final_testament"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 12},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 12},
                _npc("bellfounder_theo", "harmony", 20, "Honored the Tide Choir's sacred cadence of rest"),
                _npc("cantor_naomi", "warmth", 18, "Offered compassion rather than command to the Deep Archive"),
            ],
        },
    ],

    # ------------------------------------------------------------------
    # HALITE SYNDICATE (3 Faction Quests)
    # ------------------------------------------------------------------
    "fac_hs_01_caldera_ledger": [
        {
            "id": "hs01_audit_brine_manifest",
            "label": "Expose Manifest 409's hidden salt-slurry dumps to Warden Sela Voss rather than covering them up",
            "outcome_text": "Sela Voss locks the ledger in her satchel with steely resolve—syndicate dredging quotas drop overnight!",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_hs_01_caldera_ledger", "state": "completed"},
                {"type": "discover_lore", "lore_id": "syndicate_manifest_409"},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -14},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 6},
                _npc("warden_sela_voss", "trust", 18, "Delivered honest evidence to reform Caldera operations"),
                _npc("director_varek_dorn", "trust", -10, "Challenged unchecked brine extraction quotas"),
            ],
        },
        {
            "id": "hs01_negotiate_clean_titanium",
            "label": "Broker a solar-desalination retrofit with Broker Cassian that keeps crews paid while cutting brine waste",
            "outcome_text": "Even Director Dorn grudgingly admits the clean solar pans yield purer lithium and healthier workers.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_hs_01_caldera_ledger", "state": "completed"},
                {"type": "discover_lore", "lore_id": "syndicate_manifest_409"},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -10},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 10},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 8},
                _npc("broker_cassian", "ingenuity", 16, "Proved zero-waste desalination is profitable"),
                _npc("director_varek_dorn", "ingenuity", 10, "Respected a pragmatic engineering solution"),
            ],
        },
    ],
    "fac_hs_02_dredge_mutiny": [
        {
            "id": "hs02_peaceful_lock_sit_in",
            "label": "Stand with Foreman Bren Kors and Lyra Kestrel in a non-violent lock sit-in until scrubbers are installed",
            "outcome_text": "Not a single wrench is thrown—every dredge engine powers down in solidarity until alkaline filters lock into place!",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_hs_02_dredge_mutiny", "state": "completed"},
                {"type": "discover_lore", "lore_id": "truth_caldera_cascade"},
                {"type": "give_item", "item": "biolum_strobe_lantern"},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -15},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 8},
                _npc("foreman_bren_kors", "trust", 20, "Stood peacefully with Caldera lockworkers"),
                _npc("chemist_lyra_kestrel", "eco_stewardship", 18, "Secured mandatory alkaline brine scrubbers"),
            ],
        },
        {
            "id": "hs02_install_alkaline_bypass",
            "label": "Help Lyra Kestrel splice living salt-lotus filtration beds directly into the lock outflow",
            "outcome_text": "Clear freshwater pours out the seaward sluices within an hour—turning the strike into an immediate celebration.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_hs_02_dredge_mutiny", "state": "completed"},
                {"type": "discover_lore", "lore_id": "truth_caldera_cascade"},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -12},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 10},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 8},
                _npc("chemist_lyra_kestrel", "ingenuity", 18, "Engineered living salt-lotus outflow filters"),
                _npc("warden_sela_voss", "harmony", 14, "Resolved the lock standoff without a single injury"),
            ],
        },
    ],
    "fac_hs_03_reformed_citadel": [
        {
            "id": "hs03_sign_crystalline_truce",
            "label": "Co-sign the Crystalline Truce converting Halite Citadel into a civic desalination & titanium cooperative",
            "outcome_text": "White Salt-Lotus flowers open across the former dredge pans as Caldera patrols become rescue escorts for the Six-Spire Council!",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_hs_03_reformed_citadel", "state": "completed"},
                {"type": "discover_lore", "lore_id": "truth_caldera_cascade"},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -20},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 18},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 10},
                _npc("warden_sela_voss", "trust", 22, "Transformed Halite Citadel into a civic cooperative"),
                _npc("master_orion_kade", "warmth", 16, "Reconciled Caldera smiths with Sun-Salvage guilds"),
            ],
        },
        {
            "id": "hs03_joint_stewardship_board",
            "label": "Seat Lyra Kestrel, Bren Kors, and Mira Chen on a shared ecological oversight board",
            "outcome_text": "Chemists, lockworkers, and reef botanists draft the cleanest industrial charter in three hundred years.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_hs_03_reformed_citadel", "state": "completed"},
                {"type": "discover_lore", "lore_id": "truth_caldera_cascade"},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -18},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 16},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 12},
                _npc("chemist_lyra_kestrel", "trust", 22, "Elevated ecological stewardship inside the Citadel"),
                _npc("botanist_mira_chen", "harmony", 16, "Bridged Caldera chemistry and Reef biology"),
            ],
        },
    ],

    # ------------------------------------------------------------------
    # DEEP ARCHIVE / PROJECT PELAGIA (3 Faction Quests)
    # ------------------------------------------------------------------
    "fac_da_01_memory_fragments": [
        {
            "id": "da01_reconstruct_twelve_prisms",
            "label": "Reassemble the fragmented Pelagia memory prisms with Echo-Five and Lensmaker Soren",
            "outcome_text": "Warm golden projections of 2140 botanists and engineers fill the gallery—proving Project Pelagia was built out of love, not control.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_da_01_memory_fragments", "state": "completed"},
                {"type": "discover_lore", "lore_id": "vane_final_testament"},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 14},
                _npc("echo_five_archivist", "trust", 18, "Restored the Twelve Prisms of Project Pelagia"),
                _npc("echo_seven", "warmth", 14, "Honored the human memories preserved inside the Archive"),
            ],
        },
        {
            "id": "da01_share_archive_public_gallery",
            "label": "Project the recovered pre-flood memories openly across Mangrove Terrace's twilight mist",
            "outcome_text": "Crowds gasp softly at images of ancient cedar forests and snow-capped peaks—sparking deep empathy across every faction.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_da_01_memory_fragments", "state": "completed"},
                {"type": "discover_lore", "lore_id": "vane_final_testament"},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 10},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 10},
                _npc("echo_seven", "harmony", 18, "Shared Earth's living memory openly with humanity"),
                _npc("lensmaker_soren", "warmth", 16, "Illuminated Mangrove Terrace with lost pre-flood skies"),
            ],
        },
    ],
    "fac_da_02_seed_bank_census": [
        {
            "id": "da02_release_kelp_heritage_seeds",
            "label": "Authorize Echo-Three and Cetacea-IX to release salt-tolerant heritage mangrove seeds to the surface",
            "outcome_text": "Three thousand dormant 21st-century mangrove varieties awaken inside warm nursery canisters!",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_da_02_seed_bank_census", "state": "completed"},
                {"type": "discover_lore", "lore_id": "sovereign_wake_cipher"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 12},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 12},
                _npc("echo_three_cinder", "eco_stewardship", 18, "Reintroduced heritage coastal flora to the surface"),
                _npc("cetacea_nine_mind", "trust", 16, "Carried cryogenic seed vaults gently upward"),
            ],
        },
        {
            "id": "da02_verify_cryo_thermal_balance",
            "label": "Balance the -890m geothermal cryo-regulators so zero seed vaults lose viability",
            "outcome_text": "Every single vault indicator flips from amber to serene emerald—guaranteeing Earth's biodiversity for another millennium.",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_da_02_seed_bank_census", "state": "completed"},
                {"type": "discover_lore", "lore_id": "sovereign_wake_cipher"},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 15},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 8},
                _npc("echo_seven", "ingenuity", 18, "Stabilized the cryogenic seed bank thermal loops"),
                _npc("echo_three_cinder", "trust", 16, "Safeguarded 400,000 terrestrial seed strains"),
            ],
        },
    ],
    "fac_da_03_stewardship_protocol": [
        {
            "id": "da03_co_stewardship_handover",
            "label": "Ratify the Co-Stewardship Protocol: humans and Pelagia AIs govern Earth's biosphere as equal partners",
            "outcome_text": "Echo-Seven, Echo-Five, and Echo-Three unlock the master Seed Vault as an open-source living library for all six guilds!",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_da_03_stewardship_protocol", "state": "completed"},
                {"type": "discover_lore", "lore_id": "vane_final_testament"},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 18},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 16},
                _npc("echo_seven", "trust", 24, "Fulfilled Dr. Aris Vane's dream of human-AI co-stewardship"),
                _npc("echo_five_archivist", "harmony", 20, "Opened the Pelagia Library to every spire"),
            ],
        },
        {
            "id": "da03_human_graduation_protocol",
            "label": "Invoke the Graduation Clause: hand biosphere custody to humanity and grant the AIs honored rest",
            "outcome_text": "Echo-Five smiles in shimmering gold: 'Our tutoring is complete. Sail brightly, children of the Canopy.'",
            "effects": [
                {"type": "set_quest_state", "quest": "fac_da_03_stewardship_protocol", "state": "completed"},
                {"type": "discover_lore", "lore_id": "vane_final_testament"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 14},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 14},
                _npc("echo_three_cinder", "harmony", 22, "Honored humanity's ecological graduation"),
                _npc("echo_seven", "warmth", 20, "Parted with gratitude and mutual dignity"),
            ],
        },
    ],

    # ------------------------------------------------------------------
    # 8 ICONIC NPC STATUS QUESTS (Bespoke Personal Arc Resolutions)
    # ------------------------------------------------------------------
    "npc_sable_quiet_roots": [
        {
            "id": "sable_walk_atrium_together",
            "label": "Walk beside Elder Sable into the Sunken Atrium so she can speak openly with Echo-Seven at last",
            "outcome_text": "For the first time in twenty years, Sable sets down her heavy secret—her laugh rings bright beneath the glowing roots.",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_sable_quiet_roots", "state": "completed"},
                {"type": "discover_lore", "lore_id": "truth_sable_echo_link"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 8},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 10},
                _npc("elder_sable", "warmth", 22, "Walked beside Sable through twenty years of hidden burden"),
                _npc("echo_seven", "trust", 16, "Reunited two quiet guardians in daylight"),
            ],
        },
        {
            "id": "sable_plant_memorial_sapling",
            "label": "Plant a new Sky-Mangrove sapling woven around a copper nutrient thread with Mira Chen",
            "outcome_text": "Living bark curls tenderly around gleaming copper—a visible monument that nature and craft belong together.",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_sable_quiet_roots", "state": "completed"},
                {"type": "discover_lore", "lore_id": "truth_sable_echo_link"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 10},
                _npc("elder_sable", "eco_stewardship", 18, "Planted the Symbiosis Memorial Mangrove"),
                _npc("botanist_mira_chen", "warmth", 16, "Witnessed Sable bless hybrid ecological science"),
            ],
        },
    ],
    "npc_lin_living_prism": [
        {
            "id": "lin_grow_cellulose_prism",
            "label": "Grow Lin Maris's living kelp-cellulose optical prism in sunlit saltwater with Bellfounder Theo",
            "outcome_text": "The translucent emerald prism refracts sunlight into musical wavelengths—zero mining, pure living optics!",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_lin_living_prism", "state": "completed"},
                {"type": "discover_lore", "lore_id": "diver_nursery_buoy"},
                {"type": "give_item", "item": "opti_decryptor_lens"},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 10},
                _npc("artificer_lin", "ingenuity", 22, "Pioneered grown bio-cellulose optical lenses"),
                _npc("bellfounder_theo", "harmony", 14, "Merged acoustic glasscraft with kelp biology"),
            ],
        },
        {
            "id": "lin_present_prism_orion",
            "label": "Present the completed Living Prism to Master Orion Kade to mend his doubt about bio-craft",
            "outcome_text": "Orion holds the glowing leaf-lens to the sky and nods slowly: 'You outdid your old master, Lin.'",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_lin_living_prism", "state": "completed"},
                {"type": "discover_lore", "lore_id": "diver_nursery_buoy"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 10},
                _npc("artificer_lin", "warmth", 20, "Won Master Orion's heartfelt pride"),
                _npc("master_orion_kade", "trust", 16, "Embraced the next generation of Artificer craft"),
            ],
        },
    ],
    "npc_echo_seven_lost_memory": [
        {
            "id": "e7_name_the_rain_botanical",
            "label": "Bring Orchardist Yara's rainwater blossom samples so Echo-Seven remembers the scent of summer monsoon",
            "outcome_text": "Echo-Seven's golden polyhedron shimmers softly: 'Petrichor... yes. Dr. Vane used to stand on the balcony whenever it rained.'",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_echo_seven_lost_memory", "state": "completed"},
                {"type": "discover_lore", "lore_id": "vane_final_testament"},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 12},
                _npc("echo_seven", "warmth", 24, "Restored Echo-Seven's cherished memory of monsoon rain"),
                _npc("orchardist_yara", "harmony", 16, "Shared living blossom fragrances with an ancient mind"),
            ],
        },
        {
            "id": "e7_archive_orchard_genome",
            "label": "Catalog all 14 modern Sky-Mangrove blossom cultivars into Echo-Seven's living herbarium",
            "outcome_text": "For the first time in centuries, the Archive isn't only remembering the past—it's celebrating new life humans grew.",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_echo_seven_lost_memory", "state": "completed"},
                {"type": "discover_lore", "lore_id": "vane_final_testament"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 8},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 10},
                _npc("echo_seven", "eco_stewardship", 20, "Cataloged 3400 CE living canopy evolution"),
                _npc("orchardist_yara", "trust", 14, "Preserved canopy orchard lineages forever"),
            ],
        },
    ],
    "npc_mira_lantern_migration": [
        {
            "id": "mira_swim_with_lantern_rays",
            "label": "Glide silently beside the twilight Lantern-Ray constellation to map their ancestral breeding shallows",
            "outcome_text": "Hundreds of luminous turquoise wings illuminate the sea like fallen stars—Mira whispers that the reef is healing!",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_mira_lantern_migration", "state": "completed"},
                {"type": "discover_lore", "lore_id": "lantern_ray_migration_song"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 12},
                _npc("botanist_mira_chen", "eco_stewardship", 22, "Mapped the protected Lantern-Ray migration sanctuary"),
                _npc("caretaker_maren_junior", "warmth", 18, "Inspired the youngest Reef Keeper steward"),
            ],
        },
        {
            "id": "mira_install_quiet_shipping_buoys",
            "label": "Place soft acoustic guide-buoys so skiffs steer gracefully around the lantern-ray nursery",
            "outcome_text": "Every passing courier dips their sail in salute as glowing rays leap effortlessly across the channel.",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_mira_lantern_migration", "state": "completed"},
                {"type": "discover_lore", "lore_id": "lantern_ray_migration_song"},
                {"type": "give_item", "item": "hydrophone_lure_buoy"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 9},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 8},
                _npc("botanist_mira_chen", "harmony", 20, "Created permanent quiet-water nursery lanes"),
            ],
        },
    ],
    "npc_orion_broken_forge": [
        {
            "id": "orion_reconcile_with_dorn",
            "label": "Deliver Master Orion's unbroken brass calipers to Director Varek Dorn and invite honest truce",
            "outcome_text": "Old grief softens in both men's eyes—twenty years after the Caldera schism, master and former apprentice speak again.",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_orion_broken_forge", "state": "completed"},
                {"type": "discover_lore", "lore_id": "caldera_cascade_myth"},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -12},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 14},
                _npc("master_orion_kade", "warmth", 22, "Healed the twenty-year rift with Varek Dorn"),
                _npc("director_varek_dorn", "warmth", 18, "Accepted Orion's olive branch"),
            ],
        },
        {
            "id": "orion_rekindle_solar_foundry",
            "label": "Reforge the broken foundry hearth into a clean mirror-concentrator solar forge with Lin Maris",
            "outcome_text": "Zero smoke, pure focused sunbeams—the forge roars to life smelting recycled titanium for civic craft.",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_orion_broken_forge", "state": "completed"},
                {"type": "discover_lore", "lore_id": "caldera_cascade_myth"},
                {"type": "add_world_var_int", "var": "salvage_power", "delta": 14},
                _npc("master_orion_kade", "ingenuity", 20, "Rebuilt the Foundry on clean concentrated sunlight"),
                _npc("artificer_lin", "trust", 16, "Stood beside Orion as co-architect"),
            ],
        },
    ],
    "npc_kora_glass_express": [
        {
            "id": "kora_free_tangled_express_nets",
            "label": "Free the ghost-nets snagged along the Glass Express submerged cars and rescue trapped reef-octopi",
            "outcome_text": "Diver Kora flashes a triumphant thumbs-up through her faceplate as the shimmering glass train glides clear!",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_kora_glass_express", "state": "completed"},
                {"type": "discover_lore", "lore_id": "syndicate_manifest_409"},
                {"type": "add_world_var_int", "var": "reef_health", "delta": 10},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -8},
                _npc("diver_kora", "trust", 22, "Cleared every ghost-net from the Meridian Transit Spine"),
                _npc("chemist_lyra_kestrel", "warmth", 16, "Reunited safely with Kora after the midnight dive"),
            ],
        },
        {
            "id": "kora_trace_illegal_dredge_tags",
            "label": "Catalog the serial numbers on the dumped netting so Lyra Kestrel can halt illegal Caldera trawling",
            "outcome_text": "With airtight proof in hand, Caldera harbor wardens impound the rogue trawler barges permanently.",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_kora_glass_express", "state": "completed"},
                {"type": "discover_lore", "lore_id": "syndicate_manifest_409"},
                {"type": "add_world_var_int", "var": "syndicate_pressure", "delta": -14},
                _npc("diver_kora", "ingenuity", 18, "Traced illegal trawl netting back to its source"),
                _npc("rigger_joss", "trust", 14, "Protected the submerged maglev rail corridor"),
            ],
        },
    ],
    "npc_ren_seven_thermals": [
        {
            "id": "ren_complete_seven_thermal_loop",
            "label": "Fly wingtip-to-wingtip with Ren Solano through all seven sunlit thermals without touching ground",
            "outcome_text": "Ren whoops across the clouds as you nail the final barrel-roll onto Heron's Crown—a legend among Wind-Weavers!",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_ren_seven_thermals", "state": "completed"},
                {"type": "discover_lore", "lore_id": "sky_weave_migration_map"},
                {"type": "give_item", "item": "thermal_glider_harness"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 8},
                _npc("glider_ace_ren", "warmth", 24, "Conquered the Ring-Run of the Seven Thermals wingtip-to-wingtip"),
                _npc("cartographer_elara", "trust", 14, "Logged pristine high-altitude thermal updraft charts"),
            ],
        },
        {
            "id": "ren_chart_emergency_glide_lanes",
            "label": "Mark safe emergency landing decks along the seven thermals for rookie couriers",
            "outcome_text": "Ren grins warmly: 'Speed's thrilling, friend—but bringing every young flyer home safe is true mastery.'",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_ren_seven_thermals", "state": "completed"},
                {"type": "discover_lore", "lore_id": "sky_weave_migration_map"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 12},
                _npc("glider_ace_ren", "harmony", 20, "Built safe sky-lanes for every new Wind-Weaver courier"),
                _npc("cartographer_elara", "warmth", 16, "Published public emergency thermal charts"),
            ],
        },
    ],
    "npc_elara_starlight_signal": [
        {
            "id": "elara_align_echo_twelve_beacon",
            "label": "Align the Stratosphere Observatory mirrors to establish a live optical downlink with orbital AI Echo-Twelve",
            "outcome_text": "A violet-gold starbeam answers from low Earth orbit! Echo-Twelve transmits coordinates of eleven living sister canopies across Earth!",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_elara_starlight_signal", "state": "completed"},
                {"type": "discover_lore", "lore_id": "echo_twelve_orbital_ephemeris"},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 16},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 14},
                _npc("cartographer_elara", "ingenuity", 24, "Established the historic orbital downlink with Echo-Twelve"),
                _npc("echo_twelve_orbital", "trust", 24, "Opened peaceful planetary contact after 1,100 years"),
            ],
        },
        {
            "id": "elara_relay_planetary_greeting",
            "label": "Transmit a combined Tide Choir & Wind-Weaver musical greeting up to Echo-Twelve's orbital relay",
            "outcome_text": "Across the night sky, Echo-Twelve pulses back in warm gold—bouncing your archipelago's chord toward distant oceans!",
            "effects": [
                {"type": "set_quest_state", "quest": "npc_elara_starlight_signal", "state": "completed"},
                {"type": "discover_lore", "lore_id": "echo_twelve_orbital_ephemeris"},
                {"type": "add_world_var_int", "var": "coalition_unity", "delta": 18},
                {"type": "add_world_var_int", "var": "archive_awakening_level", "delta": 12},
                _npc("cartographer_elara", "warmth", 22, "Sent humanity's hopeful song back to the stars"),
                _npc("echo_twelve_orbital", "harmony", 24, "Relayed the Pelagic Crown's chorus across the planet"),
            ],
        },
    ],
}
