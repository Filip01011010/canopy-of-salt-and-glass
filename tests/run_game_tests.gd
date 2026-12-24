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

		# Test branching dialogue -> clue discovery -> Intentional Silent Archive Whale -> Plot Twist!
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
		chime.queue_free()

		# Verify Save/Load roundtrip through live Rust engine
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
