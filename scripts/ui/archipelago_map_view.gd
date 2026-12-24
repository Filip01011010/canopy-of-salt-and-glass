class_name ArchipelagoMapView
extends Control
## Interactive 2D Archipelago Map rendering all 8 regions & 38 zones of the Pelagic Crown.
##
## Features:
## - Deterministic region cluster coordinates for all 38 canonical zones
## - Live Public Transit lines (glowing teal when operating, red-amber when disrupted)
## - Pulsing player beacon & pulsing rings on zones affected by active World Mutations
## - Tap / click any zone node to inspect elevation, faction, and one-tap travel!

signal zone_travel_selected(location_id: String)

const REGION_CENTERS := {
	"inner_canopy": Vector2(0.50, 0.50),
	"sky_weave_atoll": Vector2(0.52, 0.17),
	"echo_sound_reaches": Vector2(0.18, 0.42),
	"verdant_drift_shoals": Vector2(0.22, 0.72),
	"outer_glass_atoll": Vector2(0.82, 0.28),
	"drowned_transit_spine": Vector2(0.50, 0.78),
	"halite_caldera": Vector2(0.84, 0.70),
	"abyssal_pelagia": Vector2(0.50, 0.92),
}

const REGION_COLORS := {
	"inner_canopy": Color(0.26, 0.88, 0.62, 1.0),
	"sky_weave_atoll": Color(0.98, 0.80, 0.30, 1.0),
	"echo_sound_reaches": Color(0.36, 0.90, 0.92, 1.0),
	"verdant_drift_shoals": Color(0.46, 0.86, 0.42, 1.0),
	"outer_glass_atoll": Color(0.76, 0.92, 0.98, 1.0),
	"drowned_transit_spine": Color(0.34, 0.64, 0.94, 1.0),
	"halite_caldera": Color(0.98, 0.56, 0.28, 1.0),
	"abyssal_pelagia": Color(0.58, 0.48, 0.98, 1.0),
}

var _locations: Dictionary = {}
var _transit_routes: Array = []
var _world_vars: Dictionary = {}
var _current_location_id: String = "mangrove_terrace"
var _selected_location_id: String = "mangrove_terrace"
var _mutated_locations: Dictionary = {}
var _node_positions: Dictionary = {}  # location_id -> normalized Vector2(0..1, 0..1)
var _pulse_time: float = 0.0
var _director: ReactiveWorldDirector = null

var _info_label: Label
var _travel_btn: Button


func _ready() -> void:
	custom_minimum_size = Vector2(440, 340)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_footer()


func _build_footer() -> void:
	var bar := HBoxContainer.new()
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -40.0
	bar.offset_left = 6.0
	bar.offset_right = -6.0
	bar.offset_bottom = -4.0
	bar.add_theme_constant_override(&"separation", 8)
	add_child(bar)

	_info_label = Label.new()
	_info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_label.text = "Tap any archipelago zone to chart a course"
	bar.add_child(_info_label)

	_travel_btn = Button.new()
	_travel_btn.text = "Travel"
	_travel_btn.pressed.connect(func():
		if not _selected_location_id.is_empty():
			zone_travel_selected.emit(_selected_location_id)
	)
	bar.add_child(_travel_btn)


func configure_map(
	locations_by_id: Dictionary,
	transit_routes: Array,
	current_loc_id: String,
	world_vars: Dictionary,
	active_mutations: Array,
	director: ReactiveWorldDirector
) -> void:
	_locations = locations_by_id
	_transit_routes = transit_routes
	_current_location_id = current_loc_id
	_selected_location_id = current_loc_id
	_world_vars = world_vars
	_director = director

	_mutated_locations.clear()
	for m in active_mutations:
		if typeof(m) == TYPE_DICTIONARY:
			for lid in m.get("affected_locations", []):
				_mutated_locations[str(lid)] = true

	_compute_node_layout()
	_refresh_footer()
	queue_redraw()


func get_plotted_zone_count() -> int:
	return _node_positions.size()


func _compute_node_layout() -> void:
	_node_positions.clear()
	var grouped: Dictionary = {}
	for lid in _locations.keys():
		var loc: Dictionary = _locations[lid]
		var reg := str(loc.get("region_id", "inner_canopy"))
		if not grouped.has(reg):
			grouped[reg] = []
		grouped[reg].append(str(lid))

	for reg in grouped.keys():
		var ids: Array = grouped[reg]
		ids.sort()
		var center: Vector2 = REGION_CENTERS.get(reg, Vector2(0.5, 0.5))
		var count := ids.size()
		for i in range(count):
			if count == 1:
				_node_positions[ids[i]] = center
			else:
				var ang := (float(i) / float(count)) * TAU - PI * 0.5
				var rad_x := 0.085 if count <= 5 else 0.115
				var rad_y := 0.060 if count <= 5 else 0.075
				var p := center + Vector2(cos(ang) * rad_x, sin(ang) * rad_y)
				p.x = clampf(p.x, 0.06, 0.94)
				p.y = clampf(p.y, 0.06, 0.84)
				_node_positions[ids[i]] = p


func _process(delta: float) -> void:
	if visible:
		_pulse_time += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var map_size := Vector2(size.x, maxf(size.y - 44.0, 120.0))
		var click_pos: Vector2 = event.position
		var best_id := ""
		var best_dist := 22.0
		for lid in _node_positions.keys():
			var norm: Vector2 = _node_positions[lid]
			var px := Vector2(norm.x * map_size.x, norm.y * map_size.y)
			var d := px.distance_to(click_pos)
			if d < best_dist:
				best_dist = d
				best_id = str(lid)
		if not best_id.is_empty():
			_selected_location_id = best_id
			_refresh_footer()
			queue_redraw()


func _refresh_footer() -> void:
	if _info_label == null:
		return
	var loc: Dictionary = _locations.get(_selected_location_id, {})
	var lname := str(loc.get("name", _selected_location_id))
	var elev := int(loc.get("elevation_m", 0))
	var mut_tag := " [MUTATED]" if _mutated_locations.has(_selected_location_id) else ""
	_info_label.text = "%s (%+dm)%s" % [lname, elev, mut_tag]
	if _travel_btn != null:
		_travel_btn.disabled = (_selected_location_id == _current_location_id)


func _draw() -> void:
	var map_h := maxf(size.y - 44.0, 120.0)
	var map_rect := Rect2(Vector2.ZERO, Vector2(size.x, map_h))
	draw_rect(map_rect, Color(0.03, 0.16, 0.24, 0.94), true)
	draw_rect(map_rect, Color(0.32, 0.82, 0.80, 0.55), false, 2.0)

	# 1. Draw Public Transit Routes (active teal vs disrupted crimson)
	for route in _transit_routes:
		if typeof(route) != TYPE_DICTIONARY:
			continue
		var stops: Array = route.get("stops", [])
		var disrupt_expr := str(route.get("disruption_condition", ""))
		var disrupted := false
		if _director != null and not disrupt_expr.is_empty():
			disrupted = _director.evaluate_condition(disrupt_expr, _world_vars)
		var line_col := Color(0.96, 0.34, 0.36, 0.65) if disrupted else Color(0.28, 0.96, 0.84, 0.52)
		for i in range(stops.size() - 1):
			var a := str(stops[i])
			var b := str(stops[i + 1])
			if _node_positions.has(a) and _node_positions.has(b):
				var pa: Vector2 = _node_positions[a] * Vector2(size.x, map_h)
				var pb: Vector2 = _node_positions[b] * Vector2(size.x, map_h)
				draw_line(pa, pb, line_col, 2.2, true)

	# 2. Draw all 38 Archipelago Zone Nodes
	var pulse := 0.5 + 0.5 * sin(_pulse_time * 4.0)
	for lid in _node_positions.keys():
		var loc: Dictionary = _locations.get(lid, {})
		var reg := str(loc.get("region_id", "inner_canopy"))
		var col: Color = REGION_COLORS.get(reg, Color(0.8, 0.95, 0.9, 1.0))
		var p: Vector2 = _node_positions[lid] * Vector2(size.x, map_h)

		if _mutated_locations.has(lid):
			draw_arc(p, 9.0 + pulse * 4.0, 0.0, TAU, 16, Color(0.95, 0.45, 1.0, 0.75), 1.8, true)

		var radius := 6.5 if lid == _selected_location_id else 4.8
		draw_circle(p, radius, col)

		if lid == _current_location_id:
			draw_arc(p, 10.0 + pulse * 3.0, 0.0, TAU, 20, Color(1.0, 0.96, 0.45, 0.95), 2.4, true)
		elif lid == _selected_location_id:
			draw_arc(p, 9.5, 0.0, TAU, 18, Color(1.0, 1.0, 1.0, 0.9), 2.0, true)
