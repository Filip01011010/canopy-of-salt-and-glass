class_name InnerCanopyWorld
extends Node3D
## Procedural 3D Vertical Slice Builder for the Inner Canopy of the Pelagic Crown.
##
## Constructs 4 distinct cel-shaded 3D zones + the surfacing Archive Whale Cetacea-IX:
## 1. Mangrove Canopy Terrace (`mangrove_terrace`) — sunlit coral-crete & living Sky-Mangroves
## 2. Old-World Glass Spire Rooftops (`glass_spire_rooftops`) — elevated glass towers & 3 bronze chimes
## 3. Luminous Kelp Reef (`luminous_kelp_reef`) — glowing emerald kelp beds & blight-reactive corals
## 4. The Sunken Glass Atrium (`sunken_atrium`) — pressurized underwater dome & Echo-Seven hologram
## 5. Archive Whale `Cetacea-IX` — breaches dynamically when `silent_archive_whale_song` awakens!

signal interactable_activated(interactable: CanopyInteractable)

const WORLD_SHADER_PATH := "res://addons/chronicle_engine/shaders/stylized_world.gdshader"

var _world_shader: Shader
var _zone_spawns: Dictionary = {
	"mangrove_terrace": Vector3(0.0, 1.2, 4.0),
	"glass_spire_rooftops": Vector3(0.0, 15.4, -33.0),
	"luminous_kelp_reef": Vector3(-31.0, 1.2, -6.0),
	"sunken_atrium": Vector3(32.0, -10.6, -12.0),
	"cetacea_surfacing_berth": Vector3(16.0, 2.8, -36.0),
}

var _kelp_materials: Array[ShaderMaterial] = []
var _npc_interactables: Dictionary = {}
var _whale_root: Node3D
var _skiff_root: Node3D
var _thermal_rings: Array[MeshInstance3D] = []
var _whale_surfaced: bool = false
var _whale_target_y: float = -18.0
var _echo_holo_mesh: MeshInstance3D
var _blight_active: bool = false


func _ready() -> void:
	_world_shader = load(WORLD_SHADER_PATH) as Shader
	_build_mangrove_terrace()
	_build_glass_spire_rooftops()
	_build_luminous_kelp_reef()
	_build_sunken_atrium()
	_build_archive_whale()
	_build_mycelium_sky_bridges()
	_build_moored_reef_skiff()
	_build_thermal_updraft_rings()


func _process(delta: float) -> void:
	var t := float(Time.get_ticks_msec()) * 0.001
	if _echo_holo_mesh != null:
		_echo_holo_mesh.rotate_y(delta * 0.75)
		_echo_holo_mesh.position.y = 2.6 + sin(t * 2.5) * 0.25

	if _whale_root != null:
		var target_pos := _whale_target_y
		if _whale_surfaced:
			target_pos += sin(t * 1.4) * 0.28
		_whale_root.position.y = lerpf(_whale_root.position.y, target_pos, clampf(delta * 1.4, 0.0, 1.0))

	if _skiff_root != null:
		_skiff_root.position.y = -0.15 + sin(t * 1.8) * 0.14
		_skiff_root.rotation.z = sin(t * 1.3) * 0.06
		_skiff_root.rotation.x = cos(t * 1.1) * 0.04

	for i in range(_thermal_rings.size()):
		var ring := _thermal_rings[i]
		if ring != null:
			var cycle := fmod(t * 2.4 + float(i) * 1.6, 16.0)
			ring.position.y = 1.2 + cycle
			var s := 0.85 + sin((cycle / 16.0) * PI) * 0.45
			ring.scale = Vector3(s, 1.0, s)


func get_spawn_position(location_id: String) -> Vector3:
	if _zone_spawns.has(location_id):
		return _zone_spawns[location_id]
	return _zone_spawns["mangrove_terrace"]


func is_whale_surfaced() -> bool:
	return _whale_surfaced


func surface_archive_whale() -> void:
	_whale_surfaced = true
	_whale_target_y = 0.8


func set_kelp_blight_visual(active: bool) -> void:
	_blight_active = active
	var kelp_col := Color(0.56, 0.22, 0.78, 1.0) if active else Color(0.14, 0.82, 0.54, 1.0)
	var rim_col := Color(0.92, 0.55, 1.0, 1.0) if active else Color(0.62, 1.0, 0.84, 1.0)
	for mat in _kelp_materials:
		mat.set_shader_parameter(&"albedo_color", kelp_col)
		mat.set_shader_parameter(&"rim_color", rim_col)


func set_reef_bleaching_visual(bleached: bool) -> void:
	if _blight_active:
		return
	var kelp_col := Color(0.54, 0.56, 0.50, 1.0) if bleached else Color(0.14, 0.82, 0.54, 1.0)
	var rim_col := Color(0.76, 0.76, 0.70, 1.0) if bleached else Color(0.62, 1.0, 0.84, 1.0)
	for mat in _kelp_materials:
		mat.set_shader_parameter(&"albedo_color", kelp_col)
		mat.set_shader_parameter(&"rim_color", rim_col)


func update_npc_posture_colors(npc_colors: Dictionary) -> void:
	for npc_id in _npc_interactables.keys():
		var node: CanopyInteractable = _npc_interactables[npc_id]
		if node != null and is_instance_valid(node) and npc_colors.has(npc_id):
			node.set_label_color(npc_colors[npc_id])


func _make_toon_mat(albedo: Color, rim: Color = Color(0.92, 0.98, 0.92, 1.0), rim_strength: float = 0.42) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _world_shader
	mat.set_shader_parameter(&"albedo_color", albedo)
	mat.set_shader_parameter(&"rim_color", rim)
	mat.set_shader_parameter(&"rim_strength", rim_strength)
	mat.set_shader_parameter(&"roughness_val", 0.75)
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
	radius: float = 0.9,
	aux_id: String = "",
	label_height: float = 2.3
) -> CanopyInteractable:
	var node := CanopyInteractable.new()
	node.position = pos
	var shape := SphereShape3D.new()
	shape.radius = radius
	node.configure(kind, target_id, display_name, mesh, mat, shape, aux_id, label_height)
	node.interacted.connect(func(item: CanopyInteractable): interactable_activated.emit(item))
	parent.add_child(node)
	if kind == "npc" or kind == "whale_hatch":
		_npc_interactables[target_id] = node
	return node


const GLB_MANGROVE := "res://assets/models/sky_mangrove_tree.glb"
const GLB_SKIFF := "res://assets/models/coral_skiff.glb"
const GLB_WHALE := "res://assets/models/archive_whale.glb"
const GLB_SPIRE := "res://assets/models/glass_spire_crown.glb"

var loaded_glb_count: int = 0


func _try_add_glb(parent: Node3D, glb_path: String, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> bool:
	if not ResourceLoader.exists(glb_path):
		return false
	var res: Variant = load(glb_path)
	if res is PackedScene:
		var inst: Node = (res as PackedScene).instantiate()
		if inst is Node3D:
			var n3d := inst as Node3D
			n3d.position = pos
			n3d.rotation_degrees = rot_deg
			n3d.scale = scl
			parent.add_child(n3d)
			loaded_glb_count += 1
			return true
	return false


# ==============================================================================
# 1. MANGROVE CANOPY TERRACE (Starter Hub — 0, 0, 0)
# ==============================================================================
func _build_mangrove_terrace() -> void:
	var root := Node3D.new()
	root.name = "Zone_MangroveTerrace"
	add_child(root)

	var bark_mat := _make_toon_mat(Color(0.42, 0.30, 0.22, 1.0), Color(0.86, 0.78, 0.56, 1.0), 0.3)
	var canopy_mat := _make_toon_mat(Color(0.20, 0.64, 0.38, 1.0), Color(0.76, 1.0, 0.68, 1.0), 0.45)
	var bronze_mat := _make_toon_mat(Color(0.68, 0.56, 0.32, 1.0), Color(0.50, 0.96, 0.86, 1.0), 0.55)
	var npc_sable_mat := _make_toon_mat(Color(0.24, 0.56, 0.44, 1.0), Color(0.90, 1.0, 0.85, 1.0), 0.6)
	var portal_mat := _make_toon_mat(Color(0.95, 0.76, 0.28, 1.0), Color(1.0, 0.96, 0.72, 1.0), 0.7)

	# Towering Sky-Mangrove Trunks & Canopies (authored .glb sculpted trees with arched prop-roots!)
	var tree_positions := [Vector3(-7.5, 0.0, -5.5), Vector3(7.5, 0.0, -5.0), Vector3(-6.0, 0.0, 6.2)]
	for i in range(tree_positions.size()):
		var tp: Vector3 = tree_positions[i]
		if not _try_add_glb(root, GLB_MANGROVE, tp, Vector3(0.0, float(i) * 55.0, 0.0)):
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.7
			trunk.bottom_radius = 1.4
			trunk.height = 9.0
			_add_static_mesh(root, tp + Vector3(0.0, 4.0, 0.0), trunk, bark_mat, true)
			var crown := SphereMesh.new()
			crown.radius = 4.2
			crown.height = 3.2
			_add_static_mesh(root, tp + Vector3(0.0, 8.6, 0.0), crown, canopy_mat, false)

	# Elder Sable NPC Interactable (Reef Keepers articulated rig)
	var npc_mesh := CapsuleMesh.new()
	npc_mesh.radius = 0.45
	npc_mesh.height = 1.7
	var sable_node := _add_interactable(
		root, Vector3(0.0, 0.95, -4.2), "npc", "elder_sable",
		"Elder Sable [Talk]", npc_mesh, npc_sable_mat, 1.1, "sable_terrace_chat", 2.25
	)
	sable_node.attach_character_rig("reef_keepers", 0.2)

	# Buoy Seven Lore Clue (Diver's Rhyme)
	var buoy_mesh := CylinderMesh.new()
	buoy_mesh.top_radius = 0.55
	buoy_mesh.bottom_radius = 0.7
	buoy_mesh.height = 1.6
	_add_interactable(
		root, Vector3(6.2, 0.8, 2.2), "lore_clue", "diver_nursery_buoy",
		"Buoy Seven [Read Rhyme]", buoy_mesh, bronze_mat, 1.1, "", 1.8
	)

	# Solar Glider Launch Portal -> Glass Spire Rooftops
	var pad_mesh := BoxMesh.new()
	pad_mesh.size = Vector3(2.8, 0.35, 3.8)
	_add_interactable(
		root, Vector3(0.0, 0.2, -9.8), "zone_portal", "glass_spire_rooftops",
		"Solar Glider Launch -> Glass Spires", pad_mesh, portal_mat, 1.8, "", 1.6
	)

	# Reef Skiff Dock Portal -> Luminous Kelp Reef
	_add_interactable(
		root, Vector3(-9.8, 0.2, -1.0), "zone_portal", "luminous_kelp_reef",
		"Reef Skiff -> Luminous Kelp Reef", pad_mesh, _make_toon_mat(Color(0.18, 0.78, 0.62, 1.0)), 1.8, "", 1.6
	)

	# Dive Bell Portal -> Sunken Glass Atrium
	_add_interactable(
		root, Vector3(9.8, 0.2, -2.5), "zone_portal", "sunken_atrium",
		"Dive Bell -> Sunken Glass Atrium", pad_mesh, _make_toon_mat(Color(0.28, 0.64, 0.90, 1.0)), 1.8, "", 1.6
	)


# ==============================================================================
# 2. OLD-WORLD GLASS SPIRE ROOFTOPS (0, 14, -36)
# ==============================================================================
func _build_glass_spire_rooftops() -> void:
	var root := Node3D.new()
	root.name = "Zone_GlassSpireRooftops"
	root.position = Vector3(0.0, 14.0, -36.0)
	add_child(root)

	var glass_tower_mat := _make_toon_mat(Color(0.30, 0.68, 0.78, 1.0), Color(0.84, 0.98, 1.0, 1.0), 0.75)
	var deck_mat := _make_toon_mat(Color(0.58, 0.54, 0.46, 1.0), Color(0.98, 0.92, 0.76, 1.0), 0.35)
	var chime_mat := _make_toon_mat(Color(0.76, 0.58, 0.26, 1.0), Color(0.45, 0.98, 0.85, 1.0), 0.85)
	var lin_mat := _make_toon_mat(Color(0.92, 0.58, 0.22, 1.0), Color(1.0, 0.92, 0.70, 1.0), 0.6)

	# Three protruding pre-flood skyscraper shafts
	var tower_offsets := [Vector3(0.0, -9.0, 0.0), Vector3(-11.0, -10.5, -5.0), Vector3(11.0, -10.0, -4.0)]
	for off in tower_offsets:
		var tower := BoxMesh.new()
		tower.size = Vector3(9.5, 18.0, 9.5)
		_add_static_mesh(root, off, tower, glass_tower_mat, true)

	# Main Rooftop Deck connecting the spire crowns
	var deck := BoxMesh.new()
	deck.size = Vector3(26.0, 0.8, 12.0)
	_add_static_mesh(root, Vector3(0.0, 0.0, 0.0), deck, deck_mat, true)

	# Three Interactive Salt-Bronze Rooftop Wind-Chimes (High-C, Low-G, Note-E)
	var chime_mesh := CylinderMesh.new()
	chime_mesh.top_radius = 0.28
	chime_mesh.bottom_radius = 0.42
	chime_mesh.height = 2.6
	_add_interactable(
		root, Vector3(-7.0, 1.7, -3.5), "chime", "spire_high_c",
		"Bronze Chime [High-C]", chime_mesh, chime_mat, 1.2, "tuning_fork_chime", 2.2
	)
	_add_interactable(
		root, Vector3(0.0, 1.7, -4.5), "chime", "spire_low_g",
		"Bronze Chime [Low-G]", chime_mesh, chime_mat, 1.2, "tuning_fork_chime", 2.2
	)
	_add_interactable(
		root, Vector3(7.0, 1.7, -3.5), "chime", "spire_note_e",
		"Bronze Chime [Note-E]", chime_mesh, chime_mat, 1.2, "tuning_fork_chime", 2.2
	)

	# Lin Maris NPC Interactable (Sun-Salvage Artificers articulated rig)
	var npc_mesh := CapsuleMesh.new()
	npc_mesh.radius = 0.45
	npc_mesh.height = 1.7
	var lin_node := _add_interactable(
		root, Vector3(4.5, 1.3, 1.5), "npc", "artificer_lin",
		"Lin Maris [Talk]", npc_mesh, lin_mat, 1.1, "lin_rooftop_workshop", 2.25
	)
	lin_node.attach_character_rig("salvage_guild", 1.1)

	# Return Glider Portal -> Mangrove Terrace
	var pad := BoxMesh.new()
	pad.size = Vector3(2.8, 0.35, 3.2)
	_add_interactable(
		root, Vector3(0.0, 0.6, 4.6), "zone_portal", "mangrove_terrace",
		"Glide Back -> Mangrove Terrace", pad, _make_toon_mat(Color(0.95, 0.76, 0.28, 1.0)), 1.6, "", 1.6
	)


# ==============================================================================
# 3. LUMINOUS KELP REEF (-34, 0, -6)
# ==============================================================================
func _build_luminous_kelp_reef() -> void:
	var root := Node3D.new()
	root.name = "Zone_LuminousKelpReef"
	root.position = Vector3(-34.0, 0.0, -6.0)
	add_child(root)

	var reef_deck_mat := _make_toon_mat(Color(0.22, 0.56, 0.52, 1.0), Color(0.68, 0.98, 0.88, 1.0), 0.45)
	var kelp_mat := _make_toon_mat(Color(0.14, 0.82, 0.54, 1.0), Color(0.62, 1.0, 0.84, 1.0), 0.75)
	_kelp_materials.append(kelp_mat)
	var coral_mat := _make_toon_mat(Color(0.96, 0.52, 0.46, 1.0), Color(1.0, 0.86, 0.76, 1.0), 0.55)
	var mira_mat := _make_toon_mat(Color(0.24, 0.76, 0.66, 1.0), Color(0.88, 1.0, 0.92, 1.0), 0.6)

	var reef_island := CylinderMesh.new()
	reef_island.top_radius = 9.5
	reef_island.bottom_radius = 11.0
	reef_island.height = 2.0
	_add_static_mesh(root, Vector3(0.0, -1.0, 0.0), reef_island, reef_deck_mat, true)

	# Glowing swaying kelp fronds around the reef ring
	var frond_mesh := CylinderMesh.new()
	frond_mesh.top_radius = 0.25
	frond_mesh.bottom_radius = 0.45
	frond_mesh.height = 5.2
	for ang in [0.4, 1.3, 2.2, 3.1, 4.2, 5.3]:
		var pos := Vector3(cos(ang) * 7.8, 1.8, sin(ang) * 7.8)
		_add_static_mesh(root, pos, frond_mesh, kelp_mat, false, Vector3(8.0, rad_to_deg(ang), 6.0))

	# Interactive Kelp Harvest Bed (triggers silent_kelp_blight_trigger at zenith_tide!)
	_add_interactable(
		root, Vector3(-3.5, 1.6, -2.5), "kelp", "lantern_frond_bed",
		"Luminous Kelp Bed [Harvest]", frond_mesh, kelp_mat, 1.4, "kelp_harvester_shears", 3.1
	)

	# Interactive Coral Nursery Arch (Plant Coral)
	var coral_mesh := TorusMesh.new()
	coral_mesh.inner_radius = 1.0
	coral_mesh.outer_radius = 1.6
	_add_interactable(
		root, Vector3(3.5, 1.4, -3.0), "coral", "beacon_arch_north",
		"Coral Arch [Plant Spore]", coral_mesh, coral_mat, 1.5, "coral_spore_ampoule", 2.4
	)

	# Elder's Kelp-Bloom Warning Marker
	var sign_mesh := BoxMesh.new()
	sign_mesh.size = Vector3(1.2, 1.6, 0.3)
	_add_interactable(
		root, Vector3(-0.5, 0.85, -5.2), "lore_clue", "reef_overharvest_warning",
		"Driftwood Marker [Read Warning]", sign_mesh, _make_toon_mat(Color(0.54, 0.40, 0.26, 1.0)), 1.1, "", 1.8
	)

	# Botanist Mira Chen NPC (Reef Keepers articulated rig)
	var npc_mesh := CapsuleMesh.new()
	npc_mesh.radius = 0.45
	npc_mesh.height = 1.7
	var mira_node := _add_interactable(
		root, Vector3(2.8, 0.95, 2.6), "npc", "botanist_mira_chen",
		"Botanist Mira Chen [Talk]", npc_mesh, mira_mat, 1.1, "mira_kelp_nursery_talk", 2.25
	)
	mira_node.attach_character_rig("reef_keepers", 2.4)

	# Return Portal -> Mangrove Terrace
	var pad := BoxMesh.new()
	pad.size = Vector3(2.8, 0.35, 3.2)
	_add_interactable(
		root, Vector3(7.4, 0.2, 0.0), "zone_portal", "mangrove_terrace",
		"Skiff -> Mangrove Terrace", pad, _make_toon_mat(Color(0.95, 0.76, 0.28, 1.0)), 1.6, "", 1.6
	)


# ==============================================================================
# 4. THE SUNKEN GLASS ATRIUM (34, -12, -14)
# ==============================================================================
func _build_sunken_atrium() -> void:
	var root := Node3D.new()
	root.name = "Zone_SunkenAtrium"
	root.position = Vector3(34.0, -12.0, -14.0)
	add_child(root)

	var floor_mat := _make_toon_mat(Color(0.24, 0.32, 0.40, 1.0), Color(0.96, 0.78, 0.42, 1.0), 0.5)
	var holo_mat := _make_toon_mat(Color(0.98, 0.80, 0.24, 1.0), Color(1.0, 0.98, 0.82, 1.0), 1.1)
	var dome_rib_mat := _make_toon_mat(Color(0.36, 0.62, 0.72, 1.0), Color(0.80, 0.96, 1.0, 1.0), 0.7)

	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = 9.0
	floor_mesh.bottom_radius = 9.5
	floor_mesh.height = 1.6
	_add_static_mesh(root, Vector3(0.0, -0.8, 0.0), floor_mesh, floor_mat, true)

	# Pressurized dome ribs framing the dry underwater conservatory
	var rib := TorusMesh.new()
	rib.inner_radius = 8.4
	rib.outer_radius = 8.8
	_add_static_mesh(root, Vector3(0.0, 0.6, 0.0), rib, dome_rib_mat, false, Vector3(90.0, 0.0, 0.0))
	_add_static_mesh(root, Vector3(0.0, 0.6, 0.0), rib, dome_rib_mat, false, Vector3(90.0, 60.0, 0.0))
	_add_static_mesh(root, Vector3(0.0, 0.6, 0.0), rib, dome_rib_mat, false, Vector3(90.0, 120.0, 0.0))

	# Archive Node Echo-Seven Golden Geodesic Hologram
	var holo_mesh := PrismMesh.new()
	holo_mesh.size = Vector3(1.8, 2.2, 1.8)
	var echo_node := _add_interactable(
		root, Vector3(0.0, 2.6, -2.5), "npc", "echo_seven",
		"Archive Node Echo-Seven [Parley]", holo_mesh, holo_mat, 1.5, "echo_seven_atrium_parley", 2.2
	)
	_echo_holo_mesh = echo_node.get_child(0) as MeshInstance3D

	# Bio-Exchange Crystal Ledger Lore Clue
	var crystal_mesh := BoxMesh.new()
	crystal_mesh.size = Vector3(0.9, 1.3, 0.9)
	_add_interactable(
		root, Vector3(-4.2, 0.9, -1.5), "lore_clue", "echo_seven_maintenance_log",
		"Bio-Exchange Ledger [Decrypt]", crystal_mesh, _make_toon_mat(Color(0.32, 0.92, 0.96, 1.0)), 1.1, "", 1.7
	)

	# Return Ascent Lift -> Mangrove Terrace
	var pad := BoxMesh.new()
	pad.size = Vector3(2.8, 0.35, 3.2)
	_add_interactable(
		root, Vector3(-6.8, 0.2, 2.0), "zone_portal", "mangrove_terrace",
		"Ascend -> Mangrove Terrace", pad, _make_toon_mat(Color(0.95, 0.76, 0.28, 1.0)), 1.6, "", 1.6
	)


# ==============================================================================
# 5. SURFACING 3D ARCHIVE WHALE `CETACEA-IX` (22, -18 -> +0.8, -42)
# ==============================================================================
func _build_archive_whale() -> void:
	_whale_root = Node3D.new()
	_whale_root.name = "ArchiveWhale_CetaceaIX"
	_whale_root.position = Vector3(22.0, _whale_target_y, -42.0)
	add_child(_whale_root)

	var hull_mat := _make_toon_mat(Color(0.36, 0.44, 0.50, 1.0), Color(0.68, 0.95, 0.92, 1.0), 0.65)
	var hatch_mat := _make_toon_mat(Color(0.98, 0.80, 0.26, 1.0), Color(1.0, 0.98, 0.80, 1.0), 1.1)
	var coral_ridge_mat := _make_toon_mat(Color(0.92, 0.48, 0.42, 1.0), Color(1.0, 0.84, 0.72, 1.0), 0.5)

	if not _try_add_glb(_whale_root, GLB_WHALE, Vector3.ZERO, Vector3(0.0, 30.0, 0.0)):
		var body_mesh := CapsuleMesh.new()
		body_mesh.radius = 4.2
		body_mesh.height = 22.0
		_add_static_mesh(_whale_root, Vector3.ZERO, body_mesh, hull_mat, true, Vector3(90.0, 30.0, 0.0))
		var fin := BoxMesh.new()
		fin.size = Vector3(5.8, 0.45, 2.2)
		_add_static_mesh(_whale_root, Vector3(-5.2, -0.6, 1.8), fin, hull_mat, false, Vector3(8.0, 42.0, -14.0))
		_add_static_mesh(_whale_root, Vector3(5.2, -0.6, -1.8), fin, hull_mat, false, Vector3(-8.0, 18.0, 14.0))
		var ridge := BoxMesh.new()
		ridge.size = Vector3(1.6, 1.4, 12.0)
		_add_static_mesh(_whale_root, Vector3(0.0, 3.8, 0.0), ridge, coral_ridge_mat, false, Vector3(0.0, 30.0, 0.0))

	# Golden Dorsal Library Hatch (Interactive Cetacea-IX Dialogue!)
	var hatch := CylinderMesh.new()
	hatch.top_radius = 2.0
	hatch.bottom_radius = 2.3
	hatch.height = 1.2
	_add_interactable(
		_whale_root, Vector3(0.0, 4.6, 0.0), "whale_hatch", "cetacea_nine_mind",
		"Archive Whale Cetacea-IX [Board Library]", hatch, hatch_mat, 2.6, "cetacea_nine_library_chat", 2.8
	)


# ==============================================================================
# 6. SUSPENDED MYCELIUM SKY-BRIDGES & ANIMATED SOLARPUNK LANDMARKS
# ==============================================================================
func _build_mycelium_sky_bridges() -> void:
	var bridge_mat := _make_toon_mat(Color(0.76, 0.68, 0.44, 1.0), Color(0.95, 0.98, 0.74, 1.0), 0.5)
	var cable := CylinderMesh.new()
	cable.top_radius = 0.16
	cable.bottom_radius = 0.16
	cable.height = 36.0
	_add_static_mesh(self, Vector3(0.0, 7.2, -18.0), cable, bridge_mat, false, Vector3(68.0, 0.0, 0.0))


func _build_moored_reef_skiff() -> void:
	_skiff_root = Node3D.new()
	_skiff_root.name = "MooredReefSkiff"
	_skiff_root.position = Vector3(-13.8, -0.15, -1.0)
	add_child(_skiff_root)

	if _try_add_glb(_skiff_root, GLB_SKIFF, Vector3.ZERO, Vector3(0.0, 15.0, 0.0)):
		return

	var hull_mat := _make_toon_mat(Color(0.84, 0.76, 0.62, 1.0), Color(0.98, 0.96, 0.86, 1.0), 0.45)
	var sail_mat := StandardMaterial3D.new()
	sail_mat.albedo_color = Color(0.24, 0.86, 0.74, 0.88)
	sail_mat.emission_enabled = true
	sail_mat.emission = Color(0.16, 0.72, 0.62, 1.0)
	sail_mat.emission_energy_multiplier = 0.35
	sail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var hull := CapsuleMesh.new()
	hull.radius = 0.95
	hull.height = 4.6
	_add_static_mesh(_skiff_root, Vector3.ZERO, hull, hull_mat, false, Vector3(90.0, 15.0, 0.0))

	var outrigger := CylinderMesh.new()
	outrigger.top_radius = 0.24
	outrigger.bottom_radius = 0.24
	outrigger.height = 3.8
	_add_static_mesh(_skiff_root, Vector3(-1.85, -0.2, 0.0), outrigger, hull_mat, false, Vector3(90.0, 15.0, 0.0))

	var mast := CylinderMesh.new()
	mast.top_radius = 0.08
	mast.bottom_radius = 0.12
	mast.height = 4.4
	_add_static_mesh(_skiff_root, Vector3(0.0, 2.2, 0.0), mast, _make_toon_mat(Color(0.46, 0.32, 0.20, 1.0)), false)

	var sail := PrismMesh.new()
	sail.size = Vector3(0.14, 3.4, 2.5)
	_add_static_mesh(_skiff_root, Vector3(0.0, 2.5, 0.75), sail, sail_mat, false, Vector3(0.0, 15.0, 0.0))


func _build_thermal_updraft_rings() -> void:
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1.0, 0.92, 0.54, 0.45)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(1.0, 0.86, 0.36, 1.0)
	ring_mat.emission_energy_multiplier = 0.95
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 3.2
	ring_mesh.outer_radius = 3.45

	_thermal_rings.clear()
	for i in range(4):
		var mi := MeshInstance3D.new()
		mi.name = "ThermalRing_%d" % i
		mi.mesh = ring_mesh
		mi.material_override = ring_mat
		mi.position = Vector3(0.0, 2.0 + float(i) * 4.0, -18.0)
		add_child(mi)
		_thermal_rings.append(mi)
