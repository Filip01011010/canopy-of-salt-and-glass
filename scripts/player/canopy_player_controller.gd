class_name CanopyPlayerController
extends "res://addons/chronicle_engine/scripts/player/hybrid_touch_controller.gd"
## Enhanced Mobile + Desktop 3D Controller for Canopy of Salt & Glass.
## Extends HybridTouchController with:
## - Solar-Wing Gliding physics & visual kelp-silk wing deployment
## - Sunlit Thermal Updraft columns for vertical spire-to-spire ascent
## - Underwater Dive-Pod / Swimming buoyancy mode
## - Smooth touch/key camera yaw orbit

signal glide_state_changed(is_gliding: bool)
signal thermal_entered(thermal_id: String)
signal vehicle_mode_changed(mode: String)

const GLB_SKIFF := "res://assets/models/coral_skiff.glb"
const GLB_DIVE_POD := "res://assets/models/aegis_dive_pod.glb"

@export var jump_velocity: float = 8.4
@export var glide_speed: float = 11.5
@export var glide_sink_speed: float = 2.2
@export var skiff_speed: float = 14.0
@export var swim_speed: float = 7.5

var base_glide_speed: float = 11.5
var base_glide_sink_speed: float = 2.2
var base_skiff_speed: float = 14.0
var base_swim_speed: float = 7.5
var thermal_lift_multiplier: float = 1.0

var is_gliding: bool = false
var is_submerged_zone: bool = false
var vehicle_mode: String = "on_foot_glider"  # on_foot_glider | reef_skiff | dive_pod
var vertical_swim_input: float = 0.0
var camera_yaw_offset: float = 0.0

var _thermal_columns: Array[Dictionary] = []
var _wings_root: Node3D
var _skiff_vessel: Node3D
var _dive_pod_vessel: Node3D
var _wing_unfold: float = 0.0
var _player_rig: StylizedCharacterBuilder
var _active_thermal_id: String = ""
var _orbit_touch_idx: int = -1
var _bob_time: float = 0.0


func _ready() -> void:
	base_glide_speed = glide_speed
	base_glide_sink_speed = glide_sink_speed
	base_skiff_speed = skiff_speed
	base_swim_speed = swim_speed
	_build_player_character_rig()
	_build_solar_glider_wings()
	_build_playable_vehicles()


func apply_skill_and_equipment_modifiers(mods: Dictionary) -> void:
	glide_speed = base_glide_speed + float(mods.get("glide_speed_bonus", 0.0))
	glide_sink_speed = maxf(0.55, base_glide_sink_speed * float(mods.get("glide_sink_mult", 1.0)))
	skiff_speed = base_skiff_speed + float(mods.get("skiff_speed_bonus", 0.0))
	swim_speed = base_swim_speed + float(mods.get("swim_speed_bonus", 0.0))
	thermal_lift_multiplier = float(mods.get("thermal_lift_mult", 1.0))


func sync_equipped_gear_visuals(equipped_by_slot: Dictionary) -> void:
	if _player_rig != null:
		_player_rig.update_equipped_gear_visuals(equipped_by_slot)


func get_visible_gear_attachments() -> Array[String]:
	if _player_rig != null:
		return _player_rig.get_visible_gear_attachments()
	return []


func _build_player_character_rig() -> void:
	var old_body := get_node_or_null("BodyMesh")
	if old_body != null and old_body is Node3D:
		old_body.visible = false
	_player_rig = StylizedCharacterBuilder.new()
	_player_rig.name = "CourierCharacterRig"
	_player_rig.position = Vector3(0.0, -0.8, 0.0)
	add_child(_player_rig)
	_player_rig.build_character("wind_weavers", true, 0.0)


func _build_playable_vehicles() -> void:
	_skiff_vessel = Node3D.new()
	_skiff_vessel.name = "PlayableReefSkiff"
	_skiff_vessel.position = Vector3(0.0, -0.75, 0.0)
	_skiff_vessel.visible = false
	add_child(_skiff_vessel)
	if ResourceLoader.exists(GLB_SKIFF):
		var sk_scene: Variant = load(GLB_SKIFF)
		if sk_scene is PackedScene:
			var sk_inst: Node = sk_scene.instantiate()
			_skiff_vessel.add_child(sk_inst)
	if _skiff_vessel.get_child_count() == 0:
		var fallback := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.85
		cap.height = 4.2
		fallback.mesh = cap
		fallback.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_skiff_vessel.add_child(fallback)

	_dive_pod_vessel = Node3D.new()
	_dive_pod_vessel.name = "PlayableAegisDivePod"
	_dive_pod_vessel.position = Vector3(0.0, 0.0, 0.0)
	_dive_pod_vessel.visible = false
	add_child(_dive_pod_vessel)
	if ResourceLoader.exists(GLB_DIVE_POD):
		var dp_scene: Variant = load(GLB_DIVE_POD)
		if dp_scene is PackedScene:
			var dp_inst: Node = dp_scene.instantiate()
			_dive_pod_vessel.add_child(dp_inst)
	if _dive_pod_vessel.get_child_count() == 0:
		var fallback_pod := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 1.2
		sph.height = 2.4
		fallback_pod.mesh = sph
		_dive_pod_vessel.add_child(fallback_pod)


func set_vehicle_mode(mode: String) -> void:
	var clean_mode := mode if mode in ["on_foot_glider", "reef_skiff", "dive_pod"] else "on_foot_glider"
	if vehicle_mode == clean_mode:
		return
	vehicle_mode = clean_mode
	if vehicle_mode != "on_foot_glider" and is_gliding:
		_set_gliding(false)
	if _skiff_vessel != null:
		_skiff_vessel.visible = (vehicle_mode == "reef_skiff")
	if _dive_pod_vessel != null:
		_dive_pod_vessel.visible = (vehicle_mode == "dive_pod")
	if _player_rig != null:
		_player_rig.visible = (vehicle_mode != "dive_pod")
	vehicle_mode_changed.emit(vehicle_mode)


func toggle_reef_skiff() -> void:
	if is_submerged_zone:
		set_vehicle_mode("dive_pod")
		return
	set_vehicle_mode("on_foot_glider" if vehicle_mode == "reef_skiff" else "reef_skiff")


func _build_solar_glider_wings() -> void:
	_wings_root = Node3D.new()
	_wings_root.name = "SolarGliderWings"
	_wings_root.position = Vector3(0.0, 0.45, 0.18)
	_wings_root.scale = Vector3(0.05, 0.05, 0.05)
	_wings_root.visible = false
	add_child(_wings_root)

	var silk_mat := StandardMaterial3D.new()
	silk_mat.albedo_color = Color(0.98, 0.80, 0.28, 0.86)
	silk_mat.emission_enabled = true
	silk_mat.emission = Color(0.92, 0.66, 0.18, 1.0)
	silk_mat.emission_energy_multiplier = 0.55
	silk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var spar_mat := StandardMaterial3D.new()
	spar_mat.albedo_color = Color(0.42, 0.30, 0.20, 1.0)

	for side in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2.15, 0.06, 0.92)
		wing.mesh = box
		wing.material_override = silk_mat
		wing.position = Vector3(side * 1.22, 0.0, 0.06)
		wing.rotation_degrees = Vector3(0.0, -side * 14.0, side * 7.0)
		_wings_root.add_child(wing)

		var spar := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.04
		cyl.bottom_radius = 0.05
		cyl.height = 2.3
		spar.mesh = cyl
		spar.material_override = spar_mat
		spar.position = Vector3(side * 1.18, 0.04, -0.34)
		spar.rotation_degrees = Vector3(0.0, -side * 14.0, 90.0 + side * 7.0)
		_wings_root.add_child(spar)

		var tip := MeshInstance3D.new()
		var tip_box := BoxMesh.new()
		tip_box.size = Vector3(0.65, 0.05, 0.45)
		tip.mesh = tip_box
		tip.material_override = silk_mat
		tip.position = Vector3(side * 2.42, 0.18, 0.24)
		tip.rotation_degrees = Vector3(0.0, -side * 24.0, side * 18.0)
		_wings_root.add_child(tip)


func register_thermal_column(thermal_id: String, origin: Vector3, radius: float = 3.5, lift_speed: float = 9.5, top_y: float = 24.0) -> void:
	_thermal_columns.append({
		"id": thermal_id,
		"origin": origin,
		"radius": radius,
		"lift_speed": lift_speed,
		"top_y": top_y,
	})


func clear_thermal_columns() -> void:
	_thermal_columns.clear()
	_active_thermal_id = ""


func set_submerged_zone(enabled: bool) -> void:
	is_submerged_zone = enabled
	if enabled:
		if is_gliding:
			_set_gliding(false)
		set_vehicle_mode("dive_pod")
	elif vehicle_mode == "dive_pod":
		set_vehicle_mode("on_foot_glider")


func set_vertical_swim_input(val: float) -> void:
	vertical_swim_input = clampf(val, -1.0, 1.0)


func rotate_camera_yaw(delta_rad: float) -> void:
	camera_yaw_offset += delta_rad
	if camera_node != null:
		var radius := 7.5
		camera_node.position = Vector3(sin(camera_yaw_offset) * radius, 5.5, cos(camera_yaw_offset) * radius)
		camera_node.look_at(global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)


func trigger_jump_or_glide() -> void:
	if is_submerged_zone:
		velocity.y = swim_speed * 0.65
		return
	if vehicle_mode == "reef_skiff":
		set_vehicle_mode("on_foot_glider")
		velocity.y = jump_velocity * 0.9
		return
	if is_on_floor():
		velocity.y = jump_velocity
		_set_gliding(false)
	else:
		_set_gliding(not is_gliding)


func _set_gliding(enabled: bool) -> void:
	if is_gliding == enabled:
		return
	is_gliding = enabled
	if _wings_root != null and is_gliding:
		_wings_root.visible = true
	glide_state_changed.emit(is_gliding)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		trigger_jump_or_glide()
		return
	# Right-half touch-drag camera orbit (does not conflict with left-thumb virtual joystick!)
	var vp_w := get_viewport().get_visible_rect().size.x if get_viewport() != null else 1280.0
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x > vp_w * 0.45 and _orbit_touch_idx == -1:
			_orbit_touch_idx = event.index
		elif not event.pressed and event.index == _orbit_touch_idx:
			_orbit_touch_idx = -1
	elif event is InputEventScreenDrag and event.index == _orbit_touch_idx:
		rotate_camera_yaw(-event.relative.x * 0.0065)
		return
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
		rotate_camera_yaw(-event.relative.x * 0.006)
		return
	super._unhandled_input(event)


func _physics_process(delta: float) -> void:
	_bob_time += delta
	var input_dir := _joystick_input
	if input_dir.length_squared() < 0.01:
		input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	# Rotate movement vector relative to camera yaw offset
	var active_speed := move_speed
	if vehicle_mode == "reef_skiff":
		active_speed = skiff_speed
	elif is_gliding:
		active_speed = glide_speed
	elif is_submerged_zone:
		active_speed = swim_speed

	var move_vec := Vector3.ZERO
	if input_dir.length_squared() > 0.01:
		var flat := Vector3(input_dir.x, 0.0, input_dir.y).normalized()
		move_vec = flat.rotated(Vector3.UP, camera_yaw_offset) * active_speed
	elif _has_tap_target:
		var diff := _tap_target - global_position
		diff.y = 0.0
		if diff.length() < 0.35:
			_has_tap_target = false
		else:
			move_vec = diff.normalized() * active_speed

	velocity.x = move_vec.x
	velocity.z = move_vec.z

	if is_submerged_zone:
		velocity.y = lerpf(velocity.y, vertical_swim_input * swim_speed, clampf(delta * 5.0, 0.0, 1.0))
	elif is_on_floor():
		if is_gliding:
			_set_gliding(false)
		velocity.y = maxf(velocity.y, 0.0)
	else:
		var in_thermal := _sample_thermal_lift()
		if in_thermal > 0.0 and vehicle_mode == "on_foot_glider":
			if not is_gliding:
				_set_gliding(true)
			velocity.y = lerpf(velocity.y, in_thermal, clampf(delta * 4.5, 0.0, 1.0))
		elif is_gliding:
			velocity.y = maxf(velocity.y - 6.0 * delta, -glide_sink_speed)
		else:
			velocity.y -= 18.0 * delta

	move_and_slide()

	var bank := 0.0
	if move_vec.length_squared() > 0.05:
		var target_yaw := atan2(-move_vec.x, -move_vec.z)
		var yaw_diff := angle_difference(rotation.y, target_yaw)
		bank = clampf(yaw_diff * 0.45, -0.35, 0.35)
		rotation.y = lerp_angle(rotation.y, target_yaw, turn_speed * delta)

	# Animate Reef Skiff wave bobbing & Dive-Pod gentle buoyancy
	if _skiff_vessel != null and _skiff_vessel.visible:
		_skiff_vessel.position.y = -0.75 + sin(_bob_time * 2.2) * 0.08
		_skiff_vessel.rotation.z = lerpf(_skiff_vessel.rotation.z, bank * 0.6 + sin(_bob_time * 1.5) * 0.04, clampf(delta * 5.0, 0.0, 1.0))
	if _dive_pod_vessel != null and _dive_pod_vessel.visible:
		_dive_pod_vessel.position.y = sin(_bob_time * 1.8) * 0.12

	# Smoothly unfold/fold Solar-Glider Wings and animate Courier character rig
	var target_unfold := 1.0 if is_gliding else 0.0
	_wing_unfold = lerpf(_wing_unfold, target_unfold, clampf(delta * 8.5, 0.0, 1.0))
	if _wings_root != null:
		_wings_root.visible = _wing_unfold > 0.04
		var s := maxf(0.05, _wing_unfold)
		_wings_root.scale = Vector3(s, 0.6 + 0.4 * s, s)
		_wings_root.rotation.z = lerpf(_wings_root.rotation.z, bank, clampf(delta * 6.0, 0.0, 1.0))

	if _player_rig != null and _player_rig.visible:
		var flat_speed := Vector2(velocity.x, velocity.z).length()
		var walk_r := 0.0 if vehicle_mode == "reef_skiff" else (flat_speed / maxf(move_speed, 1.0))
		_player_rig.set_motion_state(walk_r, is_gliding, bank)


func _sample_thermal_lift() -> float:
	for th in _thermal_columns:
		var org: Vector3 = th["origin"]
		var dx := global_position.x - org.x
		var dz := global_position.z - org.z
		var dist_sq := dx * dx + dz * dz
		var rad := float(th["radius"])
		if dist_sq <= rad * rad and global_position.y >= org.y - 2.0 and global_position.y <= float(th["top_y"]):
			var tid := str(th["id"])
			if _active_thermal_id != tid:
				_active_thermal_id = tid
				thermal_entered.emit(tid)
			return float(th["lift_speed"]) * thermal_lift_multiplier
	_active_thermal_id = ""
	return 0.0
