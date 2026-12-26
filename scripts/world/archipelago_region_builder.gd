class_name ArchipelagoRegionBuilder
extends Node3D
## Dynamic 3D Stage Builder for all 7 Outer Regions (34 outer zones) of the Pelagic Crown.
##
## Complements `InnerCanopyWorld` (which permanently renders the 4 starter Inner Canopy zones
## + Archive Whale Cetacea-IX). Whenever the player travels to any outer zone in Acts II–V,
## this node constructs a region-authentic cel-shaded 3D stage at `(120, 0, 0)`, spawns the
## live scheduled NPCs for the active time slot, spawns non-violent zone encounters/hazards,
## spawns zone lore clues, and adapts visuals to active World Mutations!

signal interactable_activated(interactable: CanopyInteractable)

const WORLD_SHADER_PATH := "res://addons/chronicle_engine/shaders/stylized_world.gdshader"
const OUTER_STAGE_ORIGIN := Vector3(120.0, 0.0, 0.0)
const GLB_WIND_HARP := "res://assets/models/sky_weave_wind_harp.glb"
const GLB_BRINE_DREDGER := "res://assets/models/halite_brine_dredger.glb"
const GLB_ABYSSAL_AIRLOCK := "res://assets/models/abyssal_seed_vault_airlock.glb"
const GLB_SOLAR_CATAMARAN := "res://assets/models/solar_sail_catamaran.glb"
const GLB_DRIFT_LANTERN := "res://assets/models/drift_raft_lantern_beacon.glb"
const GLB_GLASS_EXPRESS := "res://assets/models/glass_express_monorail_car.glb"
const GLB_BRONZE_CHIME := "res://assets/models/bronze_wind_chime.glb"
const GLB_GLASS_SPIRE := "res://assets/models/glass_spire_crown.glb"

var _world_shader: Shader
var _active_stage: Node3D
var _npc_interactables: Dictionary = {}
var active_location_id: String = ""
var active_region_id: String = ""
var spawned_npc_count: int = 0
var spawned_encounter_count: int = 0
var loaded_outer_glb_count: int = 0


func _ready() -> void:
	_world_shader = load(WORLD_SHADER_PATH) as Shader


func clear_stage() -> void:
	if _active_stage != null:
		_active_stage.queue_free()
		_active_stage = null
	_npc_interactables.clear()
	active_location_id = ""
	active_region_id = ""
	spawned_npc_count = 0
	spawned_encounter_count = 0
	loaded_outer_glb_count = 0


func _try_mount_glb(root: Node3D, res_path: String, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> bool:
	if not ResourceLoader.exists(res_path):
		return false
	var res: Variant = load(res_path)
	if not (res is PackedScene):
		return false
	var inst: Node = (res as PackedScene).instantiate()
	if inst is Node3D:
		var n3 := inst as Node3D
		n3.position = pos
		n3.rotation_degrees = rot_deg
		n3.scale = scl
		root.add_child(n3)
		loaded_outer_glb_count += 1
		return true
	inst.queue_free()
	return false


func update_npc_posture_colors(npc_colors: Dictionary) -> void:
	for npc_id in _npc_interactables.keys():
		var node: CanopyInteractable = _npc_interactables[npc_id]
		if node != null and is_instance_valid(node) and npc_colors.has(npc_id):
			node.set_label_color(npc_colors[npc_id])


func get_stage_spawn_position() -> Vector3:
	return OUTER_STAGE_ORIGIN + Vector3(0.0, 1.3, 5.0)


func load_outer_location(
	loc_meta: Dictionary,
	npcs_here: Array,
	enemies_here: Array,
	world_vars: Dictionary,
	dialogue_by_npc: Dictionary,
	player_controller: CanopyPlayerController = null
) -> void:
	clear_stage()
	active_location_id = str(loc_meta.get("id", ""))
	active_region_id = str(loc_meta.get("region_id", "sky_weave_atoll"))

	_active_stage = Node3D.new()
	_active_stage.name = "OuterStage_%s" % active_location_id
	_active_stage.position = OUTER_STAGE_ORIGIN
	add_child(_active_stage)

	var pal := _get_region_palette(active_region_id, world_vars)
	var deck_mat := _make_toon_mat(pal["deck"], pal["rim"], 0.45)
	var accent_mat := _make_toon_mat(pal["accent"], pal["rim"], 0.72)
	var landmark_mat := _make_toon_mat(pal["landmark"], pal["rim"], 0.85)

	# Main platform deck
	var deck := CylinderMesh.new()
	deck.top_radius = 13.0
	deck.bottom_radius = 14.5
	deck.height = 2.0
	_add_static_mesh(_active_stage, Vector3(0.0, -1.0, 0.0), deck, deck_mat, true)

	# Region-specific signature 3D landmarks
	_build_region_landmarks(_active_stage, active_region_id, accent_mat, landmark_mat, world_vars, player_controller)

	# Zone nameplate banner floating above center
	var title_lbl := Label3D.new()
	title_lbl.text = "%s (%dm)" % [str(loc_meta.get("name", active_location_id)), int(loc_meta.get("elevation_m", 0))]
	title_lbl.position = Vector3(0.0, 7.2, -7.5)
	title_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title_lbl.font_size = 36
	title_lbl.outline_size = 10
	title_lbl.modulate = pal["rim"]
	_active_stage.add_child(title_lbl)

	# Spawn live scheduled NPCs present at this zone/time_slot
	var npc_mesh := CapsuleMesh.new()
	npc_mesh.radius = 0.45
	npc_mesh.height = 1.7
	var npc_mat := _make_toon_mat(Color(0.24, 0.72, 0.62, 1.0), Color(0.95, 1.0, 0.92, 1.0), 0.65)
	var n_idx := 0
	for npc in npcs_here:
		if typeof(npc) != TYPE_DICTIONARY:
			continue
		var nid := str(npc.get("id", ""))
		var nname := str(npc.get("name", nid))
		var ang := -0.7 + float(n_idx) * 0.45
		var pos := Vector3(sin(ang) * 6.2, 0.95, -cos(ang) * 5.8)
		var dlg_id := str(dialogue_by_npc.get(nid, ""))
		var npc_node := _add_interactable(
			_active_stage, pos, "npc", nid,
			"%s [Talk]" % nname, npc_mesh, npc_mat, 1.1, dlg_id, 2.25
		)
		npc_node.attach_character_rig(str(npc.get("faction_id", "reef_keepers")), float(n_idx) * 0.85)
		_npc_interactables[nid] = npc_node
		n_idx += 1
	spawned_npc_count = n_idx

	# Spawn active non-violent Adversaries / Ecological Encounters
	var enm_mesh := SphereMesh.new()
	enm_mesh.radius = 0.95
	enm_mesh.height = 1.9
	var enm_mat := _make_toon_mat(Color(0.74, 0.34, 0.86, 1.0), Color(1.0, 0.72, 0.95, 1.0), 0.9)
	var e_idx := 0
	for enm in enemies_here:
		if typeof(enm) != TYPE_DICTIONARY or e_idx >= 3:
			continue
		var eid := str(enm.get("id", ""))
		var ename := str(enm.get("name", eid))
		var pos := Vector3(-7.5 + float(e_idx) * 3.8, 1.4, 2.2)
		_add_interactable(
			_active_stage, pos, "encounter", eid,
			"%s [Pacify / Resolve]" % ename, enm_mesh, enm_mat, 1.3, "", 2.4
		)
		e_idx += 1
	spawned_encounter_count = e_idx

	# Spawn inspectable Zone Lore Clues
	var clue_mesh := BoxMesh.new()
	clue_mesh.size = Vector3(0.9, 1.2, 0.9)
	var clue_mat := _make_toon_mat(Color(0.32, 0.92, 0.96, 1.0), Color(0.92, 1.0, 1.0, 1.0), 0.9)
	var c_idx := 0
	for clue_id in loc_meta.get("lore_clues", []):
		var cid := str(clue_id)
		var pos := Vector3(6.8, 0.8, -1.5 + float(c_idx) * 3.0)
		_add_interactable(
			_active_stage, pos, "lore_clue", cid,
			"Lore Clue [%s]" % cid, clue_mesh, clue_mat, 1.1, "", 1.8
		)
		c_idx += 1

	# Return Portal back to Mangrove Canopy Terrace
	var pad := BoxMesh.new()
	pad.size = Vector3(2.8, 0.35, 3.2)
	_add_interactable(
		_active_stage, Vector3(0.0, 0.2, 9.5), "zone_portal", "mangrove_terrace",
		"Return -> Mangrove Terrace", pad, _make_toon_mat(Color(0.95, 0.76, 0.28, 1.0)), 1.7, "", 1.6
	)


func _build_region_landmarks(
	root: Node3D,
	region_id: String,
	accent_mat: Material,
	landmark_mat: Material,
	world_vars: Dictionary,
	player_controller: CanopyPlayerController
) -> void:
	match region_id:
		"sky_weave_atoll":
			# Authored colossal Aeolian Wind-Harp spire + moored Solar-Sail Catamaran + thermal updraft
			if not _try_mount_glb(root, GLB_WIND_HARP, Vector3(0.0, 0.0, -9.2), Vector3.ZERO, Vector3(1.15, 1.15, 1.15)):
				for x_off in [-8.5, 8.5]:
					var needle := CylinderMesh.new()
					needle.top_radius = 0.4
					needle.bottom_radius = 1.2
					needle.height = 16.0
					_add_static_mesh(root, Vector3(x_off, 7.0, -7.0), needle, accent_mat, false)
			_try_mount_glb(root, GLB_SOLAR_CATAMARAN, Vector3(9.5, 0.2, 3.5), Vector3(0.0, -35.0, 0.0), Vector3(0.95, 0.95, 0.95))
			if player_controller != null:
				player_controller.register_thermal_column(
					"sky_weave_chimney", OUTER_STAGE_ORIGIN + Vector3(0.0, 0.0, -4.0), 4.5, 11.0, 26.0
				)
		"echo_sound_reaches":
			# Authored Bronze Wind Chime arch + Solar-Sail Catamaran + interactive Resonance Bell
			_try_mount_glb(root, GLB_BRONZE_CHIME, Vector3(-7.2, 0.0, -7.5), Vector3(0.0, 22.0, 0.0), Vector3(1.6, 1.6, 1.6))
			_try_mount_glb(root, GLB_SOLAR_CATAMARAN, Vector3(9.8, -0.3, -2.5), Vector3(0.0, 120.0, 0.0), Vector3(1.0, 1.0, 1.0))
			var bell := CylinderMesh.new()
			bell.top_radius = 0.5
			bell.bottom_radius = 0.9
			bell.height = 2.4
			_add_interactable(
				root, Vector3(0.0, 2.0, -6.0), "chime", "grotto_low_e_arch",
				"Resonance Bell [Tune]", bell, landmark_mat, 1.4, "tuning_fork_chime", 2.4
			)
		"drowned_transit_spine":
			# Authored streamlined Glass Express Maglev Carriage
			if not _try_mount_glb(root, GLB_GLASS_EXPRESS, Vector3(0.0, 0.2, -8.5), Vector3.ZERO, Vector3(1.1, 1.1, 1.1)):
				var car := BoxMesh.new()
				car.size = Vector3(12.0, 3.2, 3.6)
				_add_static_mesh(root, Vector3(0.0, 1.6, -8.0), car, landmark_mat, true)
		"outer_glass_atoll":
			# Authored Pre-Flood Glass Spire Prism Lighthouse + Solar-Sail Catamaran
			if not _try_mount_glb(root, GLB_GLASS_SPIRE, Vector3(0.0, -1.0, -9.5), Vector3.ZERO, Vector3(0.75, 0.85, 0.75)):
				var tower := CylinderMesh.new()
				tower.top_radius = 1.4
				tower.bottom_radius = 2.2
				tower.height = 12.0
				_add_static_mesh(root, Vector3(0.0, 5.5, -8.0), tower, accent_mat, true)
			_try_mount_glb(root, GLB_SOLAR_CATAMARAN, Vector3(-9.4, -0.2, 2.8), Vector3(0.0, 40.0, 0.0), Vector3(1.0, 1.0, 1.0))
		"halite_caldera":
			# Authored Halite Brine Dredger rig + crystalline white salt spires (sprouting Salt-Lotus blossoms when reformed!)
			_try_mount_glb(root, GLB_BRINE_DREDGER, Vector3(0.0, 0.0, -8.8), Vector3(0.0, 180.0, 0.0), Vector3(1.15, 1.15, 1.15))
			for off in [Vector3(-8.5, 4.5, -5.5), Vector3(8.5, 5.0, -5.5)]:
				var spire := PrismMesh.new()
				spire.size = Vector3(3.0, 9.5, 3.0)
				_add_static_mesh(root, off, spire, accent_mat, false)
			if int(world_vars.get("syndicate_pressure", 60)) <= 30:
				var lotus := SphereMesh.new()
				lotus.radius = 1.4
				lotus.height = 1.0
				_add_static_mesh(root, Vector3(0.0, 0.6, -3.0), lotus, landmark_mat, false)
		"verdant_drift_shoals":
			# Authored Drift-Raft Bioluminescent Lantern Beacon + floating kelp fronds
			_try_mount_glb(root, GLB_DRIFT_LANTERN, Vector3(0.0, 0.0, -8.2), Vector3.ZERO, Vector3(1.25, 1.25, 1.25))
			_try_mount_glb(root, GLB_SOLAR_CATAMARAN, Vector3(9.0, -0.3, 4.0), Vector3(0.0, -65.0, 0.0), Vector3(0.95, 0.95, 0.95))
			var frond := CylinderMesh.new()
			frond.top_radius = 0.3
			frond.bottom_radius = 0.55
			frond.height = 6.0
			for ang in [0.6, 2.1, 3.8, 5.1]:
				_add_static_mesh(root, Vector3(cos(ang) * 9.5, 2.2, sin(ang) * 9.5), frond, landmark_mat, false)
		"abyssal_pelagia":
			# Authored -890m Geodesic Abyssal Seed Vault Airlock + Echo-One Double-Helix Core
			if not _try_mount_glb(root, GLB_ABYSSAL_AIRLOCK, Vector3(0.0, 0.0, -8.5), Vector3.ZERO, Vector3(1.25, 1.25, 1.25)):
				var core := CylinderMesh.new()
				core.top_radius = 1.4
				core.bottom_radius = 1.4
				core.height = 11.0
				_add_static_mesh(root, Vector3(0.0, 5.5, -6.5), core, landmark_mat, false)
			var rib := TorusMesh.new()
			rib.inner_radius = 11.8
			rib.outer_radius = 12.3
			_add_static_mesh(root, Vector3(0.0, 1.5, 0.0), rib, accent_mat, false, Vector3(90.0, 0.0, 0.0))


func _get_region_palette(region_id: String, world_vars: Dictionary) -> Dictionary:
	match region_id:
		"sky_weave_atoll":
			return {
				"deck": Color(0.72, 0.62, 0.42, 1.0),
				"accent": Color(0.95, 0.72, 0.24, 1.0),
				"landmark": Color(0.78, 0.96, 1.0, 1.0),
				"rim": Color(1.0, 0.95, 0.78, 1.0),
			}
		"echo_sound_reaches":
			return {
				"deck": Color(0.32, 0.46, 0.54, 1.0),
				"accent": Color(0.74, 0.56, 0.28, 1.0),
				"landmark": Color(0.38, 0.94, 0.86, 1.0),
				"rim": Color(0.76, 1.0, 0.95, 1.0),
			}
		"drowned_transit_spine":
			return {
				"deck": Color(0.24, 0.36, 0.44, 1.0),
				"accent": Color(0.42, 0.64, 0.72, 1.0),
				"landmark": Color(0.96, 0.74, 0.32, 1.0),
				"rim": Color(0.72, 0.92, 1.0, 1.0),
			}
		"outer_glass_atoll":
			return {
				"deck": Color(0.78, 0.80, 0.74, 1.0),
				"accent": Color(0.45, 0.82, 0.88, 1.0),
				"landmark": Color(1.0, 0.86, 0.36, 1.0),
				"rim": Color(0.96, 1.0, 0.90, 1.0),
			}
		"halite_caldera":
			var reformed := int(world_vars.get("syndicate_pressure", 60)) <= 30
			return {
				"deck": Color(0.86, 0.84, 0.82, 1.0),
				"accent": Color(0.96, 0.95, 0.98, 1.0),
				"landmark": Color(0.96, 0.88, 0.95, 1.0) if reformed else Color(0.96, 0.56, 0.18, 1.0),
				"rim": Color(1.0, 0.92, 0.82, 1.0),
			}
		"verdant_drift_shoals":
			var blight := bool(world_vars.get("kelp_blight_active", false))
			return {
				"deck": Color(0.44, 0.58, 0.36, 1.0),
				"accent": Color(0.64, 0.54, 0.32, 1.0),
				"landmark": Color(0.62, 0.24, 0.84, 1.0) if blight else Color(0.18, 0.88, 0.60, 1.0),
				"rim": Color(0.84, 1.0, 0.88, 1.0),
			}
		"abyssal_pelagia":
			return {
				"deck": Color(0.10, 0.18, 0.28, 1.0),
				"accent": Color(0.24, 0.56, 0.88, 1.0),
				"landmark": Color(1.0, 0.84, 0.34, 1.0),
				"rim": Color(0.60, 0.90, 1.0, 1.0),
			}
		_:
			return {
				"deck": Color(0.32, 0.68, 0.46, 1.0),
				"accent": Color(0.68, 0.56, 0.32, 1.0),
				"landmark": Color(0.45, 0.92, 0.86, 1.0),
				"rim": Color(0.90, 1.0, 0.92, 1.0),
			}


func _make_toon_mat(albedo: Color, rim: Color = Color(0.92, 0.98, 0.92, 1.0), rim_strength: float = 0.45) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _world_shader
	mat.set_shader_parameter(&"albedo_color", albedo)
	mat.set_shader_parameter(&"rim_color", rim)
	mat.set_shader_parameter(&"rim_strength", rim_strength)
	mat.set_shader_parameter(&"roughness_val", 0.72)
	return mat


func _add_static_mesh(parent: Node3D, pos: Vector3, mesh: Mesh, mat: Material, with_collision: bool = true, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if with_collision:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		col.shape = mesh.create_trimesh_shape()
		body.add_child(col)
		mi.add_child(body)
	return mi


func _add_interactable(
	parent: Node3D,
	pos: Vector3,
	kind: String,
	target_id: String,
	display_name: String,
	mesh: Mesh,
	mat: Material,
	radius: float = 1.0,
	aux_id: String = "",
	label_height: float = 2.2
) -> CanopyInteractable:
	var node := CanopyInteractable.new()
	node.position = pos
	var shape := SphereShape3D.new()
	shape.radius = radius
	node.configure(kind, target_id, display_name, mesh, mat, shape, aux_id, label_height)
	node.interacted.connect(func(item: CanopyInteractable): interactable_activated.emit(item))
	parent.add_child(node)
	return node
