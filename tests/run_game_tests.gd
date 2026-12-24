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

		inst.queue_free()

	if failures.is_empty():
		print("[Canopy of Salt & Glass | Godot 4.7.2 + LIVE RUST] ALL 18 RELEASE-GRADE TESTS PASSED!")
		quit(0)
	else:
		for f in failures:
			push_error("[Canopy of Salt & Glass TEST FAIL] %s" % f)
		quit(1)
