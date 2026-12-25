class_name NpcRelationGraphView
extends Control
## Interactive 2D Visual NPC Social Relations & 2-Hop Rumor Ripple Web.
##
## Plots key interconnected NPCs across the 6 Pelagic Crown factions:
## - Node colors match live Posture Tier (Gold Confidant -> Emerald Trusted -> White Cordial -> Amber Wary -> Crimson Estranged)
## - Public social edges (`mentor`, `sibling`, `rival`, `faction_peer`, `owes_debt`, `distrusts`) are always visible
## - Secret `hidden: true` edges (`secret_ally`) unlock visually ONLY when their Plot Twist has fired!
## - Tapping any NPC node shows their live social stats, direct relations, and 2-hop Rumor Ripple impact!

const EDGE_COLORS := {
	"mentor": Color(0.45, 0.96, 0.72, 0.75),
	"sibling": Color(0.55, 0.84, 1.0, 0.80),
	"faction_peer": Color(0.72, 0.88, 0.84, 0.55),
	"owes_debt": Color(0.98, 0.86, 0.44, 0.75),
	"rival": Color(0.98, 0.56, 0.28, 0.80),
	"distrusts": Color(0.96, 0.36, 0.42, 0.80),
	"secret_ally": Color(0.92, 0.48, 1.0, 0.92),
}

var _nodes: Array[String] = []
var _node_pos: Dictionary = {}  # npc_id -> normalized Vector2
var _relations: Array = []
var _live_npc_stats: Dictionary = {}
var _revealed_twists: Array = []
var _director: ReactiveWorldDirector = null
var _reveal_ripple_weights: bool = false
var _selected_npc_id: String = "elder_sable"
var _detail_label: Label


func _ready() -> void:
	custom_minimum_size = Vector2(440, 340)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_detail_label = Label.new()
	_detail_label.anchor_left = 0.0
	_detail_label.anchor_right = 1.0
	_detail_label.anchor_top = 1.0
	_detail_label.anchor_bottom = 1.0
	_detail_label.offset_top = -54.0
	_detail_label.offset_left = 6.0
	_detail_label.offset_right = -6.0
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_detail_label)


func configure_graph(
	cartridge: Dictionary,
	live_npc_stats: Dictionary,
	revealed_twists: Array,
	director: ReactiveWorldDirector,
	reveal_ripple_weights: bool = false
) -> void:
	_live_npc_stats = live_npc_stats
	_revealed_twists = revealed_twists
	_director = director
	_reveal_ripple_weights = reveal_ripple_weights

	var social: Dictionary = cartridge.get("social", {})
	var all_rels: Array = social.get("relations", [])
	var twists_by_pair: Dictionary = {}
	for tw in cartridge.get("plot_twists", []):
		if typeof(tw) == TYPE_DICTIONARY:
			var key := "%s->%s" % [str(tw.get("secret_from_npc", "")), str(tw.get("secret_to_npc", ""))]
			twists_by_pair[key] = str(tw.get("id", ""))

	# Collect visible relations (plus revealed hidden twist relations!)
	_relations.clear()
	var degree: Dictionary = {}
	for r in all_rels:
		if typeof(r) != TYPE_DICTIONARY:
			continue
		var fn := str(r.get("from_npc", ""))
		var tn := str(r.get("to_npc", ""))
		var is_hidden := bool(r.get("hidden", false))
		if is_hidden:
			var pair_key := "%s->%s" % [fn, tn]
			var tw_id := str(twists_by_pair.get(pair_key, ""))
			if tw_id.is_empty() or not (tw_id in _revealed_twists):
				continue
		_relations.append(r)
		degree[fn] = int(degree.get(fn, 0)) + 1
		degree[tn] = int(degree.get(tn, 0)) + 1

	# Plot top 20 most-connected core cast members cleanly in a double-ring constellation
	var ranked: Array[String] = []
	for nid in degree.keys():
		ranked.append(str(nid))
	ranked.sort_custom(func(a: String, b: String) -> bool: return int(degree.get(a, 0)) > int(degree.get(b, 0)))
	_nodes = ranked.slice(0, mini(20, ranked.size()))
	if not ("elder_sable" in _nodes) and not _nodes.is_empty():
		_nodes[0] = "elder_sable"
	# Guarantee endpoints of any revealed hidden plot-twist edges are visible on the web
	for r in _relations:
		if bool(r.get("hidden", false)):
			var fn := str(r.get("from_npc", ""))
			var tn := str(r.get("to_npc", ""))
			if not fn.is_empty() and not (fn in _nodes):
				_nodes.append(fn)
			if not tn.is_empty() and not (tn in _nodes):
				_nodes.append(tn)

	_node_pos.clear()
	var inner_n := mini(8, _nodes.size())
	var outer_n := maxi(0, _nodes.size() - inner_n)
	for i in range(inner_n):
		var a := (float(i) / float(inner_n)) * TAU - PI * 0.5
		_node_pos[_nodes[i]] = Vector2(0.50 + cos(a) * 0.21, 0.44 + sin(a) * 0.21)
	for j in range(outer_n):
		var a := (float(j) / float(outer_n)) * TAU - PI * 0.35
		_node_pos[_nodes[inner_n + j]] = Vector2(0.50 + cos(a) * 0.40, 0.44 + sin(a) * 0.36)

	if not _node_pos.has(_selected_npc_id) and not _nodes.is_empty():
		_selected_npc_id = _nodes[0]
	_refresh_detail()
	queue_redraw()


func get_visible_edge_count() -> int:
	var c := 0
	for r in _relations:
		if _node_pos.has(str(r.get("from_npc", ""))) and _node_pos.has(str(r.get("to_npc", ""))):
			c += 1
	return c


func has_visible_edge(from_npc: String, to_npc: String) -> bool:
	for r in _relations:
		var fn := str(r.get("from_npc", ""))
		var tn := str(r.get("to_npc", ""))
		if (fn == from_npc and tn == to_npc) or (fn == to_npc and tn == from_npc):
			if _node_pos.has(fn) and _node_pos.has(tn):
				return true
	return false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var graph_h := maxf(size.y - 58.0, 120.0)
		var best_id := ""
		var best_d := 22.0
		for nid in _node_pos.keys():
			var px: Vector2 = _node_pos[nid] * Vector2(size.x, graph_h)
			var d := px.distance_to(event.position)
			if d < best_d:
				best_d = d
				best_id = str(nid)
		if not best_id.is_empty():
			_selected_npc_id = best_id
			_refresh_detail()
			queue_redraw()


func _refresh_detail() -> void:
	if _detail_label == null or _director == null:
		return
	var npc: Dictionary = _director.npcs_by_id.get(_selected_npc_id, {})
	var stats: Dictionary = _live_npc_stats.get(_selected_npc_id, npc.get("initial_stats", {}))
	var posture := _director.get_npc_posture(_selected_npc_id, stats)
	var tier := str(posture.get("tier_id", "posture_cordial")).replace("posture_", "").replace("_", " ").capitalize()

	var links: Array[String] = []
	for r in _relations:
		var fn := str(r.get("from_npc", ""))
		var tn := str(r.get("to_npc", ""))
		if fn == _selected_npc_id or tn == _selected_npc_id:
			var other := tn if fn == _selected_npc_id else fn
			var oname := str(_director.npcs_by_id.get(other, {}).get("name", other))
			var wt := (" (w=%.2f)" % float(r.get("ripple_weight", 0.5))) if _reveal_ripple_weights else ""
			links.append("%s [%s%s]" % [oname, str(r.get("kind", "")), wt])

	_detail_label.text = "%s [%s] — 2-Hop Ripple Links: %s" % [
		str(npc.get("name", _selected_npc_id)),
		tier,
		", ".join(links.slice(0, 4)) if not links.is_empty() else "Independent",
	]


func _draw() -> void:
	var graph_h := maxf(size.y - 58.0, 120.0)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, graph_h)), Color(0.04, 0.12, 0.20, 0.94), true)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, graph_h)), Color(0.45, 0.85, 0.80, 0.45), false, 2.0)

	# 1. Draw Social Edges
	for r in _relations:
		var fn := str(r.get("from_npc", ""))
		var tn := str(r.get("to_npc", ""))
		if not _node_pos.has(fn) or not _node_pos.has(tn):
			continue
		var pa: Vector2 = _node_pos[fn] * Vector2(size.x, graph_h)
		var pb: Vector2 = _node_pos[tn] * Vector2(size.x, graph_h)
		var kind := str(r.get("kind", "faction_peer"))
		var col: Color = EDGE_COLORS.get(kind, Color(0.7, 0.85, 0.85, 0.5))
		var width := 2.8 if (fn == _selected_npc_id or tn == _selected_npc_id or kind == "secret_ally") else 1.4
		draw_line(pa, pb, col, width, true)

	# 2. Draw NPC Nodes colored by Live Posture Tier
	for nid in _nodes:
		var p: Vector2 = _node_pos[nid] * Vector2(size.x, graph_h)
		var col := Color(0.95, 0.99, 0.96, 1.0)
		if _director != null:
			var stats: Dictionary = _live_npc_stats.get(nid, _director.npcs_by_id.get(nid, {}).get("initial_stats", {}))
			var posture := _director.get_npc_posture(nid, stats)
			col = _director.get_posture_color(str(posture.get("tier_id", "posture_cordial")))
		var rad := 8.0 if nid == _selected_npc_id else 5.8
		draw_circle(p, rad, col)
		if nid == _selected_npc_id:
			draw_arc(p, 11.5, 0.0, TAU, 18, Color(1.0, 1.0, 1.0, 0.92), 2.0, true)
