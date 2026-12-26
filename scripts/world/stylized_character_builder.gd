class_name StylizedCharacterBuilder
extends Node3D
## Procedural Articulated Solarpunk Character Rig Builder (Zero External Asset Dependencies).
##
## Replaces plain capsule primitives for both the Player Courier and all 42 NPCs with
## distinct cel-shaded silhouettes tailored to each of the 6 Pelagic Crown factions:
## - reef_keepers      : Wide-brimmed Sky-Mangrove sun hat, emerald tunic, glowing spore satchel
## - salvage_guild     : Brass optical goggles, amber utility apron, photovoltaic coil pack
## - wind_weavers      : Swept aviator scarf, kelp-silk flight jacket, folded glider pack
## - tide_choir        : Acoustic salt-bronze shoulder mantle, turquoise resonant cowl
## - halite_syndicate  : Crisp salt-white thermal coat, sodium-gold respirator collar
## - deep_archive      : Floating golden-cyan holographic polyhedron + orbital harmonic rings
##
## Includes smooth idle breathing, subtle arm/scarf sway, walking stride animation,
## and a posture-reactive emissive status gem.

const WORLD_SHADER_PATH := "res://addons/chronicle_engine/shaders/stylized_world.gdshader"

var _world_shader: Shader
var _body_pivot: Node3D
var _head_pivot: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _scarf_or_halo: Node3D
var _posture_gem_mat: StandardMaterial3D
var _is_ai_hologram: bool = false
var _anim_phase: float = 0.0
var _walk_speed_ratio: float = 0.0
var _glide_bank: float = 0.0


func build_character(faction_id: String, is_player: bool = false, seed_offset: float = 0.0) -> void:
	_world_shader = load(WORLD_SHADER_PATH) as Shader
	_anim_phase = seed_offset
	_is_ai_hologram = (faction_id == "deep_archive")

	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	add_child(_body_pivot)

	if _is_ai_hologram:
		_build_archive_ai_rig()
		return

	var pal := _get_faction_palette(faction_id, is_player)
	var tunic_mat := _make_toon_mat(pal["tunic"], pal["rim"], 0.55)
	var accent_mat := _make_toon_mat(pal["accent"], pal["rim"], 0.70)
	var skin_mat := _make_toon_mat(pal["skin"], Color(1.0, 0.94, 0.86, 1.0), 0.35)
	var dark_mat := _make_toon_mat(Color(0.18, 0.22, 0.26, 1.0), pal["rim"], 0.25)

	# Boots / lower tunic base
	var skirt := CylinderMesh.new()
	skirt.top_radius = 0.26
	skirt.bottom_radius = 0.36
	skirt.height = 0.62
	_add_part(_body_pivot, Vector3(0.0, 0.31, 0.0), skirt, dark_mat)

	# Upper Torso / Solarpunk Tunic
	var torso := CylinderMesh.new()
	torso.top_radius = 0.24
	torso.bottom_radius = 0.30
	torso.height = 0.68
	_add_part(_body_pivot, Vector3(0.0, 0.92, 0.0), torso, tunic_mat)

	# Sash / Belt trim
	var belt := TorusMesh.new()
	belt.inner_radius = 0.25
	belt.outer_radius = 0.31
	_add_part(_body_pivot, Vector3(0.0, 0.68, 0.0), belt, accent_mat, Vector3(90.0, 0.0, 0.0))

	# Articulated Arms
	var arm_mesh := CapsuleMesh.new()
	arm_mesh.radius = 0.095
	arm_mesh.height = 0.54

	_left_arm = Node3D.new()
	_left_arm.position = Vector3(-0.33, 1.16, 0.0)
	_body_pivot.add_child(_left_arm)
	_add_part(_left_arm, Vector3(0.0, -0.22, 0.0), arm_mesh, tunic_mat)

	_right_arm = Node3D.new()
	_right_arm.position = Vector3(0.33, 1.16, 0.0)
	_body_pivot.add_child(_right_arm)
	_add_part(_right_arm, Vector3(0.0, -0.22, 0.0), arm_mesh, tunic_mat)

	# Head Pivot
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0.0, 1.44, 0.0)
	_body_pivot.add_child(_head_pivot)

	var head := SphereMesh.new()
	head.radius = 0.23
	head.height = 0.46
	_add_part(_head_pivot, Vector3.ZERO, head, skin_mat)

	# Stylized Eyes facing -Z (forward)
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.032
	eye_mesh.height = 0.064
	_add_part(_head_pivot, Vector3(-0.08, 0.03, -0.20), eye_mesh, dark_mat)
	_add_part(_head_pivot, Vector3(0.08, 0.03, -0.20), eye_mesh, dark_mat)

	# Faction-Signature Accessories
	_scarf_or_halo = Node3D.new()
	_scarf_or_halo.position = Vector3(0.0, 1.24, 0.16)
	_body_pivot.add_child(_scarf_or_halo)

	match faction_id:
		"reef_keepers":
			# Wide-brimmed woven Sky-Mangrove sun hat + glowing spore satchel
			var brim := CylinderMesh.new()
			brim.top_radius = 0.48
			brim.bottom_radius = 0.54
			brim.height = 0.06
			_add_part(_head_pivot, Vector3(0.0, 0.16, 0.0), brim, accent_mat)
			var crown := CylinderMesh.new()
			crown.top_radius = 0.18
			crown.bottom_radius = 0.24
			crown.height = 0.18
			_add_part(_head_pivot, Vector3(0.0, 0.26, 0.0), crown, tunic_mat)
			var satchel := SphereMesh.new()
			satchel.radius = 0.14
			satchel.height = 0.22
			_add_part(_scarf_or_halo, Vector3(0.24, -0.35, -0.05), satchel, accent_mat)
		"salvage_guild":
			# Brass optical goggles + photovoltaic backpack coil
			var goggle := CylinderMesh.new()
			goggle.top_radius = 0.065
			goggle.bottom_radius = 0.065
			goggle.height = 0.08
			_add_part(_head_pivot, Vector3(-0.085, 0.11, -0.19), goggle, accent_mat, Vector3(90.0, 0.0, 0.0))
			_add_part(_head_pivot, Vector3(0.085, 0.11, -0.19), goggle, accent_mat, Vector3(90.0, 0.0, 0.0))
			var pack := BoxMesh.new()
			pack.size = Vector3(0.36, 0.44, 0.18)
			_add_part(_scarf_or_halo, Vector3(0.0, -0.22, 0.14), pack, accent_mat)
		"wind_weavers":
			# Flowing Courier Aviator Scarf + folded solar-wing pack
			var scarf := BoxMesh.new()
			scarf.size = Vector3(0.22, 0.08, 0.62)
			_add_part(_scarf_or_halo, Vector3(0.0, 0.02, 0.26), scarf, accent_mat, Vector3(-16.0, 0.0, 0.0))
			var pack := CylinderMesh.new()
			pack.top_radius = 0.12
			pack.bottom_radius = 0.14
			pack.height = 0.52
			_add_part(_scarf_or_halo, Vector3(0.0, -0.24, 0.10), pack, dark_mat)
		"tide_choir":
			# Resonant bronze shoulder mantle + acoustic hood
			var mantle := TorusMesh.new()
			mantle.inner_radius = 0.24
			mantle.outer_radius = 0.36
			_add_part(_body_pivot, Vector3(0.0, 1.24, 0.0), mantle, accent_mat, Vector3(90.0, 0.0, 0.0))
			var cowl := SphereMesh.new()
			cowl.radius = 0.27
			cowl.height = 0.38
			_add_part(_head_pivot, Vector3(0.0, 0.06, 0.05), cowl, tunic_mat)
		"halite_syndicate":
			# Structured salt-crystal collar + sodium-gold visor strip
			var collar := CylinderMesh.new()
			collar.top_radius = 0.32
			collar.bottom_radius = 0.28
			collar.height = 0.16
			_add_part(_body_pivot, Vector3(0.0, 1.26, 0.0), collar, accent_mat)
			var visor := BoxMesh.new()
			visor.size = Vector3(0.30, 0.08, 0.08)
			_add_part(_head_pivot, Vector3(0.0, 0.04, -0.21), visor, accent_mat)

	# Posture-Reactive Status Gem hovering softly over shoulder for NPCs
	if not is_player:
		_posture_gem_mat = StandardMaterial3D.new()
		_posture_gem_mat.albedo_color = Color(0.92, 0.98, 0.95, 1.0)
		_posture_gem_mat.emission_enabled = true
		_posture_gem_mat.emission = Color(0.45, 0.95, 0.82, 1.0)
		_posture_gem_mat.emission_energy_multiplier = 1.2
		var gem := PrismMesh.new()
		gem.size = Vector3(0.16, 0.24, 0.16)
		_add_part(_body_pivot, Vector3(0.42, 1.62, 0.0), gem, _posture_gem_mat)
	else:
		_build_player_gear_attachments()


var _gear_attachments: Dictionary = {}


func _build_player_gear_attachments() -> void:
	if _body_pivot == null or _head_pivot == null:
		return

	# 1. Stratosphere Thermal Glider Harness (twin gilded solar stabilizer fins)
	var harness := Node3D.new()
	harness.name = "Gear_ThermalGliderHarness"
	harness.visible = false
	_body_pivot.add_child(harness)
	var gold_mat := _make_toon_mat(Color(1.0, 0.82, 0.26, 1.0), Color(0.75, 0.98, 1.0, 1.0), 0.95)
	for side in [-1.0, 1.0]:
		var fin := BoxMesh.new()
		fin.size = Vector3(0.42, 0.62, 0.08)
		_add_part(harness, Vector3(side * 0.34, 1.08, 0.28), fin, gold_mat, Vector3(12.0, side * 18.0, -side * 22.0))
	_gear_attachments["thermal_glider_harness"] = harness

	# 2. Resonance Glass Harp Bow (luminous cyan crystal bow slung diagonally on back)
	var harp := Node3D.new()
	harp.name = "Gear_GlassHarpBow"
	harp.visible = false
	_body_pivot.add_child(harp)
	var cyan_mat := _make_toon_mat(Color(0.32, 0.96, 1.0, 1.0), Color(0.95, 1.0, 1.0, 1.0), 1.15)
	var bow_arc := TorusMesh.new()
	bow_arc.inner_radius = 0.28
	bow_arc.outer_radius = 0.33
	_add_part(harp, Vector3(0.0, 1.04, 0.30), bow_arc, cyan_mat, Vector3(90.0, 0.0, 28.0))
	_gear_attachments["glass_harp_bow"] = harp

	# 3. Optical Decryptor Lens (amber-cyan holo eyepiece visor on Courier head)
	var lens := Node3D.new()
	lens.name = "Gear_OptiDecryptorLens"
	lens.visible = false
	_head_pivot.add_child(lens)
	var lens_mat := _make_toon_mat(Color(0.28, 0.92, 0.98, 1.0), Color(1.0, 0.95, 0.65, 1.0), 1.2)
	var monocle := CylinderMesh.new()
	monocle.top_radius = 0.075
	monocle.bottom_radius = 0.075
	monocle.height = 0.07
	_add_part(lens, Vector3(0.09, 0.03, -0.23), monocle, lens_mat, Vector3(90.0, 0.0, 0.0))
	_gear_attachments["opti_decryptor_lens"] = lens

	# 4. Abyssal Rebreather Rig (titanium dive collar + glowing teal pressure canisters)
	var rebreather := Node3D.new()
	rebreather.name = "Gear_AbyssalRebreather"
	rebreather.visible = false
	_body_pivot.add_child(rebreather)
	var dive_mat := _make_toon_mat(Color(0.22, 0.86, 0.78, 1.0), Color(0.85, 1.0, 1.0, 1.0), 1.0)
	var collar := TorusMesh.new()
	collar.inner_radius = 0.22
	collar.outer_radius = 0.30
	_add_part(rebreather, Vector3(0.0, 1.26, 0.0), collar, dive_mat, Vector3(90.0, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		var tank := CylinderMesh.new()
		tank.top_radius = 0.08
		tank.bottom_radius = 0.08
		tank.height = 0.48
		_add_part(rebreather, Vector3(side * 0.14, 0.94, 0.28), tank, dive_mat)
	_gear_attachments["abyssal_rebreather_rig"] = rebreather

	# 5. Bioluminescent Strobe Lantern (warm emerald-cyan hip lantern)
	var lantern := Node3D.new()
	lantern.name = "Gear_BiolumLantern"
	lantern.visible = false
	_body_pivot.add_child(lantern)
	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = Color(0.38, 1.0, 0.82, 1.0)
	orb_mat.emission_enabled = true
	orb_mat.emission = Color(0.32, 1.0, 0.78, 1.0)
	orb_mat.emission_energy_multiplier = 1.6
	var orb := SphereMesh.new()
	orb.radius = 0.11
	orb.height = 0.22
	_add_part(lantern, Vector3(-0.32, 0.68, -0.06), orb, orb_mat)
	_gear_attachments["biolum_strobe_lantern"] = lantern


func update_equipped_gear_visuals(equipped_by_slot: Dictionary) -> void:
	var active_ids: Array[String] = []
	for slot_id in equipped_by_slot.keys():
		var iid := str(equipped_by_slot[slot_id])
		if not iid.is_empty():
			active_ids.append(iid)
	for gear_id in _gear_attachments.keys():
		var node: Node3D = _gear_attachments[gear_id]
		if node != null and is_instance_valid(node):
			node.visible = (gear_id in active_ids)


func get_visible_gear_attachments() -> Array[String]:
	var shown: Array[String] = []
	for gear_id in _gear_attachments.keys():
		var node: Node3D = _gear_attachments[gear_id]
		if node != null and is_instance_valid(node) and node.visible:
			shown.append(str(gear_id))
	return shown


func _build_archive_ai_rig() -> void:
	var core_mat := _make_toon_mat(Color(1.0, 0.84, 0.32, 1.0), Color(0.70, 0.98, 1.0, 1.0), 1.15)
	var ring_mat := _make_toon_mat(Color(0.28, 0.88, 0.96, 1.0), Color(0.95, 1.0, 1.0, 1.0), 0.95)

	var core := PrismMesh.new()
	core.size = Vector3(0.75, 1.25, 0.75)
	_add_part(_body_pivot, Vector3(0.0, 1.15, 0.0), core, core_mat)

	_scarf_or_halo = Node3D.new()
	_scarf_or_halo.position = Vector3(0.0, 1.15, 0.0)
	_body_pivot.add_child(_scarf_or_halo)

	var ring := TorusMesh.new()
	ring.inner_radius = 0.56
	ring.outer_radius = 0.64
	_add_part(_scarf_or_halo, Vector3.ZERO, ring, ring_mat, Vector3(68.0, 0.0, 0.0))
	_add_part(_scarf_or_halo, Vector3.ZERO, ring, ring_mat, Vector3(-68.0, 45.0, 0.0))

	_posture_gem_mat = StandardMaterial3D.new()
	_posture_gem_mat.albedo_color = Color(0.60, 0.96, 1.0, 1.0)
	_posture_gem_mat.emission_enabled = true
	_posture_gem_mat.emission = Color(0.45, 0.95, 1.0, 1.0)
	_posture_gem_mat.emission_energy_multiplier = 1.4
	var orb := SphereMesh.new()
	orb.radius = 0.14
	orb.height = 0.28
	_add_part(_body_pivot, Vector3(0.0, 1.95, 0.0), orb, _posture_gem_mat)


func set_motion_state(walk_ratio: float, is_gliding: bool, bank_angle: float = 0.0) -> void:
	_walk_speed_ratio = clampf(walk_ratio, 0.0, 1.2)
	_glide_bank = bank_angle if is_gliding else 0.0
	if _body_pivot != null and not _is_ai_hologram:
		var target_pitch := deg_to_rad(-22.0) if is_gliding else 0.0
		_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, target_pitch, 0.18)
		_body_pivot.rotation.z = lerpf(_body_pivot.rotation.z, clampf(_glide_bank, -0.35, 0.35), 0.15)


func set_posture_gem_color(col: Color) -> void:
	if _posture_gem_mat != null:
		_posture_gem_mat.albedo_color = col
		_posture_gem_mat.emission = col


func _process(delta: float) -> void:
	_anim_phase += delta
	if _body_pivot == null:
		return

	if _is_ai_hologram:
		_body_pivot.position.y = sin(_anim_phase * 2.2) * 0.14
		if _scarf_or_halo != null:
			_scarf_or_halo.rotate_y(delta * 1.15)
		return

	# Gentle breathing + stride bob
	var stride_freq := 8.5 if _walk_speed_ratio > 0.08 else 2.2
	var bob_amp := 0.06 * _walk_speed_ratio if _walk_speed_ratio > 0.08 else 0.02
	_body_pivot.position.y = absf(sin(_anim_phase * stride_freq)) * bob_amp

	# Swinging arms while walking, gentle idle sway while standing
	var arm_swing := sin(_anim_phase * 8.5) * 0.55 * _walk_speed_ratio + sin(_anim_phase * 1.8) * 0.05
	if _left_arm != null:
		_left_arm.rotation.x = arm_swing
	if _right_arm != null:
		_right_arm.rotation.x = -arm_swing

	# Flowing scarf / satchel flutter in the sea breeze
	if _scarf_or_halo != null:
		_scarf_or_halo.rotation.x = sin(_anim_phase * 3.4) * (0.08 + _walk_speed_ratio * 0.16)


func _get_faction_palette(faction_id: String, is_player: bool) -> Dictionary:
	if is_player:
		return {
			"tunic": Color(0.16, 0.62, 0.64, 1.0),
			"accent": Color(0.98, 0.76, 0.24, 1.0),
			"skin": Color(0.86, 0.70, 0.56, 1.0),
			"rim": Color(0.95, 1.0, 0.90, 1.0),
		}
	match faction_id:
		"reef_keepers":
			return {
				"tunic": Color(0.20, 0.58, 0.42, 1.0),
				"accent": Color(0.86, 0.74, 0.42, 1.0),
				"skin": Color(0.82, 0.66, 0.52, 1.0),
				"rim": Color(0.84, 1.0, 0.86, 1.0),
			}
		"salvage_guild":
			return {
				"tunic": Color(0.82, 0.48, 0.20, 1.0),
				"accent": Color(0.95, 0.80, 0.34, 1.0),
				"skin": Color(0.76, 0.58, 0.44, 1.0),
				"rim": Color(1.0, 0.94, 0.78, 1.0),
			}
		"wind_weavers":
			return {
				"tunic": Color(0.24, 0.56, 0.76, 1.0),
				"accent": Color(0.98, 0.72, 0.28, 1.0),
				"skin": Color(0.88, 0.72, 0.58, 1.0),
				"rim": Color(0.86, 0.98, 1.0, 1.0),
			}
		"tide_choir":
			return {
				"tunic": Color(0.22, 0.68, 0.66, 1.0),
				"accent": Color(0.82, 0.66, 0.34, 1.0),
				"skin": Color(0.78, 0.62, 0.50, 1.0),
				"rim": Color(0.78, 1.0, 0.96, 1.0),
			}
		"halite_syndicate":
			return {
				"tunic": Color(0.88, 0.88, 0.92, 1.0),
				"accent": Color(0.96, 0.60, 0.18, 1.0),
				"skin": Color(0.80, 0.66, 0.54, 1.0),
				"rim": Color(1.0, 0.96, 0.88, 1.0),
			}
		_:
			return {
				"tunic": Color(0.32, 0.64, 0.56, 1.0),
				"accent": Color(0.92, 0.78, 0.36, 1.0),
				"skin": Color(0.84, 0.68, 0.54, 1.0),
				"rim": Color(0.92, 1.0, 0.92, 1.0),
			}


func _make_toon_mat(albedo: Color, rim: Color, rim_strength: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _world_shader
	mat.set_shader_parameter(&"albedo_color", albedo)
	mat.set_shader_parameter(&"rim_color", rim)
	mat.set_shader_parameter(&"rim_strength", rim_strength)
	mat.set_shader_parameter(&"roughness_val", 0.72)
	return mat


func _add_part(parent: Node3D, pos: Vector3, mesh: Mesh, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi
