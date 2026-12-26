extends SceneTree
## Multi-Scene OpenGL3 Visual Smoke Screenshot Harness for Canopy of Salt & Glass.
## Run under xvfb-run + Mesa software GL to visually verify 3D world rendering,
## Pelagic Compass Radar, Proximity Prompt, Outer-Region .glb landmarks, Relations Web,
## Acoustic Resonance Minigame, and Act V Pelagic Summit Epilogue.

const OUT_DIR := "user://visual_smoke"


func _initialize() -> void:
	call_deferred(&"_run_capture")


func _run_capture() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var out_override := OS.get_environment("CANOPY_SMOKE_DIR")
	var save_dir := out_override if not out_override.is_empty() else ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(save_dir)

	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)

	var ov := inst.get_node_or_null("HUD/TitleAndSettingsOverlay")
	if ov != null:
		ov.call(&"close_menu")
	var player := inst.get_node_or_null("Player") as Node3D
	var hud := inst.get_node_or_null("HUD/CanopyHUDController")

	# 1. Mangrove Terrace + Compass Radar + Proximity Prompt near Elder Sable
	if player != null:
		player.global_position = Vector3(0.0, 1.2, -3.5)
	if hud != null and hud.get(&"compass_minimap") != null:
		hud.get(&"compass_minimap").call(&"scan_surroundings")
	await _wait_frames(5)
	_capture(save_dir.path_join("01_mangrove_terrace_hud.png"))

	# 2. Sky-Weave Atoll (Authored Wind-Harp + Solar-Sail Catamaran .glb landmarks)
	inst.call(&"_travel_to_location", "heron_crown_roost", {})
	await _wait_frames(5)
	_capture(save_dir.path_join("02_sky_weave_atoll.png"))

	# 3. Interactive 2D NPC Relations Web
	inst.call(&"_on_hud_journal_requested", "relations")
	await _wait_frames(4)
	_capture(save_dir.path_join("03_npc_relations_web.png"))
	if hud != null:
		hud.call(&"close_drawer")

	# 4. Acoustic Resonance Tuning Minigame
	inst.call(&"_on_hud_minigame_requested", "acoustic")
	await _wait_frames(4)
	_capture(save_dir.path_join("04_acoustic_tuner.png"))
	var mg := inst.get_node_or_null("HUD/SolarpunkMinigameOverlay")
	if mg != null:
		mg.call(&"close_minigame")

	# 5. Act V Pelagic Summit Finale Epilogue
	inst.call(&"_on_hud_summit_requested")
	await _wait_frames(4)
	_capture(save_dir.path_join("05_pelagic_summit_epilogue.png"))

	print("[VisualSmoke] Captured 5 scenes in %s" % save_dir)
	quit(0)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _capture(path: String) -> void:
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(path)
		print("[VisualSmoke] Saved %s (%dx%d)" % [path, img.get_width(), img.get_height()])
