"""
Handcrafted Canon-Authentic Multi-Branch Decisions for All Remaining 9 Main Quests,
15 NPC Status Quests, and 14 Side Quests (achieving 100% bespoke branching across
all 77 Main, Faction, NPC Status, and Side Quests in Canopy of Salt & Glass v0.6.0).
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


def _choice(
    cid: str,
    label: str,
    outcome: str,
    qid: str,
    lore_ids: list[str],
    world_effects: list[dict[str, Any]],
    npc_effects: list[dict[str, Any]],
    item: str | None = None,
) -> dict[str, Any]:
    effs: list[dict[str, Any]] = [{"type": "set_quest_state", "quest": qid, "state": "completed"}]
    for lid in lore_ids:
        effs.append({"type": "discover_lore", "lore_id": lid})
    if item:
        effs.append({"type": "give_item", "item": item})
    effs.extend(world_effects)
    effs.extend(npc_effects)
    return {"id": cid, "label": label, "outcome_text": outcome, "effects": effs}


def _wint(var: str, delta: int) -> dict[str, Any]:
    return {"type": "add_world_var_int", "var": var, "delta": delta}


def _wbool(var: str, value: bool) -> dict[str, Any]:
    return {"type": "set_world_var", "var": var, "value": value}


SIDE_AND_STATUS_BESPOKE_CHOICES: dict[str, list[dict[str, Any]]] = {
    # ==================================================================
    # REMAINING 9 MAIN STORY QUESTS (Completing 22/22 Main Quests)
    # ==================================================================
    "mq_02_tidal_capacitor_choice": [
        _choice(
            "mq02_tune_low_load_bypass",
            "Bypass the flooded turbine cleanly so coral nurseries stay cool while the terrace keeps warm lamps",
            "Lin Maris adjusts her brass goggles in admiration while Mira Chen reports zero thermal stress across the kelp beds.",
            "mq_02_tidal_capacitor_choice", ["reef_overharvest_warning"],
            [_wint("reef_health", 8), _wint("salvage_power", 5)],
            [_npc("botanist_mira_chen", "eco_stewardship", 14, "Protected the kelp nursery from capacitor heat"), _npc("artificer_lin", "ingenuity", 10, "Engineered a balanced low-load bypass")],
        ),
        _choice(
            "mq02_overdrive_solar_capacitor",
            "Route peak tidal current through the spire capacitor to supercharge Outer Atoll beacons",
            "Blazing sunlight arcs across the rooftop collectors—Salvage Power surges, though warm plumes briefly unsettle the reef.",
            "mq_02_tidal_capacitor_choice", ["reef_overharvest_warning"],
            [_wint("salvage_power", 14), _wint("reef_health", -4)],
            [_npc("artificer_lin", "trust", 16, "Delivered full tidal charge to the Artificer grid"), _npc("elder_sable", "harmony", -6, "Pushed tidal machinery hard near the nursery")],
        ),
    ],
    "mq_10_foundry_of_brine": [
        _choice(
            "mq10_expose_brine_valve_logs",
            "Unlock the encrypted brine-lock telemetry with Lyra Kestrel and hand proof of sabotage to Sela Voss",
            "Foreman Bren Kors halts the night-shift sluices immediately—the Caldera's truth stands in daylight.",
            "mq_10_foundry_of_brine", ["truth_caldera_cascade"],
            [_wint("syndicate_pressure", -14), _wint("reef_health", 8)],
            [_npc("chemist_lyra_kestrel", "trust", 18, "Exposed illegal brine dumping at the locks"), _npc("warden_sela_voss", "harmony", 14, "Restored honest oversight over Caldera sluices")],
        ),
        _choice(
            "mq10_install_neutralizer_baffles",
            "Retrofit the brine locks alongside Foreman Bren Kors with alkaline limestone baffles",
            "White foam settles into crystal-clear outflow within minutes, earning cheers from every lockworker.",
            "mq_10_foundry_of_brine", ["truth_caldera_cascade"],
            [_wint("reef_health", 10), _wint("syndicate_pressure", -8)],
            [_npc("foreman_bren_kors", "warmth", 18, "Upgraded Caldera lock safety without shutting down wages"), _npc("chemist_lyra_kestrel", "ingenuity", 14, "Verified clean alkaline outflow")],
        ),
    ],
    "mq_11_scar_of_echo_three": [
        _choice(
            "mq11_offer_cinder_absolution",
            "Show Echo-Three that the 3109 Cascade was a mechanical fault, not malicious intent, and invite Warden Ilona to witness",
            "The flickering amber hologram steadies into warm gold—a three-century guilt lifts inside the Glass Crater.",
            "mq_11_scar_of_echo_three", ["truth_caldera_cascade", "sovereign_wake_cipher"],
            [_wint("archive_awakening_level", 14), _wint("coalition_unity", 12)],
            [_npc("echo_three_cinder", "warmth", 22, "Freed Echo-Three from three centuries of self-blame"), _npc("warden_ilona", "harmony", 14, "Witnessed truth replace bitter myth")],
        ),
        _choice(
            "mq11_link_echo_three_to_seven",
            "Bridge Echo-Three's crater transceiver back into Echo-Seven's optical network so the sibling AIs reunite",
            "Harmonic light pulses between Caldera and Inner Canopy—unlocking the Sovereign Wake override cipher!",
            "mq_11_scar_of_echo_three", ["truth_caldera_cascade", "sovereign_wake_cipher"],
            [_wint("archive_awakening_level", 18), _wint("coalition_unity", 8)],
            [_npc("echo_seven", "trust", 18, "Reconnected Echo-Three across the optical spine"), _npc("echo_three_cinder", "trust", 18, "Joined the Coalition's peaceful archive defense")],
        ),
    ],
    "mq_13_whale_in_chains": [
        _choice(
            "mq13_sing_tide_choir_liberation",
            "Lead Cantor Naomi and Listener Sara in a resonant chord that releases the rusted pre-flood mooring clamps around Cetacea-VIII",
            "With a thunderous breach of rainbow spray, Cetacea-VIII glides free beside Cetacea-IX—two Archive Whales singing in harmony!",
            "mq_13_whale_in_chains", ["origin_of_the_courier"],
            [_wint("archive_awakening_level", 16), _wint("coalition_unity", 14)],
            [_npc("cantor_naomi", "harmony", 20, "Freed Cetacea-VIII with pure Tide Choir resonance"), _npc("listener_sara", "warmth", 18, "Witnessed two Archive Whales reunite")],
        ),
        _choice(
            "mq13_cut_clamps_recover_blackbox",
            "Unbolt the corroded mooring collars carefully while preserving Cetacea-VIII's Salt-Wren memory recorder",
            "As the whale rises, Chorister Darius plays a hushed hymn while fragments of the Courier's own childhood shimmer in the spray.",
            "mq_13_whale_in_chains", ["origin_of_the_courier"],
            [_wint("archive_awakening_level", 14), _wint("coalition_unity", 10)],
            [_npc("chorister_darius", "trust", 18, "Preserved the sacred memory crystal of Cetacea-VIII"), _npc("cantor_naomi", "trust", 14, "Honored every note of the stranded leviathan")],
        ),
    ],
    "mq_14_eyes_above_salt_haze": [
        _choice(
            "mq14_calibrate_stratosphere_mirrors",
            "Soar with Ren Solano to align Elara's stratosphere dishes above the salt haze, piercing the cloud deck cleanly",
            "Golden weather maps bloom across the Observatory dome—every guild sees the incoming monsoon front three days early!",
            "mq_14_eyes_above_salt_haze", ["sovereign_wake_cipher"],
            [_wint("salvage_power", 12), _wint("coalition_unity", 12)],
            [_npc("cartographer_elara", "ingenuity", 18, "Pierced the stratosphere haze with clean optical alignment"), _npc("glider_ace_ren", "trust", 16, "Flew wingtip formation at cloud-ceiling altitude")],
        ),
        _choice(
            "mq14_broadcast_open_weather_band",
            "Broadcast the Observatory's storm charts on open acoustic frequencies so Drift Shoals and Caldera crews steer safe",
            "Captain Mirek salutes as grateful radio chimes echo back from every corner of the Pelagic Crown.",
            "mq_14_eyes_above_salt_haze", ["sovereign_wake_cipher"],
            [_wint("coalition_unity", 16), _wint("salvage_power", 8)],
            [_npc("captain_mirek", "warmth", 18, "Shared stratosphere safety telemetry across all six factions"), _npc("cartographer_elara", "warmth", 14, "Turned the Observatory into a civic lighthouse")],
        ),
    ],
    "mq_17_mirror_siege_at_thermocline": [
        _choice(
            "mq17_reflect_glare_non_violently",
            "Focus Lin Maris's mirror array into a harmless prismatic rainbow curtain that dazzles Syndicate sensors without harming a soul",
            "Director Varek Dorn lowers his binoculars in stunned respect as Warden Sela Voss orders every dredge cutter to stand down.",
            "mq_17_mirror_siege_at_thermocline", ["sovereign_wake_cipher"],
            [_wint("syndicate_pressure", -18), _wint("coalition_unity", 16)],
            [_npc("warden_sela_voss", "trust", 20, "Ended the Thermocline standoff with zero violence"), _npc("artificer_lin", "ingenuity", 18, "Proved pure optics beat industrial force")],
        ),
        _choice(
            "mq17_invite_dorn_to_abyssal_descent",
            "Show Director Dorn Echo-One's live Sovereign Wake countdown and invite him to join the Coalition descent",
            "Realizing the Calcification Curtain threatens Caldera most of all, Dorn pledges Halite titanium airlocks to your mission!",
            "mq_17_mirror_siege_at_thermocline", ["sovereign_wake_cipher"],
            [_wint("syndicate_pressure", -20), _wint("coalition_unity", 18)],
            [_npc("director_varek_dorn", "trust", 20, "Chose truth and solidarity over rivalry at the Airlock"), _npc("warden_sela_voss", "warmth", 16, "United Halite crews with the Six-Spire Coalition")],
        ),
    ],
    "mq_19_echoes_of_salt_wren": [
        _choice(
            "mq19_embrace_courier_heritage",
            "Accept Dr. Vane's heirloom Salt-Wren compass from Echo-Five and honor the parents who raised you across six guilds",
            "Cetacea-IX hums a tender lullaby while Captain Mirek rests a proud hand on your shoulder—you carry the whole Crown's heart.",
            "mq_19_echoes_of_salt_wren", ["origin_of_the_courier", "vane_final_testament"],
            [_wint("archive_awakening_level", 14), _wint("coalition_unity", 10)],
            [_npc("echo_five_archivist", "warmth", 20, "Received the Salt-Wren memory testament with grace"), _npc("captain_mirek", "warmth", 18, "Honored the crew of the Salt-Wren")],
        ),
        _choice(
            "mq19_share_salt_wren_song_cetacea",
            "Play the Salt-Wren's final harmonic chord into Cetacea-IX's archive chamber to unlock Echo-One's empathy key",
            "Golden light ripples down the ocean trench as Echo-One recognizes Dr. Vane's signature carried by human hands.",
            "mq_19_echoes_of_salt_wren", ["origin_of_the_courier", "vane_final_testament"],
            [_wint("archive_awakening_level", 18)],
            [_npc("cetacea_nine_mind", "harmony", 22, "Completed the ancestral Salt-Wren harmonic key"), _npc("echo_five_archivist", "trust", 16, "Bridged 2140 and 3400 CE in one chord")],
        ),
    ],
    "mq_21_the_great_seeding": [
        _choice(
            "mq21_open_vault_for_all_guilds",
            "Co-sign Echo-One's Great Seeding Accord, releasing 400,000 living seed vaults across every spire and salt pan",
            "Sovereign Wake shuts down forever! Emerald canopies and white blossoms sweep from Mangrove Terrace to Halite Caldera!",
            "mq_21_the_great_seeding", ["vane_final_testament"],
            [_wbool("sovereign_wake_resolved", True), _wint("reef_health", 18), _wint("coalition_unity", 20)],
            [_npc("echo_one_aegis", "harmony", 25, "Fulfilled Project Pelagia's Great Seeding in partnership"), _npc("elder_sable", "warmth", 20, "Saw the Pelagic Crown blossom into a living paradise")],
        ),
        _choice(
            "mq21_launch_planetary_bio_mesh",
            "Pair the Great Seeding with Lin Maris's solar relay mesh so sister archipelagos across Earth receive the seed bloom",
            "Beacons flare from horizon to horizon—humanity and living silicon step together into 3401 CE!",
            "mq_21_the_great_seeding", ["vane_final_testament"],
            [_wbool("sovereign_wake_resolved", True), _wint("reef_health", 14), _wint("coalition_unity", 22), _wint("salvage_power", 12)],
            [_npc("artificer_lin", "ingenuity", 25, "Linked the Great Seeding to the global solar mesh"), _npc("echo_one_aegis", "trust", 24, "Entrusted Earth's biosphere to a united humanity")],
        ),
    ],
    "mq_22_epilogue_millennium_tide": [
        _choice(
            "mq22_raise_tea_dawn_1001",
            "Raise a steaming cup of jasmine-kelp tea beside Elder Sable, Lin Maris, and Captain Mirek at the Dawn of 1001 PT",
            "Sunlight breaks gold over a thriving turquoise sea—every chime rings in peace across the Canopy of Salt & Glass.",
            "mq_22_epilogue_millennium_tide", ["era_great_thaw"],
            [_wint("reef_health", 10), _wint("coalition_unity", 10)],
            [_npc("elder_sable", "warmth", 20, "Celebrated the Dawn of 1001 PT beneath the Sky-Mangroves"), _npc("artificer_lin", "warmth", 20, "Toasted a bright solarpunk century together")],
        ),
        _choice(
            "mq22_unfurl_sails_open_voyage",
            "Unfurl your solar glider wings from Heron's Crown to lead the first peaceful expedition toward the eleven sister canopies",
            "Captain Mirek laughs into the trade wind as Cetacea-IX breaches below—your chronicle is only beginning!",
            "mq_22_epilogue_millennium_tide", ["era_great_thaw"],
            [_wint("reef_health", 8), _wint("coalition_unity", 12)],
            [_npc("captain_mirek", "trust", 22, "Set sail into the wider 3400 CE ocean"), _npc("elder_sable", "trust", 16, "Carried the Pelagic Crown's song beyond the horizon")],
        ),
    ],

    # ==================================================================
    # REMAINING 15 NPC STATUS QUESTS (Completing 23/23 NPC Status Quests)
    # ==================================================================
    "npc_toma_living_keel": [
        _choice(
            "toma_grow_coral_crete_keel",
            "Help Skiffwright Toma graft living coral-crete onto his final double-ended hull without cutting old-growth mangrove",
            "Toma beams as turquoise barnacles seal the seams watertight—stronger than steel and alive with the tide!",
            "npc_toma_living_keel", ["toma_smuggler_manifest"],
            [_wint("coalition_unity", 8), _wint("reef_health", 6)],
            [_npc("skiffwright_toma", "trust", 20, "Crafted the last living coral-crete keel together"), _npc("captain_mirek", "warmth", 12, "Admired Toma's zero-timber masterwork")],
        ),
        _choice(
            "toma_clear_manifest_cassian",
            "Settle Toma's old harbor-fee debt with Broker Cassian through fair transit-charter mediation",
            "Cassian tears up the decade-old iou slip with a grin, freeing Toma's drydock for apprentice shipwrights.",
            "npc_toma_living_keel", ["toma_smuggler_manifest"],
            [_wint("coalition_unity", 10)],
            [_npc("skiffwright_toma", "warmth", 20, "Freed Toma's skiffyard from old harbor debt"), _npc("broker_cassian", "trust", 14, "Brokered a clean mercantile reconciliation")],
        ),
    ],
    "npc_ilona_weight_of_ash": [
        _choice(
            "ilona_honor_3109_memorial",
            "Stand beside Warden Ilona and Mechanic Zed at the 3109 memorial to read the forty lost workers' names aloud",
            "Tears glisten on Ilona's stern cheek as Echo-Three chimes softly in tribute—grief turns toward steady healing.",
            "npc_ilona_weight_of_ash", ["truth_caldera_cascade"],
            [_wint("coalition_unity", 12)],
            [_npc("warden_ilona", "warmth", 22, "Shared solemn remembrance of 3109 without bitterness"), _npc("echo_three_cinder", "harmony", 16, "Honored the fallen together")],
        ),
        _choice(
            "ilona_build_safety_standards",
            "Draft joint Artificer-Keeper safety standards with Mechanic Zed so no pressure cascade can ever happen again",
            "Ilona stamps the code with Council emerald wax, turning memory into living protection for future generations.",
            "npc_ilona_weight_of_ash", ["truth_caldera_cascade"],
            [_wint("coalition_unity", 10), _wint("salvage_power", 6)],
            [_npc("warden_ilona", "trust", 20, "Enshrined zero-fault thermal safety standards"), _npc("mechanic_zed", "ingenuity", 16, "Co-authored guild safety protocols")],
        ),
    ],
    "npc_mirek_salt_wren_ghost": [
        _choice(
            "mirek_recover_salt_wren_log",
            "Retrieve the Salt-Wren's brass logbook with Cantor Naomi and verify Mirek's crew saved three orphan lifeboats",
            "Captain Mirek exhales twenty years of survivor's guilt as Cetacea-IX rises to echo the Salt-Wren's bell.",
            "npc_mirek_salt_wren_ghost", ["origin_of_the_courier"],
            [_wint("coalition_unity", 12)],
            [_npc("captain_mirek", "warmth", 24, "Restored the Salt-Wren's true heroic legacy"), _npc("cantor_naomi", "harmony", 14, "Sang the mariner's blessing over the waves")],
        ),
        _choice(
            "mirek_dedicate_new_training_wing",
            "Name the Wind-Weavers' new rookie rescue wing 'The Salt-Wren Squadron' in honor of Mirek's lost friends",
            "Young couriers salute proudly as golden silk sails catch the morning trade wind.",
            "npc_mirek_salt_wren_ghost", ["origin_of_the_courier"],
            [_wint("coalition_unity", 14)],
            [_npc("captain_mirek", "trust", 22, "Carried the Salt-Wren's rescue spirit into a new generation"), _npc("cetacea_nine_mind", "warmth", 14, "Honored old friends of the sea")],
        ),
    ],
    "npc_pip_cold_eddy_run": [
        _choice(
            "pip_run_medicine_quietly",
            "Pilot Smuggler Pip's whisper-skiff through the Cold Eddy to deliver kelp antibiotics to Drift Shoals elders",
            "Not a single Caldera patrol hears your oar—Steward Kael welcomes the medicine chest with grateful tears!",
            "npc_pip_cold_eddy_run", ["drift_navigator_tide_stone"],
            [_wint("syndicate_pressure", -8), _wint("coalition_unity", 8)],
            [_npc("smuggler_pip", "trust", 22, "Proved stealth and heart belong together on the Cold Eddy"), _npc("steward_kael_drift", "warmth", 16, "Delivered vital medicine across the blockade")],
        ),
        _choice(
            "pip_negotiate_open_medical_corridor",
            "Present Pip's tide-stone charts to Warden Sela Voss to legalize a permanent toll-free medical ferry lane",
            "Pip blinks in amusement as Sela stamps an official Civic Courier pass—'Guess I'm respectable now!'",
            "npc_pip_cold_eddy_run", ["drift_navigator_tide_stone"],
            [_wint("syndicate_pressure", -12), _wint("coalition_unity", 10)],
            [_npc("warden_sela_voss", "trust", 16, "Opened a toll-free humanitarian transit corridor"), _npc("smuggler_pip", "warmth", 16, "Earned amnesty for the Cold Eddy runners")],
        ),
    ],
    "npc_naomi_fractured_octave": [
        _choice(
            "naomi_recast_cracked_bell",
            "Recast the fractured bass bell with Bellfounder Theo using reclaimed salt-bronze and coral-sand molds",
            "When Cantor Naomi strikes it, the missing octave rings pure across Echo Sound—soothing the whole reef!",
            "npc_naomi_fractured_octave", ["thermocline_parent_lullaby"],
            [_wint("reef_health", 8), _wint("archive_awakening_level", 6)],
            [_npc("cantor_naomi", "harmony", 22, "Healed the Tide Choir's fractured octave"), _npc("bellfounder_theo", "ingenuity", 18, "Cast a flawless harmonic salt-bronze bell")],
        ),
        _choice(
            "naomi_embrace_wabi_sabi_overtone",
            "Tune the Choir's vocal harmony around the bell's weathered overtone with Chorister Darius",
            "The haunting split-chord becomes Echo Sound's most beloved twilight hymn—beauty born from survival.",
            "npc_naomi_fractured_octave", ["thermocline_parent_lullaby"],
            [_wint("reef_health", 10)],
            [_npc("cantor_naomi", "warmth", 20, "Found healing beauty inside imperfection"), _npc("chorister_darius", "harmony", 18, "Composed the new Twilight Overtones")],
        ),
    ],
    "npc_sara_whale_duet": [
        _choice(
            "sara_compose_duet_cetacea",
            "Accompany Listener Sara on the hydrophone ridge as she improvises a live duet with Cetacea-IX",
            "Acoustic ripples travel 400 kilometers south—and a faint, joyful reply answers from Cetacea-VII!",
            "npc_sara_whale_duet", ["cetacea_seven_beacon_chant"],
            [_wint("archive_awakening_level", 14)],
            [_npc("listener_sara", "harmony", 24, "Performed the historic duet with Cetacea-IX"), _npc("cetacea_nine_mind", "warmth", 22, "Heard a distant sister whale answer across the ocean")],
        ),
        _choice(
            "sara_record_whale_primer",
            "Transcribe Cetacea-IX's tonal grammar with Sara so every faction can converse respectfully with the Archive Whales",
            "Diplomats and children alike learn the three opening notes of 'Peace upon the water.'",
            "npc_sara_whale_duet", ["cetacea_seven_beacon_chant"],
            [_wint("archive_awakening_level", 12), _wint("coalition_unity", 8)],
            [_npc("listener_sara", "ingenuity", 20, "Published the first living Cetacean acoustic primer"), _npc("cetacea_nine_mind", "trust", 18, "Bridged human and archival language")],
        ),
    ],
    "npc_finn_prism_beacon": [
        _choice(
            "finn_install_amber_moth_shutter",
            "Fit Keeper Finn's lighthouse with a warm amber louver that guides ships safely without disorienting nocturnal sky-moths",
            "Wrecker Maris applauds as thousands of luminous moths spiral safely toward the pollinating mangrove crowns!",
            "npc_finn_prism_beacon", ["prism_lighthouse_log", "echo_four_weather_log"],
            [_wint("reef_health", 10), _wint("archive_awakening_level", 8)],
            [_npc("lighthouse_keeper_finn", "eco_stewardship", 20, "Protected nocturnal pollinators while keeping sea lanes safe"), _npc("wrecker_maris", "warmth", 14, "Shared safe harbor charts")],
        ),
        _choice(
            "finn_sync_echo_four_weather_lamp",
            "Link the Prism Lighthouse shutter to Echo-Four's barometric pulse so its beam flashes early squall warnings",
            "Even distant Drift Shoals rafts read the rhythmic cyan pulse and drop storm anchors hours before wind hits.",
            "npc_finn_prism_beacon", ["prism_lighthouse_log", "echo_four_weather_log"],
            [_wint("archive_awakening_level", 12), _wint("reef_health", 6)],
            [_npc("echo_four_tempest", "trust", 20, "Connected atmospheric AI alerts to the Prism Lighthouse"), _npc("lighthouse_keeper_finn", "ingenuity", 18, "Turned the lighthouse into a weather sentinel")],
        ),
    ],
    "npc_cassian_double_ledger": [
        _choice(
            "cassian_reveal_choir_signet",
            "Return Cassian's hidden Tide Choir signet discreetly to Cantor Naomi, reconciling broker and chorister",
            "Cassian smiles softly for the first time in years—quietly redirecting Syndicate trade surpluses toward reef clinics.",
            "npc_cassian_double_ledger", ["cassian_choir_signet"],
            [_wint("syndicate_pressure", -10), _wint("coalition_unity", 12)],
            [_npc("broker_cassian", "warmth", 22, "Honored Cassian's hidden roots in the Tide Choir"), _npc("cantor_naomi", "trust", 16, "Welcomed a prodigal sibling back to the harbor")],
        ),
        _choice(
            "cassian_audit_open_exchange",
            "Partner with Cassian and Warden Sela Voss to replace secret ledgers with a transparent Six-Spire Commodity Board",
            "Fair glass-bead pricing stabilizes food, salt, and kelp-silk trade across every region!",
            "npc_cassian_double_ledger", ["cassian_choir_signet"],
            [_wint("syndicate_pressure", -12), _wint("coalition_unity", 14)],
            [_npc("broker_cassian", "ingenuity", 20, "Built an honest open-ledger market across the Crown"), _npc("warden_sela_voss", "trust", 16, "Eliminated black-market brine profiteering")],
        ),
    ],
    "npc_varek_salt_ambition": [
        _choice(
            "varek_share_thermocline_truth",
            "Review Varek's medical slate and storm projections empathetically, showing him Coalition unity can save Caldera without tyranny",
            "Director Dorn sets down his salt-iron baton—his harsh armor gives way to genuine relief that he doesn't carry the storm alone.",
            "npc_varek_salt_ambition", ["varek_medical_slate", "sovereign_wake_cipher"],
            [_wint("syndicate_pressure", -16), _wint("coalition_unity", 16)],
            [_npc("director_varek_dorn", "warmth", 24, "Saw the frightened protector beneath Dorn's rigid ambition"), _npc("master_orion_kade", "harmony", 14, "Witnessed Dorn turn toward shared stewardship")],
        ),
        _choice(
            "varek_redirect_titanium_shield",
            "Channel Halite's titanium reserves into mobile floating storm-breakwaters protecting both Caldera and Inner Canopy",
            "Echo-Three validates the stress curves—every settlement gains a quiet shield against super-monsoons.",
            "npc_varek_salt_ambition", ["varek_medical_slate", "sovereign_wake_cipher"],
            [_wint("syndicate_pressure", -14), _wint("coalition_unity", 14)],
            [_npc("director_varek_dorn", "trust", 20, "Turned Caldera industry toward collective storm defense"), _npc("echo_three_cinder", "ingenuity", 16, "Co-engineered floating breakwaters")],
        ),
    ],
    "npc_sela_clean_watch": [
        _choice(
            "sela_equip_clinic_respirators",
            "Deliver clean kelp-filter respirators to Medic Hal Corbin and Warden Sela's harbor watch crews",
            "Coughing fades across the Caldera docks as Sela transforms her guards into a public sea-rescue corps!",
            "npc_sela_clean_watch", ["syndicate_manifest_409"],
            [_wint("syndicate_pressure", -14), _wint("coalition_unity", 8)],
            [_npc("warden_sela_voss", "trust", 22, "Turned the Halite Watch into a civic sea-rescue corps"), _npc("medic_hal_corbin", "warmth", 18, "Protected dockworkers from salt-dust lung strain")],
        ),
        _choice(
            "sela_retire_dredge_barges",
            "Help Sela Voss and Lyra Kestrel convert three heavy brine dredgers into floating desalination gardens",
            "Green glass-moss carpets the rusting decks, drawing seabirds back to the Caldera seawall.",
            "npc_sela_clean_watch", ["syndicate_manifest_409"],
            [_wint("syndicate_pressure", -16), _wint("reef_health", 8)],
            [_npc("warden_sela_voss", "eco_stewardship", 20, "Converted industrial dredgers into floating gardens"), _npc("chemist_lyra_kestrel", "trust", 16, "Proved clean restoration works at scale")],
        ),
    ],
    "npc_lyra_alkali_truce": [
        _choice(
            "lyra_bloom_salt_lotus_beds",
            "Plant Lyra Kestrel's alkaline Salt-Lotus beds with Mira Chen right where Caldera brine meets Drift Shoals",
            "Pale white-and-emerald petals open across the dividing channel—a living border garden uniting two peoples!",
            "npc_lyra_alkali_truce", ["varek_medical_slate"],
            [_wint("reef_health", 12), _wint("coalition_unity", 12)],
            [_npc("chemist_lyra_kestrel", "eco_stewardship", 22, "Cultivated the Salt-Lotus border garden"), _npc("botanist_mira_chen", "warmth", 18, "Forged a scientific sisterhood across faction lines")],
        ),
        _choice(
            "lyra_train_drift_water_chemists",
            "Host an open water-testing workshop on Steward Kael's raft so every shoal family can balance local reef pH",
            "Children dip glowing litmus strips into turquoise pools, laughing as the water turns crystal-sweet.",
            "npc_lyra_alkali_truce", ["varek_medical_slate"],
            [_wint("reef_health", 10), _wint("coalition_unity", 14)],
            [_npc("chemist_lyra_kestrel", "warmth", 20, "Shared open-source chemistry with Drift Shoals"), _npc("steward_kael_drift", "trust", 18, "Empowered shoal communities to protect their own reefs")],
        ),
    ],
    "npc_echo_three_absolution": [
        _choice(
            "e3_engrave_forty_names_glass",
            "Chime all forty names of the 3109 engineers into Echo-Three's sunlit glass monument with Cantor Naomi",
            "Golden light refracts through every etched name—Warden Ilona bows her head in peaceful closure.",
            "npc_echo_three_absolution", ["truth_caldera_cascade"],
            [_wint("archive_awakening_level", 14), _wint("coalition_unity", 14)],
            [_npc("echo_three_cinder", "harmony", 24, "Transformed the Glass Crater into a sanctuary of remembrance"), _npc("warden_ilona", "harmony", 18, "Made peace with Echo-Three")],
        ),
        _choice(
            "e3_restore_cinder_botanical_core",
            "Plant wild cliff-ferns around Echo-Three's crater pedestal so life blooms over the 3109 scar",
            "Echo-Three watches emerald fronds unfurl across melted glass: 'Perhaps I can grow things again too.'",
            "npc_echo_three_absolution", ["truth_caldera_cascade"],
            [_wint("archive_awakening_level", 12), _wint("reef_health", 10)],
            [_npc("echo_three_cinder", "eco_stewardship", 22, "Restored living greenery to the Glass Crater"), _npc("cantor_naomi", "warmth", 16, "Blessed the rebirth of the crater")],
        ),
    ],
    "npc_corin_millennium_chronicle": [
        _choice(
            "corin_publish_uncensored_chronicle",
            "Assemble the Uncensored Millennium Chronicle with Scribe Corin, Lensmaker Soren, and Echo-Five—including every faction's mistakes and triumphs",
            "Printed on recycled kelp-paper and crystal prisms alike, honest history dissolves a hundred old grudges!",
            "npc_corin_millennium_chronicle", ["era_great_thaw", "vane_final_testament"],
            [_wint("coalition_unity", 16), _wint("archive_awakening_level", 10)],
            [_npc("scribe_corin", "trust", 24, "Published the complete Uncensored Millennium Chronicle"), _npc("echo_five_archivist", "warmth", 18, "Celebrated transparent shared memory")],
        ),
        _choice(
            "corin_build_living_oral_library",
            "Pair Corin's written chronicle with traveling acoustic story-prisms so elders and young couriers add their own voices",
            "Every harbor quay gathers at twilight to listen to neighbors across all eight regions tell their stories.",
            "npc_corin_millennium_chronicle", ["era_great_thaw", "vane_final_testament"],
            [_wint("coalition_unity", 18)],
            [_npc("scribe_corin", "warmth", 22, "Turned history into a living communal chorus"), _npc("lensmaker_soren", "ingenuity", 16, "Crafted portable acoustic story-prisms")],
        ),
    ],
    "npc_status_council_schism_trial": [
        _choice(
            "trial_mediate_hybrid_charter",
            "Speak calmly before Warden Ilona and Elder Sable, showing how Echo-Seven's roots kept the nursery alive through the 3378 blight",
            "Even skeptical councilors nod as Botanist Mira lays healthy coral cores beside the blueprint—unity holds!",
            "npc_status_council_schism_trial", ["truth_sable_echo_link"],
            [_wint("coalition_unity", 14), _wint("reef_health", 8)],
            [_npc("warden_ilona", "trust", 18, "Upheld honest evidence during the Council Hearing"), _npc("elder_sable", "warmth", 18, "Stood faithfully beside Sable before the Council")],
        ),
        _choice(
            "trial_establish_citizen_reef_audit",
            "Propose rotating citizen-botanist audits overseen by Mira Chen so neither secrecy nor dogma governs the Canopy",
            "Applause ripples across Mangrove Terrace as young stewards step forward to serve on the open board.",
            "npc_status_council_schism_trial", ["truth_sable_echo_link"],
            [_wint("coalition_unity", 16), _wint("reef_health", 10)],
            [_npc("botanist_mira_chen", "trust", 20, "Created transparent citizen ecological audits"), _npc("warden_ilona", "harmony", 16, "Welcomed accountable civic oversight")],
        ),
    ],
    "npc_status_overclock_fallout": [
        _choice(
            "cool_kelp_bio_mist_curtain",
            "Deploy Herbalist Linnea's cold-current kelp tonic across the scorched terrace beds to save every surviving frond",
            "Emerald bioluminescence flickers back to life within an hour—Mira Chen breathes a huge sigh of relief!",
            "npc_status_overclock_fallout", ["reef_overharvest_warning"],
            [_wint("reef_health", 14), _wint("salvage_power", -2)],
            [_npc("botanist_mira_chen", "eco_stewardship", 18, "Saved the scorched kelp beds from collapse"), _npc("herbalist_linnea", "warmth", 18, "Proved gentle botanical triage restores balance")],
        ),
        _choice(
            "cool_kelp_radiator_shunt",
            "Help Lin Maris install a deep-water thermal shunt that vents capacitor warmth harmlessly below the reef thermocline",
            "Both the solar grid AND the kelp forest thrive side by side—zero wasted energy, zero reef bleaching!",
            "npc_status_overclock_fallout", ["reef_overharvest_warning"],
            [_wint("reef_health", 12), _wint("salvage_power", 8)],
            [_npc("artificer_lin", "ingenuity", 18, "Solved thermal runoff with a deep-current radiator shunt"), _npc("botanist_mira_chen", "trust", 14, "Restored safe reef temperatures permanently")],
        ),
    ],

    # ==================================================================
    # ALL 14 SIDE QUESTS (Completing 14/14 Side Quests)
    # ==================================================================
    "side_01_oyster_pier_filtration": [
        _choice(
            "s01_seed_living_oyster_baskets",
            "Suspend woven oyster-filtration baskets beneath Coral Market Quay with Skiffwright Toma and Mira Chen",
            "Within a single tide cycle, murky harbor water turns sparkling turquoise—revealing darting schools of reef-minnows!",
            "side_01_oyster_pier_filtration", ["reef_council_charter"],
            [_wint("reef_health", 8)],
            [_npc("skiffwright_toma", "eco_stewardship", 14, "Cleared Coral Market Quay with living oyster beds"), _npc("botanist_mira_chen", "warmth", 12, "Expanded passive reef bio-filtration")],
        ),
        _choice(
            "s01_build_tidal_silt_trap",
            "Construct a bamboo tidal silt-weir that feeds captured organic sediment straight into terrace compost boxes",
            "Market gardeners cheer as rich sea-humus doubles their rooftop jasmine harvests.",
            "side_01_oyster_pier_filtration", ["reef_council_charter"],
            [_wint("reef_health", 7), _wint("coalition_unity", 4)],
            [_npc("skiffwright_toma", "ingenuity", 14, "Turned harbor silt into terrace garden gold")],
        ),
    ],
    "side_02_bronze_chime_craft": [
        _choice(
            "s02_cast_harmonic_alloy",
            "Temper Bellfounder Theo's reclaimed bronze in salted kelp-ash for a shimmering warm sustain",
            "Lin Maris measures the overtone curve in delight—the newly hung spire bell sings across three islands!",
            "side_02_bronze_chime_craft", ["diver_nursery_buoy"],
            [_wint("salvage_power", 6), _wint("reef_health", 4)],
            [_npc("bellfounder_theo", "harmony", 16, "Mastered kelp-ash salt-bronze tempering"), _npc("artificer_lin", "ingenuity", 12, "Calibrated pure harmonic sustain")],
        ),
        _choice(
            "s02_inlay_photovoltaic_filigree",
            "Inlay thin solar-glass ribs inside the chime barrel so it glows softly each twilight when struck",
            "Evening couriers navigate straight by the singing golden lantern-bell.",
            "side_02_bronze_chime_craft", ["diver_nursery_buoy"],
            [_wint("salvage_power", 10)],
            [_npc("artificer_lin", "trust", 16, "Fused Tide Choir bells with solar-glass artistry"), _npc("bellfounder_theo", "warmth", 12, "Crafted a luminous beacon chime")],
        ),
    ],
    "side_03_lost_tracking_beacon": [
        _choice(
            "s03_dive_quietly_retrieve_beacon",
            "Dive silently with Diver Kora to unhook Joss's dropped beacon from a curious giant reef-octopus without startling it",
            "You trade the shiny beacon for a polished sea-glass marble—the octopus waves a tentacle and Joss sighs in massive relief!",
            "side_03_lost_tracking_beacon", ["syndicate_manifest_409"],
            [_wint("syndicate_pressure", -6), _wint("reef_health", 4)],
            [_npc("rigger_joss", "warmth", 18, "Saved Joss's dignity and retrieved the beacon peacefully"), _npc("diver_kora", "harmony", 14, "Respected benthic wildlife during salvage")],
        ),
        _choice(
            "s03_reprogram_beacon_reef_sensor",
            "Re-tune the drifting beacon remotely into an open-channel salinity monitor before Syndicate scanners notice",
            "Joss grins ear to ear as his blunder becomes the sharpest water-quality buoy in the basin.",
            "side_03_lost_tracking_beacon", ["syndicate_manifest_409"],
            [_wint("syndicate_pressure", -8), _wint("salvage_power", 5)],
            [_npc("rigger_joss", "ingenuity", 16, "Turned a dropped tracker into a civic reef monitor")],
        ),
    ],
    "side_04_cloud_honey_harvest": [
        _choice(
            "s04_harvest_gentle_smoke_free",
            "Coax the highland cloud-bees gently with lavender-kelp steam so only surplus golden comb is taken",
            "Orchardist Yara pours warm amber honey into tea jars for Elder Sable—not a single bee disturbed!",
            "side_04_cloud_honey_harvest", ["era_great_thaw"],
            [_wint("reef_health", 8)],
            [_npc("orchardist_yara", "eco_stewardship", 18, "Harvested highland cloud-honey with gentle care"), _npc("elder_sable", "warmth", 12, "Shared sweet canopy harvest tea")],
            item="kelp_jasmine_tea_tin",
        ),
        _choice(
            "s04_expand_windbreak_hives",
            "Weave two fresh cedar-bamboo hive shelters along the sunny cornice to double next season's pollination",
            "Cloud-blossom fruit trees burst into fragrant bloom across the entire upper spire.",
            "side_04_cloud_honey_harvest", ["era_great_thaw"],
            [_wint("reef_health", 10)],
            [_npc("orchardist_yara", "trust", 16, "Expanded highland pollinator habitats")],
        ),
    ],
    "side_05_rumor_broker_wager": [
        _choice(
            "s05_read_tides_win_fairly",
            "Predict the exact noon tide-turn using sea-glass barometry to beat Broker Cassian's legendary wager honestly",
            "Cassian tips his hat with a burst of laughter and hands over the Caldera tariff amnesty writ to Toma!",
            "side_05_rumor_broker_wager", ["caldera_cascade_myth"],
            [_wint("syndicate_pressure", -8), _wint("coalition_unity", 6)],
            [_npc("broker_cassian", "ingenuity", 18, "Outwitted the Sea-Glass Dice Wager with pure seamanship"), _npc("skiffwright_toma", "warmth", 14, "Won back fair harbor dues")],
        ),
        _choice(
            "s05_turn_wager_charity_pot",
            "Convince Cassian to match the sea-glass pot as a scholarship fund for young Drift Shoals navigators",
            "Word of Cassian's sudden generosity ripples warmly across every pier.",
            "side_05_rumor_broker_wager", ["caldera_cascade_myth"],
            [_wint("syndicate_pressure", -6), _wint("coalition_unity", 10)],
            [_npc("broker_cassian", "warmth", 16, "Turned a harbor wager into civic generosity"), _npc("skiffwright_toma", "trust", 14, "Supported young archipelago navigators")],
        ),
    ],
    "side_06_monsoon_raft_lashing": [
        _choice(
            "s06_weave_kelp_silk_storm_lines",
            "Braid elastic kelp-silk storm moorings with Weaver Tali so Drift Shoals rafts ride 4-meter swells smoothly",
            "When the squall rolls in, every floating lantern stays upright and dry—Steward Kael raises a grateful cheer!",
            "side_06_monsoon_raft_lashing", ["taboo_kelp_blight"],
            [_wint("reef_health", 6), _wint("coalition_unity", 10)],
            [_npc("steward_kael_drift", "trust", 18, "Secured every family raft before the monsoon squall"), _npc("weaver_tali", "ingenuity", 16, "Engineered elastic storm-mooring weaves")],
        ),
        _choice(
            "s06_form_sheltered_atoll_ring",
            "Link the outer rafts into a circular floating breakwater shielding the nursery pens at center",
            "Inside the calm lagoon ring, elders brew ginger-kelp broth while rain drums harmlessly overhead.",
            "side_06_monsoon_raft_lashing", ["taboo_kelp_blight"],
            [_wint("reef_health", 8), _wint("coalition_unity", 8)],
            [_npc("steward_kael_drift", "warmth", 18, "Kept the Drift Shoals community safe and united in the storm")],
        ),
    ],
    "side_07_pre_flood_cookbook": [
        _choice(
            "s07_adapt_recipes_sea_flora",
            "Help Echo-Five and Orchardist Yara adapt 21st-century sourdough and citrus tarts using cloud-honey and sea-fennel",
            "A joyful harbor feast erupts along Mangrove Terrace—proving ancient warmth lives on in 3400 CE flavors!",
            "side_07_pre_flood_cookbook", ["era_great_thaw"],
            [_wint("coalition_unity", 10)],
            [_npc("echo_five_archivist", "warmth", 20, "Brought pre-flood culinary memories to life at a shared feast"), _npc("orchardist_yara", "warmth", 16, "Created beloved new solarpunk comfort dishes")],
        ),
        _choice(
            "s07_distribute_recipe_scrolls",
            "Copy Echo-Five's restored recipe scrolls onto waterproof kelp-parchment for Skiffwright Toma's galley crews",
            "Even far-flung couriers celebrate warm spiced flatbread on stormy watches.",
            "side_07_pre_flood_cookbook", ["era_great_thaw"],
            [_wint("coalition_unity", 12)],
            [_npc("skiffwright_toma", "warmth", 16, "Shared cozy pre-flood galley recipes across the fleet"), _npc("echo_five_archivist", "trust", 14, "Preserved everyday human joy")],
        ),
    ],
    "side_08_optical_lens_calibration": [
        _choice(
            "s08_polish_quartz_city_prisms",
            "Hand-polish Lensmaker Soren's salvaged quartz prisms so forgotten pre-flood skyline holograms snap into razor focus",
            "Scribe Corin gasps as sunlit parks and glass trains shimmer delicately over the table.",
            "side_08_optical_lens_calibration", ["vane_final_testament"],
            [_wint("archive_awakening_level", 10)],
            [_npc("lensmaker_soren", "ingenuity", 18, "Restored pre-flood optical clarity to the memory prisms"), _npc("scribe_corin", "trust", 14, "Recovered vital historical architecture records")],
        ),
        _choice(
            "s08_open_twilight_projector_night",
            "Project the calibrated skyline holograms across the harbor mist as a free twilight lantern festival",
            "Artificers, Keepers, and Tide Choir singers sit shoulder to shoulder marveling at Earth's shared heritage.",
            "side_08_optical_lens_calibration", ["vane_final_testament"],
            [_wint("archive_awakening_level", 8), _wint("coalition_unity", 8)],
            [_npc("lensmaker_soren", "warmth", 16, "Shared the wonder of optical glasscraft with everyone"), _npc("scribe_corin", "warmth", 16, "Sparked curiosity across generations")],
        ),
    ],
    "side_09_alkaline_vent_scrubbers": [
        _choice(
            "s09_fit_mineral_sponge_collars",
            "Clamp Lyra Kestrel's porous coral-limestone scrubbers over the acidic geothermal vents with Foreman Bren Kors",
            "Hissing sulfur plumes immediately clear into harmless warm freshwater bubbles—reef fish swim back within minutes!",
            "side_09_alkaline_vent_scrubbers", ["truth_caldera_cascade"],
            [_wint("reef_health", 10), _wint("syndicate_pressure", -6)],
            [_npc("chemist_lyra_kestrel", "eco_stewardship", 18, "Neutralized acidic vent plumes cleanly"), _npc("foreman_bren_kors", "trust", 16, "Protected Caldera divers from acid burns")],
        ),
        _choice(
            "s09_harvest_precipitated_minerals",
            "Capture the neutralized mineral salts to supply clean magnesium fertilizer for terrace kelp gardens",
            "Zero waste—a hazardous plume becomes nourishment for three neighboring reefs.",
            "side_09_alkaline_vent_scrubbers", ["truth_caldera_cascade"],
            [_wint("reef_health", 12)],
            [_npc("chemist_lyra_kestrel", "ingenuity", 18, "Closed the ecological loop on geothermal vents")],
        ),
    ],
    "side_10_albatross_updraft_trust": [
        _choice(
            "s10_glide_silent_albatross_wing",
            "Fold your chime tassels quiet and match the great albatross flock's slow bank through Heron's Crown thermals",
            "The lead white-winged albatross settles effortlessly beside your wingtip—Ren Solano watches in breathless awe!",
            "side_10_albatross_updraft_trust", ["sky_weave_migration_map"],
            [_wint("reef_health", 8), _wint("coalition_unity", 6)],
            [_npc("glider_ace_ren", "harmony", 18, "Earned the wild albatross flock's trust mid-flight"), _npc("cartographer_elara", "eco_stewardship", 14, "Mapped seasonal seabird thermal sanctuaries")],
        ),
        _choice(
            "s10_mark_nesting_no_fly_buffers",
            "Chart gentle seasonal glide buffers around the cliff nesting ledges with Cartographer Elara",
            "Fledgling seabirds thrive undisturbed while Wind-Weavers gain clearer wind-shear maps.",
            "side_10_albatross_updraft_trust", ["sky_weave_migration_map"],
            [_wint("reef_health", 10)],
            [_npc("cartographer_elara", "trust", 16, "Protected sky-spire seabird nesting cliffs"), _npc("glider_ace_ren", "warmth", 14, "Shared the sky respectfully with wildlife")],
        ),
    ],
    "side_11_ripple_crisis_reef_bleach": [
        _choice(
            "s11_deploy_shade_sails_cooling_spores",
            "Stretch translucent kelp-silk shade sails over the bleached shallows and release Mira Chen's heat-tolerant coral spores",
            "Violet blight spores dissipate as cool emerald luminescence surges back through the lantern-ray channel!",
            "side_11_ripple_crisis_reef_bleach", ["lantern_ray_migration_song"],
            [_wbool("kelp_blight_active", False), _wint("reef_health", 16)],
            [_npc("botanist_mira_chen", "eco_stewardship", 22, "Reversed the Silent Migration bleaching crisis"), _npc("elder_sable", "harmony", 18, "Healed the stressed Inner Canopy reefs")],
        ),
        _choice(
            "s11_guide_rays_to_deep_sanctuary",
            "Sound hydrophone lures with Caretaker Maren Junior to escort the migrating rays into cool deep-reef springs while the surface recovers",
            "Every single juvenile lantern-ray arrives safely in the cool emerald basin!",
            "side_11_ripple_crisis_reef_bleach", ["lantern_ray_migration_song"],
            [_wbool("kelp_blight_active", False), _wint("reef_health", 14)],
            [_npc("caretaker_maren_junior", "warmth", 22, "Guided the lantern-ray pod safely through ecological crisis"), _npc("botanist_mira_chen", "trust", 16, "Safeguarded the next generation of reef fauna")],
        ),
    ],
    "side_12_gondola_cable_tuning": [
        _choice(
            "s12_dampen_harmonic_flutter",
            "Balance the Canopy Gondola pulley weights with Gondolier Bina and Weaver Tali to stop wind-gust sway",
            "The gondola glides smoothly as silk, humming a gentle pentatonic hum that lulls passengers to smile.",
            "side_12_gondola_cable_tuning", ["mycelium_root_whisper"],
            [_wint("salvage_power", 8), _wint("coalition_unity", 8)],
            [_npc("gondolier_bina", "trust", 18, "Eliminated monsoon sway along the Canopy Gondola Line"), _npc("weaver_tali", "ingenuity", 16, "Balanced living cable harmonics")],
        ),
        _choice(
            "s12_install_regenerative_brake",
            "Attach a clean flywheel brake so descending gondola cars recharge Mangrove Terrace's evening lanterns",
            "Every trip down the spire literally lights the night market below!",
            "side_12_gondola_cable_tuning", ["mycelium_root_whisper"],
            [_wint("salvage_power", 12), _wint("coalition_unity", 6)],
            [_npc("gondolier_bina", "ingenuity", 18, "Turned gondola descents into renewable evening power")],
        ),
    ],
    "side_13_caldera_clinic_tonic": [
        _choice(
            "s13_deliver_cloud_honey_inhalers",
            "Carry Orchardist Yara's warm cloud-honey & sea-mint respiratory tonics across the bay to Medic Hal Corbin's Caldera clinic",
            "Hal Corbin's patients breathe deeply and easily—word spreads that Reef Keepers care for Caldera families!",
            "side_13_caldera_clinic_tonic", ["varek_medical_slate"],
            [_wint("coalition_unity", 12), _wint("syndicate_pressure", -8)],
            [_npc("medic_hal_corbin", "warmth", 22, "Delivered life-soothing cloud-honey tonics to Caldera workers"), _npc("orchardist_yara", "warmth", 16, "Shared canopy harvests across political divides")],
        ),
        _choice(
            "s13_seed_clinic_rooftop_herbs",
            "Plant a salt-hardy sea-mint and chamomile terrace right atop Hal Corbin's clinic for permanent local medicine",
            "Green blossoms brighten the white salt walls—giving Caldera its very own healing garden.",
            "side_13_caldera_clinic_tonic", ["varek_medical_slate"],
            [_wint("coalition_unity", 10), _wint("syndicate_pressure", -10), _wint("reef_health", 6)],
            [_npc("medic_hal_corbin", "trust", 20, "Built a self-sustaining medicinal garden in Halite Caldera"), _npc("orchardist_yara", "eco_stewardship", 14, "Cultivated salt-hardy healing herbs")],
        ),
    ],
    "side_14_pelagia_seed_garden": [
        _choice(
            "s14_plant_first_abyssal_saplings",
            "Plant the first awakened pre-flood cypress and lotus seedlings alongside Elder Sable, Yara, and Lyra Kestrel",
            "A breathtaking miniature forest of ancient terrestrial trees takes root beside Sky-Mangroves—Earth remembers its green soul!",
            "side_14_pelagia_seed_garden", ["vane_final_testament"],
            [_wint("reef_health", 12), _wint("coalition_unity", 12)],
            [_npc("elder_sable", "warmth", 20, "Witnessed the first pre-flood saplings sprout in 3400 CE"), _npc("orchardist_yara", "eco_stewardship", 20, "Tended Earth's reborn terrestrial seedlings")],
        ),
        _choice(
            "s14_share_seedlings_all_eight_regions",
            "Divide the awakened Pelagia seed trays equally across all eight regions so every spire grows a shared heirloom grove",
            "From Drift Shoals to Halite Caldera, children water tiny golden-green shoots together under one bright sky.",
            "side_14_pelagia_seed_garden", ["vane_final_testament"],
            [_wint("reef_health", 10), _wint("coalition_unity", 16)],
            [_npc("chemist_lyra_kestrel", "warmth", 18, "Brought Pelagia saplings even to the salt cliffs"), _npc("elder_sable", "harmony", 18, "Shared the Seed Vault's gift equally with all peoples")],
        ),
    ],
}
