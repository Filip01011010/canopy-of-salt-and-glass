class_name CanopyCompassMinimap
extends Control
## Compact Corner Pelagic Compass & Proximity Radar HUD Widget for Canopy of Salt & Glass.
##
## Plots live 3D interactables (`canopy_interactables`) and active Sky-Ring / Dive-Salvage
## trial gates (`trial_checkpoints`) relative to the player's position and camera yaw,
## and emits `nearest_interactable_changed` whenever the player enters or leaves the
## 5.0m tactile interaction radius of an in-world NPC, chime, buoy, kelp bed, or portal.

signal nearest_interactable_changed(interactable: CanopyInteractable)

const RADAR_RANGE_M := 36.0
const INTERACT_RADIUS_M := 5.0

var _player: CanopyPlayerController = null
var _blips: Array[Dictionary] = []
var nearest_interactable: CanopyInteractable = null
var _north_label: Label


func _ready() -> void:
	custom_minimum_size = Vector2(124, 124)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_north_label = Label.new()
	_north_label.text = "N"
	_north_label.add_theme_font_size_override("font_size", 12)
	_north_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 0.95))
	add_child(_north_label)


func bind_player(player_ctrl: CanopyPlayerController) -> void:
	_player = player_ctrl
	scan_surroundings()


func get_tracked_blip_count() -> int:
	return _blips.size()


func scan_surroundings() -> void:
	_blips.clear()
	if _player == null or not is_instance_valid(_player) or not is_inside_tree():
		return

	var ppos := _player.global_position
	var cam_yaw := _player.camera_yaw_offset
	var best_item: CanopyInteractable = null
	var best_dist := INTERACT_RADIUS_M

	for node in get_tree().get_nodes_in_group(&"canopy_interactables"):
		if not (node is CanopyInteractable):
			continue
		var item := node as CanopyInteractable
		if not item.is_visible_in_tree():
			continue
		var diff := item.global_position - ppos
		var horiz := Vector2(diff.x, diff.z)
		var dist := horiz.length()
		if dist <= RADAR_RANGE_M:
			var rot := horiz.rotated(-cam_yaw)
			_blips.append({
				"rel": rot / RADAR_RANGE_M,
				"kind": item.interaction_kind,
			})
		if dist < best_dist:
			best_dist = dist
			best_item = item

	for tnode in get_tree().get_nodes_in_group(&"trial_checkpoints"):
		if not (tnode is Node3D):
			continue
		var n3 := tnode as Node3D
		if not n3.is_visible_in_tree():
			continue
		var diff := n3.global_position - ppos
		var horiz := Vector2(diff.x, diff.z)
		if horiz.length() <= RADAR_RANGE_M * 1.35:
			var clamped := horiz.limit_length(RADAR_RANGE_M)
			_blips.append({
				"rel": clamped.rotated(-cam_yaw) / RADAR_RANGE_M,
				"kind": "trial_gate",
			})

	if best_item != nearest_interactable:
		nearest_interactable = best_item
		nearest_interactable_changed.emit(nearest_interactable)

	if _north_label != null:
		var center := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		var n_vec := Vector2(0.0, -1.0).rotated(-cam_yaw)
		_north_label.position = center + n_vec * r - Vector2(5.0, 8.0)

	queue_redraw()


func _process(_delta: float) -> void:
	scan_surroundings()


func _draw() -> void:
	var center := size * 0.5
	var rad := minf(size.x, size.y) * 0.46
	if rad < 8.0:
		return

	# Translucent sea-glass radar disc + subtle cardinal rings
	draw_circle(center, rad, Color(0.03, 0.14, 0.21, 0.78))
	draw_arc(center, rad, 0.0, TAU, 36, Color(0.45, 0.92, 0.86, 0.80), 2.0, true)
	draw_arc(center, rad * 0.52, 0.0, TAU, 24, Color(0.45, 0.85, 0.82, 0.30), 1.0, true)

	# Nearby blips
	for b in _blips:
		var rel: Vector2 = b["rel"]
		var pt := center + rel * (rad - 7.0)
		var kind := str(b["kind"])
		var col := Color(0.82, 0.96, 0.94, 0.92)
		var sz := 3.4
		match kind:
			"npc", "whale_hatch":
				col = Color(0.38, 0.98, 0.72, 0.95)
				sz = 4.0
			"chime", "zone_portal", "trial_gate":
				col = Color(1.0, 0.84, 0.28, 0.98)
				sz = 4.4
			"lore_clue":
				col = Color(0.32, 0.92, 1.0, 0.95)
				sz = 3.6
			"encounter":
				col = Color(0.88, 0.42, 1.0, 0.95)
				sz = 4.0
		draw_circle(pt, sz, col)

	# Center player chevron pointing forward (-Z)
	var tri := PackedVector2Array([
		center + Vector2(0.0, -6.0),
		center + Vector2(-4.5, 4.5),
		center + Vector2(4.5, 4.5),
	])
	draw_colored_polygon(tri, Color(1.0, 1.0, 1.0, 0.96))
