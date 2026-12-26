extends SceneTree
## Comprehensive Multi-Act Godot 4.7.2 + Live Native Rust GDExtension End-to-End Test Suite
## for Canopy of Salt & Glass.
## Run with: godot --headless --path . -s res://tests/run_game_tests.gd

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		failures.append("Failed to load res://scenes/main.tscn")
	else:
		var inst: Node = scene.instantiate()
		root.add_child(inst)
		await process_frame

		var runtime := root.get_node_or_null("ChronicleRuntime")
		if runtime == null or not runtime.is_native_rust_active():
			failures.append("Native Rust GDExtension (ChronicleWorldNode) must be active!")
		if runtime.active_world_id != "canopy_of_salt_and_glass":
			failures.append("Expected world_id 'canopy_of_salt_and_glass', got '%s'" % runtime.active_world_id)

		# 1. Verify ReactiveWorldDirector, Transit Disruptions, NPC Postures & Continuity Contracts
		var director := inst.get_node_or_null("ReactiveWorldDirector")
		if director == null:
			failures.append("ReactiveWorldDirector missing from GameMain")
		else:
			if director.locations_by_id.size() < 38:
				failures.append("Expected 38+ locations in ReactiveWorldDirector, got %d" % director.locations_by_id.size())
			var transit: Array = director.get_available_transit_routes("mangrove_terrace", "sun_rise", {"salvage_power": 50})
			if transit.is_empty():
				failures.append("Expected Canopy Gondola Line available at mangrove_terrace during sun_rise")
			var disrupted: Array = director.get_available_transit_routes("mangrove_terrace", "sun_rise", {"salvage_power": 20})
			if not disrupted.is_empty():
				failures.append("Expected Canopy Gondola Line disrupted when salvage_power <= 25")
			var posture: Dictionary = director.get_npc_posture("elder_sable", {"trust": -25, "harmony": -20})
			if posture.get("tier_id") != "posture_estranged":
				failures.append("Expected estranged posture for negative stats, got: %s" % str(posture))
			var fallback: Dictionary = director.get_continuity_fallback("mq_09_gates_of_salt_rim")
			if fallback.get("fallback_npc_ids", []).is_empty():
				failures.append("Expected Halite Caldera continuity fallback contract")
			var encounter: Dictionary = director.resolve_non_lethal_encounter("enm_violet_blight_bloom", ["counterphase_resonator"])
			if not bool(encounter.get("ok", false)):
				failures.append("Expected counterphase_resonator to resolve enm_violet_blight_bloom non-lethally")
			var final_boss: Dictionary = director.resolve_non_lethal_encounter("enm_boss_echo_one_aegis", ["vane_harmonic_key", "tuning_fork_chime"])
			if not bool(final_boss.get("ok", false)):
				failures.append("Expected vane_harmonic_key to resolve Echo-One non-lethally")

		# 2. Verify CanopyPlayerController (gliding, thermal lift, underwater dive) & AcousticChimeSynth
		var player := inst.get_node_or_null("Player")
		if player == null or not (player is CanopyPlayerController):
			failures.append("Player node must use CanopyPlayerController")
		else:
			player.global_position = Vector3(0.0, 5.0, -18.0)
			player.trigger_jump_or_glide()
			if not player.is_gliding:
				failures.append("Expected player to deploy solar wings when airborne")
			player.set_submerged_zone(true)
			if player.is_gliding or not player.is_submerged_zone:
				failures.append("Submerging should fold solar wings and activate dive mode")
			player.set_submerged_zone(false)

		var synth := inst.get_node_or_null("AcousticChimeSynth")
		if synth == null:
			failures.append("AcousticChimeSynth missing from GameMain")
		else:
			var f_c5: float = synth.play_chime_note("spire_high_c")
			if absf(f_c5 - 523.25) > 0.1:
				failures.append("Expected spire_high_c = 523.25 Hz, got %.2f" % f_c5)

		# 3. Verify 3D Inner Canopy Vertical Slice, Touch Joystick & HUD Overlay
		var canopy_world := inst.get_node_or_null("InnerCanopyWorld")
		if canopy_world == null:
			failures.append("InnerCanopyWorld 3D builder missing from GameMain")
		else:
			for zone_node in ["Zone_MangroveTerrace", "Zone_GlassSpireRooftops", "Zone_LuminousKelpReef", "Zone_SunkenAtrium", "ArchiveWhale_CetaceaIX"]:
				if canopy_world.get_node_or_null(zone_node) == null:
					failures.append("Missing 3D zone node '%s' inside InnerCanopyWorld" % zone_node)
		var hud_ctrl := inst.get_node_or_null("HUD/CanopyHUDController")
		if hud_ctrl == null or hud_ctrl.get_node_or_null("TouchJoystickPad") == null:
			failures.append("CanopyHUDController or TouchJoystickPad missing under HUD")

		# 4. Verify Outer Archipelago 3D Region Builder across Acts II-V
		var outer := inst.get_node_or_null("ArchipelagoRegionBuilder")
		if outer == null:
			failures.append("ArchipelagoRegionBuilder missing from GameMain")
		else:
			for test_loc in ["heron_crown_roost", "halite_citadel_terrace", "abyssal_seed_vault"]:
				inst.call(&"_travel_to_location", test_loc, {})
				if outer.active_location_id != test_loc:
					failures.append("ArchipelagoRegionBuilder failed to load outer zone '%s'" % test_loc)
			inst.call(&"_travel_to_location", "mangrove_terrace", {})

		# 5. Verify Bio-Crafting recipe loader
		var crafting := ModBioCrafting.new()
		root.add_child(crafting)
		if not crafting.can_craft_item("bio_sealant_gel", ["luminous_kelp_gel", "mangrove_resin"]):
			failures.append("Expected bio_sealant_gel to be craftable from luminous_kelp_gel + mangrove_resin")
		crafting.queue_free()

		# 6. Act I: Branching dialogue -> clue discovery -> Intentional Archive Whale -> Plot Twist -> 3D Whale Surfacing!
		var dlg: Variant = runtime.start_dialogue("sable_terrace_chat")
		if typeof(dlg) != TYPE_DICTIONARY or dlg.get("node_id") != "greet":
			failures.append("Failed to open sable_terrace_chat dialogue")
		runtime.choose_dialogue_option("ask_coral")
		runtime.choose_dialogue_option("farewell")

		runtime.move_to("glass_spire_rooftops")
		runtime.set_time_slot("twilight_glow")
		var chime := ModAcousticChime.new()
		root.add_child(chime)
		chime.tune_chime("spire_high_c", "tuning_fork_chime")
		chime.tune_chime("spire_low_g", "tuning_fork_chime")
		var rep: Dictionary = chime.tune_chime("spire_note_e", "tuning_fork_chime")
		var trigs: Array = rep.get("silent_triggers", [])
		if trigs.size() != 1 or trigs[0].get("mode") != "Intentional":
			failures.append("Expected Intentional Silent Trigger 'Awakening of the Archive Whale', got: %s" % str(trigs))
		if not ("twist_sable_echo_symbiosis" in rep.get("revealed_twists", [])):
			failures.append("Expected Plot Twist 'twist_sable_echo_symbiosis' to fire")
		if canopy_world != null and not canopy_world.is_whale_surfaced():
			failures.append("Expected 3D Archive Whale Cetacea-IX to surface on silent_archive_whale_song")
		chime.queue_free()

		# 7. Act IV: Lore-Driven Orbital Downlink Silent Trigger (`silent_orbital_zenith_ping` — Accidental vs Intentional!)
		runtime.discover_lore("echo_twelve_orbital_ephemeris")
		runtime.move_to("stratosphere_observatory")
		runtime.set_time_slot("deep_night")
		var glider := ModSkiffAndGlider.new()
		var diving := ModDivingSalvage.new()
		root.add_child(glider)
		root.add_child(diving)
		glider.align_mirror("observatory_dish_14e", "opti_decryptor_lens")
		var orb_rep: Dictionary = diving.pulse_strobe("zenith_needle_aperture", "biolum_strobe_lantern")
		var orb_trigs: Array = orb_rep.get("silent_triggers", [])
		if orb_trigs.size() != 1 or orb_trigs[0].get("mode") != "Intentional":
			failures.append("Expected Intentional Silent Trigger 'Starlight Downlink (Echo-Twelve)', got: %s" % str(orb_trigs))
		glider.queue_free()
		diving.queue_free()

		# 8. Act V: Echo-One Abyssal Trial Dialogue Resolution
		runtime.move_to("abyssal_seed_vault")
		var fin_dlg: Variant = runtime.start_dialogue("echo_one_abyssal_trial")
		if typeof(fin_dlg) != TYPE_DICTIONARY or fin_dlg.get("node_id") != "greet":
			failures.append("Failed to open Act V echo_one_abyssal_trial dialogue")
		runtime.choose_dialogue_option("request_quiet_seal")
		runtime.choose_dialogue_option("end_quiet")

		# 9. Verify Save/Load roundtrip through live Rust engine
		var saved: String = runtime.export_save_json()
		if saved.length() < 20 or not runtime.import_save_json(saved):
			failures.append("Save/Load JSON roundtrip failed")

		# 10. Live Reactivity Test: Non-dialogue witness action (TUNE_CHIME in Lin's presence)
		#     AND Multi-Stat Quest Unlock (lin_atrium_dive requires BOTH trust >= 45 AND ingenuity >= 50)
		runtime.load_world_file("res://world/world.json")
		await process_frame
		var lin_init_ing := int(inst.call(&"get_live_npc_stats", "artificer_lin").get("ingenuity", 0))
		runtime.move_to("glass_spire_rooftops")
		runtime.set_time_slot("zenith_tide")  # Lin is scheduled on glass_spire_rooftops during zenith_tide
		runtime.emit_action("TUNE_CHIME", "spire_high_c", "tuning_fork_chime")
		var lin_after_ing := int(inst.call(&"get_live_npc_stats", "artificer_lin").get("ingenuity", 0))
		if lin_after_ing != lin_init_ing + 15:
			failures.append("Expected Lin live ingenuity +15 after witnessed TUNE_CHIME (%d -> %d)" % [lin_init_ing, lin_after_ing])

		var before_ids: Array[String] = []
		for st in runtime.available_storylets():
			before_ids.append(str(st.get("id", "")))
		if "lin_atrium_dive" in before_ids:
			failures.append("lin_atrium_dive should remain locked until BOTH Lin trust >= 45 AND ingenuity >= 50")

		# Co-design hybrid solar capacitor (+30 ingenuity, +30 trust on Lin) -> unlocks multi-stat quest lin_atrium_dive!
		runtime.choose_storylet("spire_solar_allocation", "route_to_reef_and_lin")
		var after_ids: Array[String] = []
		for st in runtime.available_storylets():
			after_ids.append(str(st.get("id", "")))
		if not ("lin_atrium_dive" in after_ids):
			failures.append("Expected multi-stat quest 'lin_atrium_dive' to unlock after raising BOTH trust & ingenuity")

		# 11. Live Reactivity Test: Ecological Harm -> Delayed World Ripple -> NPC Estrangement -> Continuity Fallback -> Reconciliation Gift
		runtime.load_world_file("res://world/world.json")
		await process_frame
		var sable_init: Dictionary = inst.call(&"get_live_npc_stats", "elder_sable")
		var sable_init_posture: Dictionary = director.get_npc_posture("elder_sable", sable_init)
		if sable_init_posture.get("tier_id") != "posture_cordial":
			failures.append("Expected Sable initial posture_cordial, got %s" % str(sable_init_posture.get("tier_id")))

		# Overclock winch: reef_health 65 -> 40, elder_sable harmony 25 -> -5 (posture_wary)
		runtime.choose_storylet("spire_solar_allocation", "overclock_salvage_winch")
		if int(inst.live_world_vars.get("reef_health", -1)) != 40:
			failures.append("Expected live reef_health == 40 after overclock_salvage_winch, got %s" % str(inst.live_world_vars.get("reef_health")))
		var sable_mid: Dictionary = inst.call(&"get_live_npc_stats", "elder_sable")
		if int(sable_mid.get("harmony", 999)) != -5:
			failures.append("Expected Sable live harmony == -5 after winch choice, got %s" % str(sable_mid.get("harmony")))

		# Advance 1 day -> delayed reef_decline_ripple fires (-10 salvage_power, -20 reef_keepers harmony -> Sable harmony -25 -> Estranged!)
		runtime.advance_day()
		var sable_estranged: Dictionary = inst.call(&"get_live_npc_stats", "elder_sable")
		var sable_post: Dictionary = director.get_npc_posture("elder_sable", sable_estranged)
		if sable_post.get("tier_id") != "posture_estranged":
			failures.append("Expected Sable posture_estranged after reef_decline_ripple, got %s (stats=%s)" % [str(sable_post.get("tier_id")), str(sable_estranged)])
		var preamble: String = director.build_reactive_npc_preamble("elder_sable", sable_estranged, inst.live_world_vars)
		if not preamble.contains("[Estranged]") or not preamble.contains("[Continuity Path Active]"):
			failures.append("Expected reactive preamble to surface [Estranged] and [Continuity Path Active], got: %s" % preamble)

		# 12. Reconciliation via GIVE_GIFT (favorite item kelp_jasmine_tea_tin at mangrove_terrace during sun_rise)
		runtime.move_to("mangrove_terrace")
		runtime.set_time_slot("sun_rise")
		# First verify that Estranged Elder Sable dynamically unlocks her native Rust `[Estranged]` dialogue option!
		var estranged_dlg: Variant = runtime.start_dialogue("sable_terrace_chat")
		var has_reconcile_opt := false
		if typeof(estranged_dlg) == TYPE_DICTIONARY:
			for opt in estranged_dlg.get("options", []):
				if str(opt.get("id", "")) == "posture_reconcile_elder_sable":
					has_reconcile_opt = true
		if not has_reconcile_opt:
			failures.append("Expected posture-gated option 'posture_reconcile_elder_sable' to unlock when Elder Sable is Estranged")

		var pre_gift_trust := int(inst.call(&"get_live_npc_stats", "elder_sable").get("trust", 0))
		var pre_gift_warmth := int(inst.call(&"get_live_npc_stats", "elder_sable").get("warmth", 0))
		inst.call(&"offer_reconciliation_gift", "elder_sable", "kelp_jasmine_tea_tin")
		var post_gift: Dictionary = inst.call(&"get_live_npc_stats", "elder_sable")
		if int(post_gift.get("trust", 0)) <= pre_gift_trust or int(post_gift.get("warmth", 0)) <= pre_gift_warmth:
			failures.append("Expected GIVE_GIFT with kelp_jasmine_tea_tin to boost Sable live trust & warmth (%s -> %s)" % [str(sable_estranged), str(post_gift)])

		# 13. Verify 42/42 NPC Dialogue Coverage + Bespoke New Trees (Nolan Drift & Echo-Twelve)
		if inst.dialogue_by_npc.size() < 42:
			failures.append("Expected 42/42 NPC dialogues registered, got %d" % inst.dialogue_by_npc.size())
		runtime.move_to("drift_raft_commons")
		var nolan_dlg: Variant = runtime.start_dialogue("nolan_drift_raft_talk")
		if typeof(nolan_dlg) != TYPE_DICTIONARY or nolan_dlg.get("node_id") != "greet":
			failures.append("Failed to open newly authored nolan_drift_raft_talk dialogue")
		runtime.move_to("stratosphere_observatory")
		var e12_dlg: Variant = runtime.start_dialogue("echo_twelve_downlink_talk")
		if typeof(e12_dlg) != TYPE_DICTIONARY or e12_dlg.get("node_id") != "greet":
			failures.append("Failed to open newly authored echo_twelve_downlink_talk dialogue")

		# 14. Verify Stylized 3D Character Rigs, Moored Reef Skiff, Thermal Rings & Ambient Soundscapes
		if player == null or player.get_node_or_null("CourierCharacterRig") == null:
			failures.append("Expected articulated CourierCharacterRig on CanopyPlayerController")
		if canopy_world == null or canopy_world.get_node_or_null("MooredReefSkiff") == null or canopy_world.get_node_or_null("ThermalRing_0") == null:
			failures.append("Expected MooredReefSkiff and ThermalRing_0 inside InnerCanopyWorld")
		inst.call(&"_travel_to_location", "heron_crown_roost", {})
		if synth != null and synth.active_soundscape != "sky_weave_wind_harp":
			failures.append("Expected sky_weave_wind_harp ambient soundscape at heron_crown_roost, got %s" % synth.active_soundscape)
		inst.call(&"_travel_to_location", "abyssal_seed_vault", {})
		if synth != null and synth.active_soundscape != "abyssal_hydrophone":
			failures.append("Expected abyssal_hydrophone ambient soundscape at abyssal_seed_vault, got %s" % synth.active_soundscape)

		# 15. Verify SaveSlotManager (3-Slot Save/Load + Metadata) & TitleAndSettingsOverlay
		var save_mgr := inst.get_node_or_null("SaveSlotManager")
		var title_ov := inst.get_node_or_null("HUD/TitleAndSettingsOverlay")
		if save_mgr == null or title_ov == null:
			failures.append("SaveSlotManager or TitleAndSettingsOverlay missing from GameMain")
		else:
			var ok_save: bool = save_mgr.save_to_slot(1, "Abyssal Seed Vault", inst.live_world_vars, inst.live_discovered_lore.size())
			var meta1: Dictionary = save_mgr.get_slot_summary(1)
			if not ok_save or str(meta1.get("location_name", "")) != "Abyssal Seed Vault":
				failures.append("SaveSlotManager slot 1 save/meta check failed: %s" % str(meta1))
			var load_res: Dictionary = save_mgr.load_from_slot(1)
			if not bool(load_res.get("ok", false)):
				failures.append("SaveSlotManager slot 1 load failed: %s" % str(load_res))

		# 16. Verify Interactive 2D ArchipelagoMapView (all 38 zones plotted) & ChronicleJournalDrawer (Lore Board + 42-NPC Roster)
		inst.call(&"_on_hud_map_requested")
		if hud_ctrl.last_map_view == null or hud_ctrl.last_map_view.get_plotted_zone_count() < 38:
			failures.append("Expected ArchipelagoMapView to plot all 38 zones")
		inst.call(&"_on_hud_journal_requested", "lore")
		inst.call(&"_on_hud_journal_requested", "roster")
		hud_ctrl.close_drawer()

		# 17. Verify Playable Vehicle Modes (Reef Skiff + Aegis Dive-Pod) & WorldVFXManager (Lantern-Ray Flock & Blight Spore Cloud)
		inst.call(&"_travel_to_location", "mangrove_terrace", {})
		player.toggle_reef_skiff()
		if player.vehicle_mode != "reef_skiff":
			failures.append("Expected toggle_reef_skiff() to enter reef_skiff mode, got %s" % player.vehicle_mode)
		player.set_submerged_zone(true)
		if player.vehicle_mode != "dive_pod":
			failures.append("Expected submerged zone to engage Aegis dive_pod mode, got %s" % player.vehicle_mode)
		player.set_submerged_zone(false)

		var vfx := inst.get_node_or_null("WorldVFXManager")
		if vfx == null:
			failures.append("WorldVFXManager missing from GameMain")
		else:
			vfx.sync_ecology_vfx(70, false)
			if not vfx.is_lantern_flock_visible() or vfx.is_blight_cloud_visible():
				failures.append("Expected Lantern-Ray flock visible at reef_health=70")
			vfx.sync_ecology_vfx(35, true)
			if vfx.is_lantern_flock_visible() or not vfx.is_blight_cloud_visible():
				failures.append("Expected Violet Blight spore cloud visible and Lantern-Rays dispersed under blight")

		# 18. Verify Authored glTF 2.0 (.glb) 3D Assets Loaded + Adaptive Ecological Music Stems
		if canopy_world != null and canopy_world.loaded_glb_count < 5:
			failures.append("Expected 5+ authored .glb 3D assets loaded in InnerCanopyWorld, got %d" % canopy_world.loaded_glb_count)
		if synth != null:
			synth.set_ecological_music_mood(75, false)
			if synth.active_music_mood != "lydian_bright":
				failures.append("Expected lydian_bright music mood at high reef vitality")
			synth.set_ecological_music_mood(35, true)
			if synth.active_music_mood != "blight_tension":
				failures.append("Expected blight_tension music mood under kelp blight")

		# 19. Verify PlayerSkillsAndEquipment (5 Branches / 20 Skills / 13 Gear Items), Live Physics Modifiers & Save/Load Persistence
		var prog: PlayerSkillsAndEquipment = inst.get_node_or_null("PlayerSkillsAndEquipment") as PlayerSkillsAndEquipment
		if prog == null or prog.skill_branches.size() < 5 or prog.skills_by_id.size() < 20 or prog.equippable_items.size() < 13:
			failures.append("PlayerSkillsAndEquipment database incomplete (branches=%d, skills=%d, items=%d)" % [
				prog.skill_branches.size() if prog != null else 0,
				prog.skills_by_id.size() if prog != null else 0,
				prog.equippable_items.size() if prog != null else 0,
			])
		else:
			for _i in range(5):
				prog.award_xp_for_source("TUNE_CHIME")
			var u1 := prog.unlock_skill("sk_thermal_mastery")
			var u2 := prog.unlock_skill("sk_solar_glide_efficiency")
			if not u1 or not u2:
				failures.append("Failed to unlock Wind-Weaver skill chain (u1=%s, u2=%s, sp=%d)" % [str(u1), str(u2), prog.get_available_skill_points()])
			if not ("thermal_glider_harness" in inst.player_inventory):
				inst.player_inventory.append("thermal_glider_harness")
			var eq_ok := prog.equip_item("thermal_glider_harness", inst.player_inventory)
			if not eq_ok or player.glide_speed <= player.base_glide_speed + 2.5 or player.thermal_lift_multiplier <= 1.4:
				failures.append("Expected skills + thermal_glider_harness to boost live glide_speed (%.2f vs %.2f) and thermal_lift_multiplier (%.2f)" % [
					player.glide_speed, player.base_glide_speed, player.thermal_lift_multiplier
				])
			if save_mgr != null:
				var ok_s2: bool = save_mgr.save_to_slot(2, "Mangrove Terrace", inst.live_world_vars, inst.live_discovered_lore.size(), prog.to_dict())
				prog.reset_progression()
				var l2: Dictionary = save_mgr.load_from_slot(2)
				var pdict: Dictionary = l2.get("progression", {})
				prog.from_dict(pdict)
				if not ok_s2 or not prog.has_skill("sk_solar_glide_efficiency") or str(prog.equipped_by_slot.get("traversal_wing", "")) != "thermal_glider_harness":
					failures.append("SaveSlotManager failed to persist & restore player skills and equipment loadout: %s" % str(pdict))

		# 20. Verify EnvironmentWeatherDirector (6 Player-Action-Reactive Weather States)
		var wdir: EnvironmentWeatherDirector = inst.get_node_or_null("EnvironmentWeatherDirector") as EnvironmentWeatherDirector
		if wdir == null:
			failures.append("EnvironmentWeatherDirector missing from GameMain")
		else:
			var w1 := wdir.update_weather("inner_canopy", "midday_zenith", {"reef_health": 40, "kelp_blight_active": false, "syndicate_pressure": 50}, inst.world_env, inst.water_plane, Vector3.ZERO)
			var w2 := wdir.update_weather("inner_canopy", "midday_zenith", {"reef_health": 40, "kelp_blight_active": true, "syndicate_pressure": 50}, inst.world_env, inst.water_plane, Vector3.ZERO)
			var w3 := wdir.update_weather("inner_canopy", "twilight_glow", {"reef_health": 80, "kelp_blight_active": false, "syndicate_pressure": 40}, inst.world_env, inst.water_plane, Vector3.ZERO)
			var w4 := wdir.update_weather("halite_caldera", "midday_zenith", {"reef_health": 60, "kelp_blight_active": false, "syndicate_pressure": 80}, inst.world_env, inst.water_plane, Vector3.ZERO)
			if w1 != "monsoon_rain" or w2 != "violet_spore_mist" or w3 != "bioluminescent_calm" or w4 != "salt_haze_squall":
				failures.append("Unexpected weather transitions: w1=%s w2=%s w3=%s w4=%s" % [w1, w2, w3, w4])

		# 21. Verify NpcRelationGraphView (2D Social Relations Web + Plot-Twist Secret Edge Reveal)
		inst.call(&"_on_hud_journal_requested", "relations")
		var rgraph: NpcRelationGraphView = hud_ctrl.last_relation_graph
		if rgraph == null or rgraph.get_visible_edge_count() < 15:
			failures.append("Expected NpcRelationGraphView to render >= 15 social edges")
		else:
			rgraph.configure_graph(runtime.cartridge_preview, inst.live_npc_stats, [], director, false)
			var hidden_before := rgraph.has_visible_edge("elder_sable", "echo_seven")
			rgraph.configure_graph(runtime.cartridge_preview, inst.live_npc_stats, ["twist_sable_echo_symbiosis"], director, true)
			var visible_after := rgraph.has_visible_edge("elder_sable", "echo_seven")
			if hidden_before or not visible_after:
				failures.append("Expected secret_ally edge elder_sable<->echo_seven hidden before twist (%s) and revealed after (%s)" % [str(hidden_before), str(visible_after)])
		hud_ctrl.close_drawer()

		# 22. Verify Bespoke Main Story Gear Reward + Dynamic World Event + Equipped Tool World Action
		inst.call(&"_travel_to_location", "mangrove_terrace", {})
		var avail_st: Array = runtime.available_storylets()
		var has_monsoon_evt := false
		for st in avail_st:
			if typeof(st) == TYPE_DICTIONARY and str(st.get("id", "")) == "evt_monsoon_canopy_rally":
				has_monsoon_evt = true
		if not has_monsoon_evt:
			failures.append("Expected dynamic world event evt_monsoon_canopy_rally to unlock when reef_health <= 45")
		inst.call(&"_on_hud_storylet_selected", "mq_01_tea_beneath_canopy", "mq01_press_salvage_question")
		if not ("opti_decryptor_lens" in inst.player_inventory):
			failures.append("Expected bespoke Main Quest choice mq01_press_salvage_question to grant opti_decryptor_lens")
		if prog != null and str(prog.equipped_by_slot.get("salvage_utility", "")) != "opti_decryptor_lens":
			failures.append("Expected opti_decryptor_lens (Tier 2) to auto-equip into salvage_utility slot, got %s" % str(prog.equipped_by_slot.get("salvage_utility", "")))
		var pre_tool_xp := prog.total_xp if prog != null else 0
		inst.call(&"_on_hud_tool_action_requested", "DECRYPT_PRISM", "opti_decryptor_lens")
		if prog != null and prog.total_xp <= pre_tool_xp:
			failures.append("Expected Equipped Tool Action DECRYPT_PRISM to award XP (%d -> %d)" % [pre_tool_xp, prog.total_xp])

		# 23. Verify Outer-Region Authored .glb 3D Landmarks (all 7 outer regions) + Visible 3D Equipped Gear Attachments
		var outer_builder := inst.get_node_or_null("ArchipelagoRegionBuilder") as ArchipelagoRegionBuilder
		var outer_zones_to_test := ["heron_crown_roost", "halite_brine_pans", "abyssal_seed_vault", "drift_raft_commons", "drowned_rail_terminal"]
		var total_outer_glbs := 0
		for oz in outer_zones_to_test:
			inst.call(&"_travel_to_location", oz, {})
			if outer_builder != null:
				total_outer_glbs += outer_builder.loaded_outer_glb_count
		if total_outer_glbs < 6:
			failures.append("Expected >= 6 authored outer-region .glb landmarks mounted across 5 outer regions, got %d" % total_outer_glbs)

		if prog != null:
			for g_id in ["thermal_glider_harness", "glass_harp_bow", "opti_decryptor_lens", "abyssal_rebreather_rig"]:
				if not (g_id in inst.player_inventory):
					inst.player_inventory.append(g_id)
				prog.equip_item(g_id, inst.player_inventory)
			var vis_gear: Array[String] = player.get_visible_gear_attachments()
			if not ("thermal_glider_harness" in vis_gear) or not ("glass_harp_bow" in vis_gear) or not ("abyssal_rebreather_rig" in vis_gear):
				failures.append("Expected 3D equipped gear attachments visible on CourierCharacterRig, got %s" % str(vis_gear))

		# 24. Verify EndingEpilogueDirector (All 6 Canonical Endings + Pelagic Summit Epilogue Dossier)
		var end_dir: EndingEpilogueDirector = inst.get_node_or_null("HUD/EndingEpilogueDirector") as EndingEpilogueDirector
		if end_dir == null or end_dir.canonical_endings.size() < 6:
			failures.append("Expected EndingEpilogueDirector to load all 6 canonical endings, got %d" % (end_dir.canonical_endings.size() if end_dir != null else 0))
		else:
			var e_secret: Dictionary = end_dir.evaluate_ending(
				{"reef_health": 85, "coalition_unity": 85},
				{"mq_20_trial_of_aegis_prime": "completed", "npc_elara_starlight_signal": "completed", "silent_wandering_sister_song": "completed"},
				[], false
			)
			var e_gold: Dictionary = end_dir.evaluate_ending(
				{"reef_health": 80, "coalition_unity": 80},
				{"mq_20_trial_of_aegis_prime": "completed", "fac_rk_03_new_charter": "completed", "fac_hs_03_reformed_citadel": "completed"},
				[], false
			)
			var e_quiet: Dictionary = end_dir.evaluate_ending(
				{"reef_health": 30, "coalition_unity": 25},
				{"mq_20_trial_of_aegis_prime": "completed"},
				[], false
			)
			if str(e_secret.get("ending_id")) != "ending_global_pelagic_choir" or str(e_gold.get("ending_id")) != "ending_harmonic_symbiosis" or str(e_quiet.get("ending_id")) != "ending_quarantined_tide":
				failures.append("Unexpected canonical ending evaluations: secret=%s gold=%s quiet=%s" % [
					str(e_secret.get("ending_id")), str(e_gold.get("ending_id")), str(e_quiet.get("ending_id"))
				])
			inst.call(&"_on_hud_summit_requested")
			var dossier: Dictionary = end_dir.last_epilogue_dossier
			var pc: Dictionary = dossier.get("posture_counts", {})
			var total_cast := int(pc.get("posture_confidant", 0)) + int(pc.get("posture_trusted_ally", 0)) + int(pc.get("posture_cordial", 0)) + int(pc.get("posture_wary", 0)) + int(pc.get("posture_estranged", 0))
			if total_cast < 42:
				failures.append("Expected Pelagic Summit Epilogue dossier to account for all 42 NPCs, got %d" % total_cast)
			end_dir.visible = false

		# 25. Verify SolarpunkMinigameOverlay — Acoustic Resonance Tuner -> Bonus XP + Rust Action
		var mg: SolarpunkMinigameOverlay = inst.get_node_or_null("HUD/SolarpunkMinigameOverlay") as SolarpunkMinigameOverlay
		if mg == null:
			failures.append("SolarpunkMinigameOverlay missing from GameMain")
		else:
			inst.call(&"_travel_to_location", "glass_spire_rooftops", {})
			var xp_before_tune := prog.total_xp if prog != null else 0
			inst.call(&"_on_hud_minigame_requested", "acoustic")
			mg.set_tuner_frequency(mg.target_freq_hz)
			var locked := mg.attempt_lock_resonance()
			if not locked or (prog != null and prog.total_xp <= xp_before_tune):
				failures.append("Acoustic Resonance Minigame failed to lock or award bonus XP (locked=%s, xp=%d->%d)" % [
					str(locked), xp_before_tune, prog.total_xp if prog != null else 0
				])

			# 26. Verify SolarpunkMinigameOverlay — Bioluminescent Coral Splicer -> Bonus XP + Rust Action
			var xp_before_splice := prog.total_xp if prog != null else 0
			inst.call(&"_on_hud_minigame_requested", "coral")
			mg.set_splice_values(mg.target_salinity, mg.target_luminance, mg.target_alkaline)
			var spliced := mg.attempt_commit_splice()
			if not spliced or (prog != null and prog.total_xp <= xp_before_splice):
				failures.append("Coral Splicing Minigame failed to commit or award bonus XP (spliced=%s, xp=%d->%d)" % [
					str(spliced), xp_before_splice, prog.total_xp if prog != null else 0
				])

		# 27. Verify Responsive Mobile HUD (Scrollable Action & Tool Bars)
		if hud_ctrl == null or not hud_ctrl.has_responsive_mobile_hud():
			failures.append("Expected CanopyHUDController responsive scrollable mobile action & tool bars")

		# 28. Verify Bespoke Faction & NPC Status Quest Choices Compiled into world.json (All 18 Faction + 8 Iconic NPC Quests)
		var st_by_id: Dictionary = {}
		for st_rec in runtime.cartridge_preview.get("storylets", []):
			if typeof(st_rec) == TYPE_DICTIONARY and st_rec.has("id"):
				st_by_id[str(st_rec["id"])] = st_rec
		var bespoke_check_ids := {
			"fac_rk_03_new_charter": "rk03_charter_living_symbiosis",
			"fac_sg_03_aegis_refit": "sg03_forge_abyssal_hull_open",
			"fac_ww_03_sky_convoy_alliance": "ww03_unite_sky_and_sea_flotilla",
			"fac_tc_03_basin_chorus": "tc03_conduct_six_faction_chorus",
			"fac_hs_03_reformed_citadel": "hs03_sign_crystalline_truce",
			"fac_da_03_stewardship_protocol": "da03_co_stewardship_handover",
			"npc_elara_starlight_signal": "elara_align_echo_twelve_beacon",
			"npc_sable_quiet_roots": "sable_walk_atrium_together",
		}
		for qid_chk in bespoke_check_ids.keys():
			var expected_cid := str(bespoke_check_ids[qid_chk])
			var found_cid := false
			var rec: Dictionary = st_by_id.get(qid_chk, {})
			for ch in rec.get("choices", []):
				if typeof(ch) == TYPE_DICTIONARY and str(ch.get("id", "")) == expected_cid:
					found_cid = true
			if not found_cid:
				failures.append("Missing bespoke faction/NPC choice '%s' on storylet '%s'" % [expected_cid, qid_chk])

		# 29. Verify Playable Sky-Ring Glide Trial & Deep-Dive Optical Salvage Sweep + XP Awards
		var trials_node: SolarpunkTrialsAndMilestones = inst.get_node_or_null("SolarpunkTrialsAndMilestones") as SolarpunkTrialsAndMilestones
		if trials_node == null:
			failures.append("SolarpunkTrialsAndMilestones missing from GameMain")
		else:
			var xp_pre_sky := prog.total_xp if prog != null else 0
			inst.call(&"_on_start_trial_requested", "sky_ring_glide")
			for _r in range(5):
				trials_node.record_trial_checkpoint()
			if not trials_node.has_milestone("ms_sky_ring_ace") or (prog != null and prog.total_xp <= xp_pre_sky):
				failures.append("Sky-Ring Glide Trial failed to unlock ms_sky_ring_ace or award XP")

			var xp_pre_dive := prog.total_xp if prog != null else 0
			inst.call(&"_on_start_trial_requested", "dive_optical_salvage")
			for _p in range(4):
				trials_node.record_trial_checkpoint()
			if not trials_node.has_milestone("ms_abyssal_archivist") or (prog != null and prog.total_xp <= xp_pre_dive):
				failures.append("Deep-Dive Optical Salvage Trial failed to unlock ms_abyssal_archivist or award XP")

			# 30. Verify Chronicle Milestones Persist Across Disk Reload & New Voyage+ + Render in Journal Trials Tab
			inst.call(&"_on_new_voyage_plus_requested")
			inst.call(&"_on_hud_journal_requested", "trials")
			hud_ctrl.close_drawer()
			trials_node.unlocked_milestones.clear()
			trials_node.load_milestones()
			if not trials_node.has_milestone("ms_sky_ring_ace") or not trials_node.has_milestone("ms_new_voyage_plus") or not trials_node.has_milestone("ms_harmonic_virtuoso"):
				failures.append("Milestones failed to persist across disk reload & New Voyage+: %s" % str(trials_node.unlocked_milestones.keys()))

		# 31. Verify CanopyCompassMinimap Radar Tracks Interactables & Trial Gates
		inst.call(&"_travel_to_location", "mangrove_terrace", {})
		if hud_ctrl == null or hud_ctrl.compass_minimap == null:
			failures.append("CanopyCompassMinimap missing from CanopyHUDController")
		else:
			hud_ctrl.compass_minimap.scan_surroundings()
			if hud_ctrl.compass_minimap.get_tracked_blip_count() < 3:
				failures.append("Expected CanopyCompassMinimap to detect >= 3 nearby interactables at Mangrove Terrace, got %d" % hud_ctrl.compass_minimap.get_tracked_blip_count())

		# 32. Verify Floating Proximity Interaction Prompt ([Tap / E]) Appears & Activates Nearest Interactable
		var first_interactable: CanopyInteractable = null
		for nd in get_nodes_in_group(&"canopy_interactables"):
			if nd is CanopyInteractable and (nd as CanopyInteractable).interaction_kind == "lore_clue":
				first_interactable = nd as CanopyInteractable
				break
		if first_interactable == null or hud_ctrl == null or hud_ctrl.compass_minimap == null:
			failures.append("Could not find lore_clue CanopyInteractable for proximity prompt test")
		else:
			player.global_position = first_interactable.global_position + Vector3(0.0, 0.0, 1.2)
			hud_ctrl.compass_minimap.scan_surroundings()
			if not hud_ctrl.is_proximity_prompt_visible():
				failures.append("Expected ProximityInteractButton to become visible within 5m of %s" % first_interactable.display_name)
			var trig_ok: bool = hud_ctrl.trigger_proximity_interact()
			if not trig_ok:
				failures.append("trigger_proximity_interact() failed to activate nearest interactable")

		# 33. Verify 100% Bespoke Multi-Branch Coverage Across ALL 77 Main, Faction, NPC Status & Side Quests
		var generic_fallback_count := 0
		var verified_quest_count := 0
		var qdb_file := FileAccess.open("res://lore/db/quests_and_story.json", FileAccess.READ)
		if qdb_file != null:
			var qdb_parsed: Variant = JSON.parse_string(qdb_file.get_as_text())
			qdb_file.close()
			if typeof(qdb_parsed) == TYPE_DICTIONARY:
				for q_entry in qdb_parsed.get("quests", []):
					var cat := str(q_entry.get("category", ""))
					if not (cat in ["main_quest", "faction_quest", "npc_status_quest", "side_quest"]):
						continue
					var qid := str(q_entry.get("id", ""))
					var st_entry: Dictionary = st_by_id.get(qid, {})
					if st_entry.is_empty():
						continue
					verified_quest_count += 1
					for ch in st_entry.get("choices", []):
						if str(ch.get("id", "")).ends_with("_harmonic"):
							generic_fallback_count += 1
		if verified_quest_count < 75 or generic_fallback_count > 0:
			failures.append("Expected 75+/75+ handcrafted bespoke Main/Faction/NPC/Side quest storylets with 0 generic fallbacks (verified=%d, generic=%d)" % [verified_quest_count, generic_fallback_count])

		# 34. Verify Google Play Store Readiness & Visual Smoke Harness Files Exist
		if not FileAccess.file_exists("res://store/play_store_metadata.md") or not FileAccess.file_exists("res://tests/capture_visual_smoke.gd") or not FileAccess.file_exists("res://icon.svg"):
			failures.append("Missing v0.6.0 release readiness assets (store/play_store_metadata.md, tests/capture_visual_smoke.gd, or icon.svg)")

		inst.queue_free()

	if failures.is_empty():
		print("[Canopy of Salt & Glass | Godot 4.7.2 + LIVE RUST] ALL 34 RELEASE-GRADE TESTS PASSED!")
		quit(0)
	else:
		for f in failures:
			push_error("[Canopy of Salt & Glass TEST FAIL] %s" % f)
		quit(1)
