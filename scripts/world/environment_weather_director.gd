class_name EnvironmentWeatherDirector
extends Node3D
## Dynamic Player-Action-Reactive Weather & Atmosphere Director for Canopy of Salt & Glass.
##
## Computes live weather states from `(region_id, time_slot, live_world_vars)`:
## - `violet_spore_mist`   : When `kelp_blight_active == true`
## - `bioluminescent_calm` : When `reef_health >= 70` during twilight/deep_night
## - `salt_haze_squall`    : When `syndicate_pressure >= 70` in outer/caldera zones
## - `monsoon_rain`        : When `reef_health <= 45` or coastal zenith storms
## - `golden_trade_wind`   : High-altitude Sky-Weave Atoll or sunrise gusts
## - `clear_sunlight`      : Serene solarpunk turquoise daylight
##
## Drives 3D falling rain/mote particles, `WorldEnvironment` fog/sky/ambient tint,
## and `WaterPlane` `wave_height` & `wave_speed` shader parameters live!

signal weather_changed(weather_id: String, weather_label: String)

var current_weather_id: String = "clear_sunlight"
var current_weather_label: String = "Clear Solarpunk Sunlight"

var _particles_root: Node3D
var _motes: Array[MeshInstance3D] = []
var _mote_mat: StandardMaterial3D
var _time: float = 0.0
var _fall_speed: float = 0.8
var _drift_speed: float = 1.6


func _ready() -> void:
	_build_weather_motes()


func _build_weather_motes() -> void:
	_particles_root = Node3D.new()
	_particles_root.name = "DynamicWeatherMotes"
	add_child(_particles_root)

	_mote_mat = StandardMaterial3D.new()
	_mote_mat.albedo_color = Color(0.95, 0.98, 0.82, 0.65)
	_mote_mat.emission_enabled = true
	_mote_mat.emission = Color(0.95, 0.92, 0.68, 1.0)
	_mote_mat.emission_energy_multiplier = 0.9
	_mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var mote_mesh := BoxMesh.new()
	mote_mesh.size = Vector3(0.08, 0.28, 0.08)

	for i in range(28):
		var mi := MeshInstance3D.new()
		mi.mesh = mote_mesh
		mi.material_override = _mote_mat
		var ang := float(i) * 2.39996
		var rad := 3.5 + fmod(float(i) * 2.1, 14.0)
		mi.position = Vector3(cos(ang) * rad, fmod(float(i) * 1.3, 12.0), sin(ang) * rad)
		_particles_root.add_child(mi)
		_motes.append(mi)


func update_weather(
	region_id: String,
	time_slot: String,
	world_vars: Dictionary,
	world_env: WorldEnvironment,
	water_plane: MeshInstance3D,
	anchor_pos: Vector3
) -> String:
	var blight := bool(world_vars.get("kelp_blight_active", false))
	var reef_hp := int(world_vars.get("reef_health", 65))
	var synd := int(world_vars.get("syndicate_pressure", 60))

	var next_id := "clear_sunlight"
	var next_label := "Clear Solarpunk Sunlight"
	var fog_col := Color(0.55, 0.88, 0.92, 1.0)
	var fog_density := 0.004
	var wave_h := 0.14
	var wave_spd := 0.85
	var mote_col := Color(1.0, 0.96, 0.72, 0.55)
	var mote_scale := Vector3(1.0, 0.5, 1.0)
	_fall_speed = 0.3
	_drift_speed = 1.4

	if blight:
		next_id = "violet_spore_mist"
		next_label = "Violet Blight Spore Mist"
		fog_col = Color(0.46, 0.24, 0.62, 1.0)
		fog_density = 0.015
		wave_h = 0.18
		wave_spd = 1.05
		mote_col = Color(0.84, 0.34, 1.0, 0.82)
		mote_scale = Vector3(1.4, 0.7, 1.4)
		_fall_speed = -0.55
		_drift_speed = 2.2
	elif reef_hp <= 45:
		next_id = "monsoon_rain"
		next_label = "Monsoon Canopy Squall"
		fog_col = Color(0.32, 0.44, 0.52, 1.0)
		fog_density = 0.014
		wave_h = 0.28
		wave_spd = 1.45
		mote_col = Color(0.70, 0.88, 0.98, 0.78)
		mote_scale = Vector3(0.45, 3.8, 0.45)
		_fall_speed = 9.5
		_drift_speed = 2.6
	elif synd >= 70 and region_id in ["halite_caldera", "drowned_transit_spine", "outer_glass_atoll"]:
		next_id = "salt_haze_squall"
		next_label = "Halite Salt-Haze Squall"
		fog_col = Color(0.76, 0.62, 0.42, 1.0)
		fog_density = 0.013
		wave_h = 0.24
		wave_spd = 1.35
		mote_col = Color(0.98, 0.76, 0.44, 0.72)
		mote_scale = Vector3(1.2, 0.6, 1.2)
		_fall_speed = 0.8
		_drift_speed = 4.2
	elif reef_hp >= 70 and time_slot in ["twilight_glow", "deep_night"]:
		next_id = "bioluminescent_calm"
		next_label = "Bioluminescent Canopy Calm"
		fog_col = Color(0.12, 0.36, 0.44, 1.0)
		fog_density = 0.007
		wave_h = 0.10
		wave_spd = 0.65
		mote_col = Color(0.32, 1.0, 0.82, 0.88)
		mote_scale = Vector3(1.3, 0.65, 1.3)
		_fall_speed = -0.45
		_drift_speed = 1.1
	elif region_id == "sky_weave_atoll" or time_slot == "sun_rise":
		next_id = "golden_trade_wind"
		next_label = "Golden Trade Wind"
		fog_col = Color(0.88, 0.82, 0.64, 1.0)
		fog_density = 0.005
		wave_h = 0.16
		wave_spd = 1.0
		mote_col = Color(1.0, 0.88, 0.46, 0.70)
		mote_scale = Vector3(1.6, 0.4, 0.5)
		_fall_speed = 0.2
		_drift_speed = 3.4

	if _particles_root != null:
		_particles_root.position = Vector3(anchor_pos.x, anchor_pos.y + 1.5, anchor_pos.z)
	if _mote_mat != null:
		_mote_mat.albedo_color = mote_col
		_mote_mat.emission = mote_col
	for m in _motes:
		if m != null:
			m.scale = mote_scale

	if world_env != null and world_env.environment != null:
		world_env.environment.fog_enabled = true
		world_env.environment.fog_light_color = fog_col
		world_env.environment.fog_density = fog_density

	if water_plane != null and water_plane.material_override is ShaderMaterial:
		var wmat := water_plane.material_override as ShaderMaterial
		wmat.set_shader_parameter(&"wave_height", wave_h)
		wmat.set_shader_parameter(&"wave_speed", wave_spd)

	if next_id != current_weather_id:
		current_weather_id = next_id
		current_weather_label = next_label
		weather_changed.emit(current_weather_id, current_weather_label)
	return current_weather_id


func _process(delta: float) -> void:
	_time += delta
	for i in range(_motes.size()):
		var m := _motes[i]
		if m == null:
			continue
		m.position.y -= _fall_speed * delta
		m.position.x += cos(_time * 0.8 + float(i)) * _drift_speed * delta
		if m.position.y < -1.5:
			m.position.y = 11.5
		elif m.position.y > 12.0:
			m.position.y = 0.0
		if absf(m.position.x) > 16.0:
			m.position.x = -signf(m.position.x) * 14.0
