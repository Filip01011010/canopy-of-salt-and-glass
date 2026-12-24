class_name WorldVFXManager
extends Node3D
## Dynamic In-World Solarpunk VFX & Wildlife Manager for Canopy of Salt & Glass.
##
## Features:
## - Expanding Golden Acoustic Chime Resonance Rings when striking bronze bells
## - Bioluminescent Lantern-Ray Flock gliding over Inner Canopy when `reef_health >= 65`
##   (automatically disperses if reef vitality falls below 45!)
## - Swirling Violet Blight Spore Cloud over Luminous Kelp Reef when `kelp_blight_active == true`

var _lantern_flock_root: Node3D
var _lantern_rays: Array[Node3D] = []
var _blight_cloud_root: Node3D
var _blight_spores: Array[MeshInstance3D] = []
var _active_chime_rings: Array[Dictionary] = []
var _time: float = 0.0


func _ready() -> void:
	_build_lantern_ray_flock()
	_build_blight_spore_cloud()


func _build_lantern_ray_flock() -> void:
	_lantern_flock_root = Node3D.new()
	_lantern_flock_root.name = "LanternRayFlock"
	add_child(_lantern_flock_root)

	var ray_mat := StandardMaterial3D.new()
	ray_mat.albedo_color = Color(0.24, 0.96, 0.80, 0.85)
	ray_mat.emission_enabled = true
	ray_mat.emission = Color(0.20, 0.94, 0.78, 1.0)
	ray_mat.emission_energy_multiplier = 1.1
	ray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var body_mesh := PrismMesh.new()
	body_mesh.size = Vector3(1.6, 0.14, 1.2)
	var tail_mesh := CylinderMesh.new()
	tail_mesh.top_radius = 0.02
	tail_mesh.bottom_radius = 0.05
	tail_mesh.height = 1.1

	for i in range(6):
		var ray := Node3D.new()
		ray.name = "LanternRay_%d" % i
		var mi := MeshInstance3D.new()
		mi.mesh = body_mesh
		mi.material_override = ray_mat
		ray.add_child(mi)

		var tail := MeshInstance3D.new()
		tail.mesh = tail_mesh
		tail.material_override = ray_mat
		tail.position = Vector3(0.0, 0.0, 0.95)
		tail.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		ray.add_child(tail)

		_lantern_flock_root.add_child(ray)
		_lantern_rays.append(ray)


func _build_blight_spore_cloud() -> void:
	_blight_cloud_root = Node3D.new()
	_blight_cloud_root.name = "VioletBlightSporeCloud"
	_blight_cloud_root.position = Vector3(-34.0, 2.2, -6.0)
	_blight_cloud_root.visible = false
	add_child(_blight_cloud_root)

	var spore_mat := StandardMaterial3D.new()
	spore_mat.albedo_color = Color(0.76, 0.28, 0.96, 0.72)
	spore_mat.emission_enabled = true
	spore_mat.emission = Color(0.84, 0.34, 1.0, 1.0)
	spore_mat.emission_energy_multiplier = 1.4
	spore_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44

	for i in range(14):
		var sp := MeshInstance3D.new()
		sp.mesh = sphere
		sp.material_override = spore_mat
		var ang := (float(i) / 14.0) * TAU
		var rad := 2.4 + fmod(float(i) * 1.7, 5.2)
		sp.position = Vector3(cos(ang) * rad, fmod(float(i) * 0.9, 4.5), sin(ang) * rad)
		_blight_cloud_root.add_child(sp)
		_blight_spores.append(sp)


func sync_ecology_vfx(reef_health: int, kelp_blight_active: bool) -> void:
	if _lantern_flock_root != null:
		_lantern_flock_root.visible = (reef_health >= 55 and not kelp_blight_active)
	if _blight_cloud_root != null:
		_blight_cloud_root.visible = kelp_blight_active


func is_lantern_flock_visible() -> bool:
	return _lantern_flock_root != null and _lantern_flock_root.visible


func is_blight_cloud_visible() -> bool:
	return _blight_cloud_root != null and _blight_cloud_root.visible


func spawn_chime_resonance_ring(world_pos: Vector3, tint: Color = Color(0.45, 0.98, 0.88, 0.85)) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.75
	torus.outer_radius = 0.88
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 1.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.global_position = world_pos
	add_child(ring)
	_active_chime_rings.append({"node": ring, "mat": mat, "age": 0.0, "duration": 1.4})


func _process(delta: float) -> void:
	_time += delta

	# Animate graceful Lantern-Ray flock gliding over Mangrove Terrace & Luminous Reef
	if _lantern_flock_root != null and _lantern_flock_root.visible:
		for i in range(_lantern_rays.size()):
			var ray := _lantern_rays[i]
			var ang := _time * 0.35 + float(i) * (TAU / float(_lantern_rays.size()))
			var rad := 14.5 + sin(_time * 0.7 + float(i)) * 3.2
			var next_ang := ang + 0.05
			var pos := Vector3(-12.0 + cos(ang) * rad, 3.8 + sin(_time * 1.6 + float(i)) * 1.1, -6.0 + sin(ang) * rad)
			var next_pos := Vector3(-12.0 + cos(next_ang) * rad, pos.y, -6.0 + sin(next_ang) * rad)
			ray.position = pos
			ray.look_at(next_pos, Vector3.UP)
			ray.rotation.z = sin(_time * 3.0 + float(i)) * 0.18

	# Animate Violet Blight drifting spores
	if _blight_cloud_root != null and _blight_cloud_root.visible:
		_blight_cloud_root.rotate_y(delta * 0.25)
		for i in range(_blight_spores.size()):
			var sp := _blight_spores[i]
			sp.position.y = 0.6 + fmod(_time * 0.8 + float(i) * 0.7, 5.2)

	# Expand and fade acoustic chime resonance rings
	var idx := _active_chime_rings.size() - 1
	while idx >= 0:
		var item: Dictionary = _active_chime_rings[idx]
		var age := float(item["age"]) + delta
		var dur := float(item["duration"])
		var node: MeshInstance3D = item["node"]
		if age >= dur or node == null or not is_instance_valid(node):
			if node != null and is_instance_valid(node):
				node.queue_free()
			_active_chime_rings.remove_at(idx)
			idx -= 1
			continue
		item["age"] = age
		var t := age / dur
		var s := 1.0 + t * 9.5
		node.scale = Vector3(s, 1.0, s)
		var mat: StandardMaterial3D = item["mat"]
		var c := mat.albedo_color
		c.a = (1.0 - t) * 0.85
		mat.albedo_color = c
		idx -= 1
