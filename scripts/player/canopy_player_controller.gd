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

@export var jump_velocity: float = 8.4
@export var glide_speed: float = 11.5
@export var glide_sink_speed: float = 2.2
@export var swim_speed: float = 7.0

var is_gliding: bool = false
var is_submerged_zone: bool = false
var vertical_swim_input: float = 0.0
var camera_yaw_offset: float = 0.0

var _thermal_columns: Array[Dictionary] = []
var _wings_root: Node3D
var _active_thermal_id: String = ""


func _ready() -> void:
	_build_solar_glider_wings()


func _build_solar_glider_wings() -> void:
	_wings_root = Node3D.new()
	_wings_root.name = "SolarGliderWings"
	_wings_root.position = Vector3(0.0, 0.45, 0.2)
	_wings_root.visible = false
	add_child(_wings_root)

	var wing_mat := StandardMaterial3D.new()
	wing_mat.albedo_color = Color(0.98, 0.78, 0.28, 0.92)
	wing_mat.emission_enabled = true
	wing_mat.emission = Color(0.85, 0.62, 0.16, 1.0)
	wing_mat.emission_energy_multiplier = 0.45
	wing_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for side in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.9, 0.08, 0.85)
		wing.mesh = box
		wing.material_override = wing_mat
		wing.position = Vector3(side * 1.15, 0.0, 0.0)
		wing.rotation_degrees = Vector3(0.0, -side * 12.0, side * 8.0)
		_wings_root.add_child(wing)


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
	if enabled and is_gliding:
		_set_gliding(false)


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
	if is_on_floor():
		velocity.y = jump_velocity
		_set_gliding(false)
	else:
		_set_gliding(not is_gliding)


func _set_gliding(enabled: bool) -> void:
	if is_gliding == enabled:
		return
	is_gliding = enabled
	if _wings_root != null:
		_wings_root.visible = is_gliding
	glide_state_changed.emit(is_gliding)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		trigger_jump_or_glide()
		return
	super._unhandled_input(event)


func _physics_process(delta: float) -> void:
	var input_dir := _joystick_input
	if input_dir.length_squared() < 0.01:
		input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	# Rotate movement vector relative to camera yaw offset
	var active_speed := glide_speed if is_gliding else (swim_speed if is_submerged_zone else move_speed)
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
		if in_thermal > 0.0:
			if not is_gliding:
				_set_gliding(true)
			velocity.y = lerpf(velocity.y, in_thermal, clampf(delta * 4.5, 0.0, 1.0))
		elif is_gliding:
			velocity.y = maxf(velocity.y - 6.0 * delta, -glide_sink_speed)
		else:
			velocity.y -= 18.0 * delta

	move_and_slide()

	if move_vec.length_squared() > 0.05:
		var target_yaw := atan2(-move_vec.x, -move_vec.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, turn_speed * delta)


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
			return float(th["lift_speed"])
	_active_thermal_id = ""
	return 0.0
