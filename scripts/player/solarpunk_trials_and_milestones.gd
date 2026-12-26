class_name SolarpunkTrialsAndMilestones
extends Node3D
## Playable Non-Violent Solarpunk Trials & Persistent Chronicle Milestones (New Voyage+ safe).
##
## Trials:
## 1. Wind-Weaver Sky-Ring Glide Trial (5 illuminated golden aerial rings)
## 2. Deep-Dive Optical Salvage Sweep  (4 sunken bioluminescent Pelagia prism beacons)
##
## Milestones:
## 12 canonical achievements persisted permanently in `user://canopy_milestones.json`
## across all save slots and New Voyage+ runs.

signal trial_started(trial_id: String, trial_title: String, target_count: int)
signal trial_checkpoint_reached(trial_id: String, current_count: int, target_count: int)
signal trial_completed(trial_id: String, elapsed_sec: float, bonus_xp: int)
signal milestone_unlocked(milestone_id: String, title: String)

const MILESTONE_SAVE_PATH := "user://canopy_milestones.json"

const MILESTONE_CATALOG := [
	{"id": "ms_first_chime", "title": "First Harmonic Resonance", "desc": "Strike or tune any resonant salt-bronze wind chime."},
	{"id": "ms_whale_caller", "title": "Voice of Cetacea-IX", "desc": "Awaken and surface Archive Whale Cetacea-IX without dialogue prompts."},
	{"id": "ms_living_silicon_pact", "title": "Keeper of the Living Silicon Pact", "desc": "Uncover Elder Sable and Echo-Seven's secret 20-year symbiosis."},
	{"id": "ms_harmonic_virtuoso", "title": "Harmonic Virtuoso", "desc": "Lock >= 92% harmonic resonance in the Acoustic Tuning minigame."},
	{"id": "ms_coral_symbiont", "title": "Reef Symbiont", "desc": "Cultivate a balanced coral strain in the Bioluminescent Coral Splicer."},
	{"id": "ms_sky_ring_ace", "title": "Wind-Weaver Sky-Ring Ace", "desc": "Fly through all 5 golden aerial rings in a Sky-Ring Glide Trial."},
	{"id": "ms_abyssal_archivist", "title": "Abyssal Optical Archivist", "desc": "Scan all 4 sunken Pelagia prisms in a Deep-Dive Optical Salvage Sweep."},
	{"id": "ms_skill_specialist", "title": "Solarpunk Specialist", "desc": "Unlock 3 or more Courier skills across the 5 solarpunk branches."},
	{"id": "ms_gear_outfitted", "title": "Master Courier Outfitter", "desc": "Equip upgraded Tier-2 or Tier-3 solarpunk gear."},
	{"id": "ms_pelagic_summit", "title": "Pelagic Summit Convener", "desc": "Convene the Act V Pelagic Summit Finale and view your chronicle epilogue."},
	{"id": "ms_new_voyage_plus", "title": "Eternal Tide Navigator", "desc": "Launch a New Voyage+ carrying forward your Courier skills."},
	{"id": "ms_zero_violence_paragon", "title": "Solarpunk Paragon", "desc": "Resolve an ecological or industrial encounter through pure non-violent harmony."},
]

var unlocked_milestones: Dictionary = {}  # milestone_id -> timestamp string
var trial_records: Dictionary = {}        # trial_id -> {"completions": int, "best_sec": float}

var active_trial_id: String = ""
var trial_progress: int = 0
var trial_target: int = 0
var trial_elapsed_sec: float = 0.0

var _trial_root: Node3D
var _trial_nodes: Array[Node3D] = []
var _player_ref: Node3D = null


func _ready() -> void:
	load_milestones()


func set_player_tracker(player_node: Node3D) -> void:
	_player_ref = player_node


func load_milestones() -> void:
	if not FileAccess.file_exists(MILESTONE_SAVE_PATH):
		return
	var f := FileAccess.open(MILESTONE_SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		var um: Variant = parsed.get("unlocked_milestones", {})
		if typeof(um) == TYPE_DICTIONARY:
			unlocked_milestones = um.duplicate(true)
		var tr: Variant = parsed.get("trial_records", {})
		if typeof(tr) == TYPE_DICTIONARY:
			trial_records = tr.duplicate(true)


func save_milestones() -> bool:
	var f := FileAccess.open(MILESTONE_SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	var payload := {
		"unlocked_milestones": unlocked_milestones,
		"trial_records": trial_records,
	}
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func unlock_milestone(milestone_id: String) -> bool:
	if unlocked_milestones.has(milestone_id):
		return false
	var title := milestone_id
	for entry in MILESTONE_CATALOG:
		if str(entry["id"]) == milestone_id:
			title = str(entry["title"])
			break
	unlocked_milestones[milestone_id] = Time.get_datetime_string_from_system(false, true)
	save_milestones()
	milestone_unlocked.emit(milestone_id, title)
	return true


func has_milestone(milestone_id: String) -> bool:
	return unlocked_milestones.has(milestone_id)


func get_unlocked_milestone_count() -> int:
	return unlocked_milestones.size()


func clear_active_trial() -> void:
	if _trial_root != null:
		_trial_root.queue_free()
		_trial_root = null
	_trial_nodes.clear()
	active_trial_id = ""
	trial_progress = 0
	trial_target = 0
	trial_elapsed_sec = 0.0


func start_sky_ring_trial(origin: Vector3) -> void:
	clear_active_trial()
	active_trial_id = "sky_ring_glide"
	trial_progress = 0
	trial_target = 5
	trial_elapsed_sec = 0.0

	_trial_root = Node3D.new()
	_trial_root.name = "SkyRingGlideTrial"
	add_child(_trial_root)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.84, 0.28, 0.90)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.78, 0.22, 1.0)
	mat.emission_energy_multiplier = 1.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 2.0
	ring_mesh.outer_radius = 2.35

	var offsets := [
		Vector3(0.0, 4.5, -8.0),
		Vector3(7.0, 7.5, -16.0),
		Vector3(0.0, 10.5, -24.0),
		Vector3(-7.5, 8.0, -16.0),
		Vector3(0.0, 5.5, -4.0),
	]
	for i in range(offsets.size()):
		var mi := MeshInstance3D.new()
		mi.name = "SkyRing_%d" % i
		mi.mesh = ring_mesh
		mi.material_override = mat
		mi.position = origin + offsets[i]
		mi.rotation_degrees = Vector3(90.0, float(i) * 28.0, 0.0)
		mi.add_to_group(&"trial_checkpoints")
		_trial_root.add_child(mi)
		_trial_nodes.append(mi)

	trial_started.emit(active_trial_id, "Wind-Weaver Sky-Ring Glide Trial", trial_target)


func start_dive_salvage_trial(origin: Vector3) -> void:
	clear_active_trial()
	active_trial_id = "dive_optical_salvage"
	trial_progress = 0
	trial_target = 4
	trial_elapsed_sec = 0.0

	_trial_root = Node3D.new()
	_trial_root.name = "DiveOpticalSalvageTrial"
	add_child(_trial_root)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.96, 0.94, 0.92)
	mat.emission_enabled = true
	mat.emission = Color(0.22, 0.92, 0.98, 1.0)
	mat.emission_energy_multiplier = 1.7
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var prism := PrismMesh.new()
	prism.size = Vector3(1.1, 1.8, 1.1)

	var offsets := [
		Vector3(-6.5, 0.9, -5.0),
		Vector3(6.5, 0.9, -6.5),
		Vector3(5.0, 0.9, 5.5),
		Vector3(-5.5, 0.9, 6.0),
	]
	for i in range(offsets.size()):
		var mi := MeshInstance3D.new()
		mi.name = "SalvagePrism_%d" % i
		mi.mesh = prism
		mi.material_override = mat
		mi.position = origin + offsets[i]
		mi.add_to_group(&"trial_checkpoints")
		_trial_root.add_child(mi)
		_trial_nodes.append(mi)

	trial_started.emit(active_trial_id, "Deep-Dive Optical Salvage Sweep", trial_target)


func record_trial_checkpoint() -> bool:
	if active_trial_id.is_empty() or trial_target <= 0:
		return false
	if trial_progress < _trial_nodes.size():
		var nd := _trial_nodes[trial_progress]
		if nd != null and is_instance_valid(nd):
			nd.visible = false
	trial_progress += 1
	trial_checkpoint_reached.emit(active_trial_id, trial_progress, trial_target)

	if trial_progress >= trial_target:
		var finished_id := active_trial_id
		var elapsed := trial_elapsed_sec
		var bonus_xp := 50 if finished_id == "sky_ring_glide" else 55
		var rec: Dictionary = trial_records.get(finished_id, {"completions": 0, "best_sec": 9999.0})
		rec["completions"] = int(rec.get("completions", 0)) + 1
		rec["best_sec"] = minf(float(rec.get("best_sec", 9999.0)), maxf(elapsed, 0.1))
		trial_records[finished_id] = rec
		if finished_id == "sky_ring_glide":
			unlock_milestone("ms_sky_ring_ace")
		elif finished_id == "dive_optical_salvage":
			unlock_milestone("ms_abyssal_archivist")
		save_milestones()
		clear_active_trial()
		trial_completed.emit(finished_id, elapsed, bonus_xp)
		return true
	return false


func _process(delta: float) -> void:
	if active_trial_id.is_empty():
		return
	trial_elapsed_sec += delta
	for nd in _trial_nodes:
		if nd != null and is_instance_valid(nd) and nd.visible:
			nd.rotate_y(delta * 1.4)
	if _player_ref != null and is_instance_valid(_player_ref) and trial_progress < _trial_nodes.size():
		var next_nd := _trial_nodes[trial_progress]
		if next_nd != null and is_instance_valid(next_nd) and next_nd.visible:
			if _player_ref.global_position.distance_to(next_nd.global_position) <= 3.2:
				record_trial_checkpoint()
