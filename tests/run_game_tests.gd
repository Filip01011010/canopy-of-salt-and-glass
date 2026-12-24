extends SceneTree
## Game-specific Godot 4.7.2 + Live Native Rust GDExtension End-to-End Test for Canopy of Salt & Glass.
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

		# 1. Verify ReactiveWorldDirector & all 4 Tier-3 modules loaded cleanly
		var director := inst.get_node_or_null("ReactiveWorldDirector")
		if director == null:
			failures.append("ReactiveWorldDirector child missing from GameMain")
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

		# 1b. Verify 3D Inner Canopy Vertical Slice & HUD Overlay built cleanly
		var canopy_world := inst.get_node_or_null("InnerCanopyWorld")
		if canopy_world == null:
			failures.append("InnerCanopyWorld 3D builder missing from GameMain")
		else:
			for zone_node in ["Zone_MangroveTerrace", "Zone_GlassSpireRooftops", "Zone_LuminousKelpReef", "Zone_SunkenAtrium", "ArchiveWhale_CetaceaIX"]:
				if canopy_world.get_node_or_null(zone_node) == null:
					failures.append("Missing 3D zone node '%s' inside InnerCanopyWorld" % zone_node)
		if inst.get_node_or_null("HUD/CanopyHUDController") == null:
			failures.append("CanopyHUDController missing under HUD")

		# 2. Verify Bio-Crafting recipe loader
		var crafting := ModBioCrafting.new()
		root.add_child(crafting)
		if not crafting.can_craft_item("bio_sealant_gel", ["luminous_kelp_gel", "mangrove_resin"]):
			failures.append("Expected bio_sealant_gel to be craftable from luminous_kelp_gel + mangrove_resin")
		crafting.queue_free()

		# 3. Test branching dialogue -> clue discovery -> Intentional Silent Archive Whale -> Plot Twist!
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

		# 4. Verify Save/Load roundtrip through live Rust engine
		var saved: String = runtime.export_save_json()
		if saved.length() < 20 or not runtime.import_save_json(saved):
			failures.append("Save/Load JSON roundtrip failed")

		inst.queue_free()

	if failures.is_empty():
		print("[Canopy of Salt & Glass | Godot 4.7.2 + LIVE RUST] ALL TESTS PASSED!")
		quit(0)
	else:
		for f in failures:
			push_error("[Canopy of Salt & Glass TEST FAIL] %s" % f)
		quit(1)
