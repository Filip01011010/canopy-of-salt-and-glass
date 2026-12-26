class_name CanopyHUDController
extends Control
## Mobile-first Interactive HUD Overlay for Canopy of Salt & Glass.
## Provides touch-friendly drawers & controls for:
## - Branching NPC Dialogues (with Reactive Posture badges)
## - Active Storylets, Status Quests & Surprise Events
## - Archipelago Travel & Reactive Public Transit Routes
## - Lore Codex, World Variables & Active World Mutations
## - Living Bio-Silicon Crafting & Vehicle Fleet Inspection
## - Non-Violent Solarpunk Encounter Pacification Modal
## - Touch Virtual Joystick + Jump/Solar-Glide Button

signal location_travel_requested(location_id: String, via_transit_route: Dictionary)
signal dialogue_requested(dialogue_id: String, npc_id: String)
signal dialogue_option_chosen(option_id: String, npc_id: String)
signal gift_offered(npc_id: String, item_id: String)
signal storylet_choice_selected(storylet_id: String, choice_id: String)
signal crafting_requested(item_id: String)
signal encounter_resolve_requested(enemy_id: String)
signal map_requested()
signal journal_requested(tab_id: String)
signal skills_drawer_requested()
signal skill_unlock_requested(skill_id: String)
signal equip_item_requested(item_id: String)
signal tool_action_requested(verb: String, item_id: String)
signal summit_epilogue_requested()
signal minigame_requested(kind: String)
signal skiff_toggle_requested()
signal pause_menu_requested()
signal jump_or_glide_pressed()
signal joystick_moved(vec: Vector2)
signal drawer_visibility_changed(is_open: bool)

var _action_scroll: ScrollContainer
var _tool_scroll: ScrollContainer
var _action_bar: HBoxContainer
var _tool_bar: HBoxContainer
var _events_button: Button
var _skills_button: Button
var _glide_button: Button
var _skiff_button: Button
var _drawer_panel: PanelContainer
var _drawer_title: Label
var _drawer_body: VBoxContainer
var _close_button: Button
var _joystick: TouchJoystickPad
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0
var compass_minimap: CanopyCompassMinimap = null
var _proximity_button: Button = null
var _active_proximity_target: CanopyInteractable = null
var last_map_view: ArchipelagoMapView = null
var last_relation_graph: NpcRelationGraphView = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_quick_action_bar()
	_build_tool_action_bar()
	_build_touch_controls()
	_build_compass_and_proximity_prompt()
	_build_drawer_panel()
	_build_toast_banner()
	_apply_mobile_safe_area()


func _build_compass_and_proximity_prompt() -> void:
	compass_minimap = CanopyCompassMinimap.new()
	compass_minimap.name = "CanopyCompassMinimap"
	compass_minimap.anchor_left = 1.0
	compass_minimap.anchor_right = 1.0
	compass_minimap.anchor_top = 0.0
	compass_minimap.anchor_bottom = 0.0
	compass_minimap.offset_left = -142.0
	compass_minimap.offset_top = 350.0
	compass_minimap.offset_right = -18.0
	compass_minimap.offset_bottom = 474.0
	compass_minimap.nearest_interactable_changed.connect(_on_nearest_interactable_changed)
	add_child(compass_minimap)

	_proximity_button = Button.new()
	_proximity_button.name = "ProximityInteractButton"
	_proximity_button.anchor_left = 0.5
	_proximity_button.anchor_right = 0.5
	_proximity_button.anchor_top = 1.0
	_proximity_button.anchor_bottom = 1.0
	_proximity_button.offset_left = -170.0
	_proximity_button.offset_right = 170.0
	_proximity_button.offset_top = -214.0
	_proximity_button.offset_bottom = -170.0
	_proximity_button.visible = false
	_proximity_button.pressed.connect(trigger_proximity_interact)
	add_child(_proximity_button)


func bind_compass_player(player_ctrl: CanopyPlayerController) -> void:
	if compass_minimap != null:
		compass_minimap.bind_player(player_ctrl)


func _on_nearest_interactable_changed(item: CanopyInteractable) -> void:
	_active_proximity_target = item
	if _proximity_button == null:
		return
	var drawer_open := _drawer_panel != null and _drawer_panel.visible
	if item != null and is_instance_valid(item):
		_proximity_button.text = "[Tap / E] %s" % item.display_name
		_proximity_button.visible = not drawer_open
	else:
		_proximity_button.visible = false


func trigger_proximity_interact() -> bool:
	if _active_proximity_target != null and is_instance_valid(_active_proximity_target):
		_active_proximity_target.on_player_interact()
		return true
	return false


func is_proximity_prompt_visible() -> bool:
	return _proximity_button != null and _proximity_button.visible


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		if trigger_proximity_interact():
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false


func _apply_mobile_safe_area() -> void:
	var safe := DisplayServer.get_display_safe_area()
	if safe.position.x > 0:
		if _action_scroll != null:
			_action_scroll.offset_left = maxf(16.0, float(safe.position.x) + 8.0)
		if _tool_scroll != null:
			_tool_scroll.offset_left = maxf(16.0, float(safe.position.x) + 8.0)


func has_responsive_mobile_hud() -> bool:
	return _action_scroll != null and _tool_scroll != null and _action_bar != null and _tool_bar != null


func _build_toast_banner() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "ReactiveToastBanner"
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 0.0
	_toast_panel.anchor_bottom = 0.0
	_toast_panel.offset_left = -210.0
	_toast_panel.offset_right = 210.0
	_toast_panel.offset_top = 60.0
	_toast_panel.offset_bottom = 98.0
	_toast_panel.visible = false
	var tstyle := StyleBoxFlat.new()
	tstyle.bg_color = Color(0.04, 0.16, 0.23, 0.92)
	tstyle.border_color = Color(0.95, 0.82, 0.36, 0.85)
	tstyle.set_border_width_all(1)
	tstyle.set_corner_radius_all(10)
	tstyle.set_content_margin_all(6)
	_toast_panel.add_theme_stylebox_override(&"panel", tstyle)
	add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_toast_label)


func show_toast(message: String, duration_sec: float = 3.5) -> void:
	if _toast_panel == null or _toast_label == null:
		return
	_toast_label.text = message
	_toast_panel.visible = true
	_toast_timer = duration_sec


func _build_tool_action_bar() -> void:
	_tool_scroll = ScrollContainer.new()
	_tool_scroll.name = "EquippedToolScroll"
	_tool_scroll.anchor_left = 0.0
	_tool_scroll.anchor_right = 1.0
	_tool_scroll.anchor_top = 1.0
	_tool_scroll.anchor_bottom = 1.0
	_tool_scroll.offset_left = 180.0
	_tool_scroll.offset_top = -164.0
	_tool_scroll.offset_right = -16.0
	_tool_scroll.offset_bottom = -118.0
	_tool_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tool_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(_tool_scroll)

	_tool_bar = HBoxContainer.new()
	_tool_bar.name = "EquippedToolActionBar"
	_tool_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tool_bar.alignment = BoxContainer.ALIGNMENT_END
	_tool_bar.add_theme_constant_override(&"separation", 6)
	_tool_scroll.add_child(_tool_bar)


func update_tool_action_strip(actions: Array[Dictionary]) -> void:
	if _tool_bar == null:
		return
	for c in _tool_bar.get_children():
		c.queue_free()
	var tune_btn := Button.new()
	tune_btn.custom_minimum_size = Vector2(0, 38)
	tune_btn.text = "Tune Chime"
	tune_btn.pressed.connect(func(): minigame_requested.emit("acoustic"))
	_tool_bar.add_child(tune_btn)

	var splice_btn := Button.new()
	splice_btn.custom_minimum_size = Vector2(0, 38)
	splice_btn.text = "Splice Coral"
	splice_btn.pressed.connect(func(): minigame_requested.emit("coral"))
	_tool_bar.add_child(splice_btn)

	for act in actions:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 38)
		btn.text = str(act.get("label", "Use Tool"))
		var verb := str(act.get("verb", ""))
		var iid := str(act.get("item_id", ""))
		btn.pressed.connect(func(): tool_action_requested.emit(verb, iid))
		_tool_bar.add_child(btn)


func update_skills_badge(level: int, available_pts: int) -> void:
	if _skills_button == null:
		return
	_skills_button.text = "Skills Lv.%d (+%d)" % [level, available_pts] if available_pts > 0 else "Skills Lv.%d" % level


func _build_quick_action_bar() -> void:
	_action_scroll = ScrollContainer.new()
	_action_scroll.name = "CanopyActionScroll"
	_action_scroll.anchor_top = 1.0
	_action_scroll.anchor_bottom = 1.0
	_action_scroll.anchor_left = 0.0
	_action_scroll.anchor_right = 1.0
	_action_scroll.offset_left = 16.0
	_action_scroll.offset_top = -114.0
	_action_scroll.offset_right = -16.0
	_action_scroll.offset_bottom = -64.0
	_action_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_action_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(_action_scroll)

	_action_bar = HBoxContainer.new()
	_action_bar.name = "CanopyActionBar"
	_action_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_bar.add_theme_constant_override(&"separation", 6)
	_action_scroll.add_child(_action_bar)

	var btn_menu := Button.new()
	btn_menu.custom_minimum_size = Vector2(0, 42)
	btn_menu.text = "Menu"
	btn_menu.pressed.connect(func(): pause_menu_requested.emit())
	_action_bar.add_child(btn_menu)

	var btn_map := Button.new()
	btn_map.custom_minimum_size = Vector2(0, 42)
	btn_map.text = "Map"
	btn_map.pressed.connect(func(): map_requested.emit())
	_action_bar.add_child(btn_map)

	var btn_travel := Button.new()
	btn_travel.custom_minimum_size = Vector2(0, 42)
	btn_travel.text = "Transit"
	btn_travel.pressed.connect(func(): location_travel_requested.emit("__OPEN_DRAWER__", {}))
	_action_bar.add_child(btn_travel)

	_events_button = Button.new()
	_events_button.custom_minimum_size = Vector2(0, 42)
	_events_button.text = "Stories"
	_events_button.pressed.connect(func(): storylet_choice_selected.emit("__OPEN_DRAWER__", ""))
	_action_bar.add_child(_events_button)

	var btn_journal := Button.new()
	btn_journal.custom_minimum_size = Vector2(0, 42)
	btn_journal.text = "Chronicle"
	btn_journal.pressed.connect(func(): journal_requested.emit("quests"))
	_action_bar.add_child(btn_journal)

	_skills_button = Button.new()
	_skills_button.custom_minimum_size = Vector2(0, 42)
	_skills_button.text = "Skills Lv.1 (+1)"
	_skills_button.pressed.connect(func(): skills_drawer_requested.emit())
	_action_bar.add_child(_skills_button)

	var btn_summit := Button.new()
	btn_summit.custom_minimum_size = Vector2(0, 42)
	btn_summit.text = "Summit"
	btn_summit.pressed.connect(func(): summit_epilogue_requested.emit())
	_action_bar.add_child(btn_summit)

	var btn_codex := Button.new()
	btn_codex.custom_minimum_size = Vector2(0, 42)
	btn_codex.text = "NPCs"
	btn_codex.pressed.connect(func(): dialogue_requested.emit("__OPEN_CODEX__", ""))
	_action_bar.add_child(btn_codex)

	var btn_craft := Button.new()
	btn_craft.custom_minimum_size = Vector2(0, 42)
	btn_craft.text = "Craft"
	btn_craft.pressed.connect(func(): crafting_requested.emit("__OPEN_DRAWER__"))
	_action_bar.add_child(btn_craft)

	_skiff_button = Button.new()
	_skiff_button.custom_minimum_size = Vector2(0, 42)
	_skiff_button.text = "Skiff"
	_skiff_button.pressed.connect(func(): skiff_toggle_requested.emit())
	_action_bar.add_child(_skiff_button)

	_glide_button = Button.new()
	_glide_button.custom_minimum_size = Vector2(0, 42)
	_glide_button.text = "Jump / Glide"
	_glide_button.pressed.connect(func(): jump_or_glide_pressed.emit())
	_action_bar.add_child(_glide_button)


func update_vehicle_badge(mode: String) -> void:
	if _skiff_button == null:
		return
	match mode:
		"reef_skiff":
			_skiff_button.text = "Dock Skiff"
		"dive_pod":
			_skiff_button.text = "Aegis Pod Active"
		_:
			_skiff_button.text = "Board Skiff"


func _build_touch_controls() -> void:
	_joystick = TouchJoystickPad.new()
	_joystick.name = "TouchJoystickPad"
	_joystick.anchor_left = 0.0
	_joystick.anchor_top = 1.0
	_joystick.anchor_right = 0.0
	_joystick.anchor_bottom = 1.0
	_joystick.offset_left = 22.0
	_joystick.offset_top = -270.0
	_joystick.offset_right = 162.0
	_joystick.offset_bottom = -130.0
	_joystick.joystick_changed.connect(func(v: Vector2): joystick_moved.emit(v))
	add_child(_joystick)


func _build_drawer_panel() -> void:
	_drawer_panel = PanelContainer.new()
	_drawer_panel.name = "CanopyDrawer"
	_drawer_panel.visible = false
	_drawer_panel.anchor_left = 0.0
	_drawer_panel.anchor_top = 0.0
	_drawer_panel.anchor_right = 0.0
	_drawer_panel.anchor_bottom = 1.0
	_drawer_panel.offset_left = 16.0
	_drawer_panel.offset_top = 60.0
	_drawer_panel.offset_right = 516.0
	_drawer_panel.offset_bottom = -172.0
	var dstyle := StyleBoxFlat.new()
	dstyle.bg_color = Color(0.04, 0.13, 0.20, 0.96)
	dstyle.border_color = Color(0.38, 0.90, 0.84, 0.82)
	dstyle.set_border_width_all(2)
	dstyle.set_corner_radius_all(10)
	dstyle.set_content_margin_all(12)
	_drawer_panel.add_theme_stylebox_override(&"panel", dstyle)
	add_child(_drawer_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override(&"separation", 8)
	_drawer_panel.add_child(outer)

	var header := HBoxContainer.new()
	outer.add_child(header)

	_drawer_title = Label.new()
	_drawer_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_drawer_title.text = "Canopy Panel"
	header.add_child(_drawer_title)

	_close_button = Button.new()
	_close_button.custom_minimum_size = Vector2(72, 36)
	_close_button.text = "Close"
	_close_button.pressed.connect(close_drawer)
	header.add_child(_close_button)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)

	_drawer_body = VBoxContainer.new()
	_drawer_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_body.add_theme_constant_override(&"separation", 8)
	scroll.add_child(_drawer_body)


func is_drawer_open() -> bool:
	return _drawer_panel != null and _drawer_panel.visible


func close_drawer() -> void:
	_drawer_panel.visible = false
	_clear_body()
	if _joystick != null:
		_joystick.visible = true
	if _proximity_button != null and _active_proximity_target != null and is_instance_valid(_active_proximity_target):
		_proximity_button.visible = true
	drawer_visibility_changed.emit(false)


func update_events_badge(count: int) -> void:
	if _events_button != null:
		_events_button.text = "Stories & Events (%d)" % count


func update_glide_badge(is_gliding: bool, is_submerged: bool) -> void:
	if _glide_button == null:
		return
	if is_submerged:
		_glide_button.text = "Surface / Swim Up"
	elif is_gliding:
		_glide_button.text = "Fold Solar Wings"
	else:
		_glide_button.text = "Jump / Solar Glide"


var _active_dialogue_npc_name: String = ""
var _active_dialogue_stats_lbl: Label = null
var _active_dialogue_preamble_lbl: Label = null


func show_dialogue_node(
	dlg_node: Dictionary,
	npc_id: String,
	npc_name: String,
	posture_label: String,
	live_stats: Dictionary = {},
	reactive_preamble: String = "",
	favorite_items: Array = [],
	player_inventory: Array = []
) -> void:
	_active_dialogue_npc_name = npc_name
	_open_drawer("%s [%s]" % [npc_name, posture_label])

	if not live_stats.is_empty():
		_active_dialogue_stats_lbl = Label.new()
		_active_dialogue_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_active_dialogue_stats_lbl.text = _format_social_axes(live_stats)
		_drawer_body.add_child(_active_dialogue_stats_lbl)
	else:
		_active_dialogue_stats_lbl = null

	if not reactive_preamble.is_empty():
		_active_dialogue_preamble_lbl = Label.new()
		_active_dialogue_preamble_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_active_dialogue_preamble_lbl.text = reactive_preamble
		_drawer_body.add_child(_active_dialogue_preamble_lbl)
	else:
		_active_dialogue_preamble_lbl = null

	var text_lbl := Label.new()
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_lbl.text = str(dlg_node.get("text", "..."))
	_drawer_body.add_child(text_lbl)

	# Social Reconciliation / Hospitality Gift button if carrying a cherished gift
	for fav in favorite_items:
		var fid := str(fav)
		if fid in player_inventory:
			var gbtn := Button.new()
			gbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			gbtn.text = "[Offer Cherished Gift: %s (+Trust/+Harmony/+Warmth)]" % fid
			gbtn.pressed.connect(func():
				gift_offered.emit(npc_id, fid)
			)
			_drawer_body.add_child(gbtn)
			break

	var options: Array = dlg_node.get("options", [])
	if options.is_empty():
		var done_btn := Button.new()
		done_btn.text = "End Conversation"
		done_btn.pressed.connect(close_drawer)
		_drawer_body.add_child(done_btn)
		return

	for opt in options:
		if typeof(opt) != TYPE_DICTIONARY:
			continue
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.text = "-> %s" % str(opt.get("label", "Continue"))
		var opt_id := str(opt.get("id", ""))
		btn.pressed.connect(func():
			var res: Dictionary = ChronicleRuntime.choose_dialogue_option(opt_id)
			var nxt: Variant = res.get("next_node")
			if typeof(nxt) == TYPE_DICTIONARY and not nxt.is_empty():
				show_dialogue_node(nxt, npc_id, npc_name, posture_label, live_stats, reactive_preamble, favorite_items, player_inventory)
			else:
				close_drawer()
			dialogue_option_chosen.emit(opt_id, npc_id)
		)
		_drawer_body.add_child(btn)


func refresh_active_dialogue_posture(posture_label: String, live_stats: Dictionary, reactive_preamble: String) -> void:
	if not _drawer_panel.visible:
		return
	if not _active_dialogue_npc_name.is_empty():
		_drawer_title.text = "%s [%s]" % [_active_dialogue_npc_name, posture_label]
	if _active_dialogue_stats_lbl != null and is_instance_valid(_active_dialogue_stats_lbl):
		_active_dialogue_stats_lbl.text = _format_social_axes(live_stats)
	if _active_dialogue_preamble_lbl != null and is_instance_valid(_active_dialogue_preamble_lbl) and not reactive_preamble.is_empty():
		_active_dialogue_preamble_lbl.text = reactive_preamble


func _format_social_axes(stats: Dictionary) -> String:
	return "Social: Harmony %d | Trust %d | Ingenuity %d | Eco %d | Warmth %d" % [
		int(stats.get("harmony", 0)),
		int(stats.get("trust", 0)),
		int(stats.get("ingenuity", 0)),
		int(stats.get("eco_stewardship", 0)),
		int(stats.get("warmth", 0)),
	]


func show_travel_drawer(current_loc: Dictionary, all_locs_by_id: Dictionary, transit_routes: Array) -> void:
	_open_drawer("Travel & Transit — %s" % str(current_loc.get("name", "Canopy")))

	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.text = str(current_loc.get("description", ""))
	_drawer_body.add_child(desc)

	var h1 := Label.new()
	h1.text = "Connected Zones (Glide / Skiff / Dive):"
	_drawer_body.add_child(h1)

	for cid in current_loc.get("connected_to", []):
		var loc_id := str(cid)
		var target_loc: Dictionary = all_locs_by_id.get(loc_id, {})
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "Move -> %s (%dm)" % [
			str(target_loc.get("name", loc_id)),
			int(target_loc.get("elevation_m", 0)),
		]
		btn.pressed.connect(func():
			close_drawer()
			location_travel_requested.emit(loc_id, {})
		)
		_drawer_body.add_child(btn)

	if not transit_routes.is_empty():
		var h2 := Label.new()
		h2.text = "Active Public Transit Lines Here:"
		_drawer_body.add_child(h2)
		for route in transit_routes:
			for stop_id in route.get("stops", []):
				var sid := str(stop_id)
				if sid == str(current_loc.get("id", "")):
					continue
				var stop_loc: Dictionary = all_locs_by_id.get(sid, {})
				var tbtn := Button.new()
				tbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
				tbtn.text = "[%s] -> %s" % [str(route.get("name", "Transit")), str(stop_loc.get("name", sid))]
				var rcopy: Dictionary = route
				tbtn.pressed.connect(func():
					close_drawer()
					location_travel_requested.emit(sid, rcopy)
				)
				_drawer_body.add_child(tbtn)


func show_storylets_drawer(storylets: Array) -> void:
	_open_drawer("Active Stories, Status Quests & Surprise Events")
	if storylets.is_empty():
		var empty := Label.new()
		empty.text = "No pending storylets right now. Explore hidden zones, advance time slots, or read lore clues!"
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_drawer_body.add_child(empty)
		return

	for st in storylets:
		if typeof(st) != TYPE_DICTIONARY:
			continue
		var sid := str(st.get("id", ""))
		var title_lbl := Label.new()
		title_lbl.text = "[%s] %s" % [str(st.get("kind", "event")).to_upper(), str(st.get("title", sid))]
		_drawer_body.add_child(title_lbl)

		var prompt_lbl := Label.new()
		prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prompt_lbl.text = str(st.get("prompt", ""))
		_drawer_body.add_child(prompt_lbl)

		for ch in st.get("choices", []):
			if typeof(ch) != TYPE_DICTIONARY:
				continue
			var cid := str(ch.get("id", ""))
			var cbtn := Button.new()
			cbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			cbtn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cbtn.text = "  * %s" % str(ch.get("label", cid))
			cbtn.pressed.connect(func():
				close_drawer()
				storylet_choice_selected.emit(sid, cid)
			)
			_drawer_body.add_child(cbtn)


func show_crafting_and_fleet_drawer(crafting: ModBioCrafting, inventory: Array, vehicles_by_id: Dictionary) -> void:
	_open_drawer("Bio-Silicon Crafting & Pelagic Vehicle Fleet")

	var inv_lbl := Label.new()
	inv_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inv_lbl.text = "Carried Gear (%d): %s" % [inventory.size(), ", ".join(inventory)]
	_drawer_body.add_child(inv_lbl)

	var h1 := Label.new()
	h1.text = "Craftable Bio-Silicon Blueprints:"
	_drawer_body.add_child(h1)

	for item_id in crafting.items_by_id.keys():
		var it: Dictionary = crafting.items_by_id[item_id]
		var rec: Array = it.get("crafting_recipe", [])
		if rec.is_empty():
			continue
		var can_make := crafting.can_craft_item(str(item_id), inventory)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.disabled = not can_make
		btn.text = "%s%s (%s)" % [
			"[Craft] " if can_make else "[Need Mats] ",
			str(it.get("name", item_id)),
			" + ".join(rec),
		]
		var iid := str(item_id)
		btn.pressed.connect(func():
			close_drawer()
			crafting_requested.emit(iid)
		)
		_drawer_body.add_child(btn)

	var h2 := Label.new()
	h2.text = "Pelagic Crown Fleet (%d Craft):" % vehicles_by_id.size()
	_drawer_body.add_child(h2)
	for vid in vehicles_by_id.keys():
		var v: Dictionary = vehicles_by_id[vid]
		var vl := Label.new()
		vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vl.text = "- %s [T%d %s | +%dm / -%dm]" % [
			str(v.get("name", vid)),
			int(v.get("tier", 1)),
			str(v.get("vehicle_class", "")),
			int(v.get("max_altitude_m", 0)),
			int(v.get("max_depth_m", 0)),
		]
		_drawer_body.add_child(vl)


func show_encounter_modal(enemy: Dictionary, resolution_check: Dictionary) -> void:
	_open_drawer("Non-Violent Encounter — %s" % str(enemy.get("name", "")))

	var lore_lbl := Label.new()
	lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore_lbl.text = "Origin: %s\n\nBehavior: %s\n\nSolarpunk Resolution: %s" % [
		str(enemy.get("lore_origin", "")),
		str(enemy.get("behavior_pattern", "")),
		str(enemy.get("non_lethal_resolution", "")),
	]
	_drawer_body.add_child(lore_lbl)

	var can_resolve := bool(resolution_check.get("ok", false))
	var btn := Button.new()
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.disabled = not can_resolve
	btn.text = "Execute Non-Lethal Resolution (%s)" % ", ".join(resolution_check.get("matched_countermeasures", [])) if can_resolve else "Missing Countermeasure: %s" % ", ".join(enemy.get("countermeasure_items", []))
	var eid := str(enemy.get("id", ""))
	btn.pressed.connect(func():
		close_drawer()
		encounter_resolve_requested.emit(eid)
	)
	_drawer_body.add_child(btn)


func show_world_codex_drawer(
	world_vars: Dictionary,
	mutations: Array,
	npcs_here: Array,
	dialogue_by_npc: Dictionary,
	director: ReactiveWorldDirector,
	live_npc_stats: Dictionary = {},
	discovered_lore_count: int = 0,
	revealed_twists: Array = []
) -> void:
	_open_drawer("Pelagic Crown Status & Local NPCs")

	var summary_lbl := Label.new()
	summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_lbl.text = "Lore Discovered: %d | Plot Twists Revealed: %d" % [discovered_lore_count, revealed_twists.size()]
	_drawer_body.add_child(summary_lbl)

	var vars_lbl := Label.new()
	vars_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var lines: Array[String] = []
	for k in world_vars.keys():
		lines.append("%s: %s" % [str(k), str(world_vars[k])])
	vars_lbl.text = "Live World State:\n" + " | ".join(lines)
	_drawer_body.add_child(vars_lbl)

	if not mutations.is_empty():
		var mut_lbl := Label.new()
		mut_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var mtexts: Array[String] = []
		for m in mutations:
			mtexts.append("- %s" % str(m.get("environment_changes", "")))
		mut_lbl.text = "Active World Mutations:\n" + "\n".join(mtexts)
		_drawer_body.add_child(mut_lbl)

	var npc_hdr := Label.new()
	npc_hdr.text = "NPCs Present Here (%d):" % npcs_here.size()
	_drawer_body.add_child(npc_hdr)

	for npc in npcs_here:
		if typeof(npc) != TYPE_DICTIONARY:
			continue
		var nid := str(npc.get("id", ""))
		var nname := str(npc.get("name", nid))
		var stats: Dictionary = live_npc_stats.get(nid, npc.get("stats", npc.get("initial_stats", {})))
		var posture := director.get_npc_posture(nid, stats)
		var tier_id := str(posture.get("tier_id", "posture_cordial"))
		var tier_label := tier_id.replace("posture_", "").replace("_", " ").capitalize()
		var dlg_id := str(dialogue_by_npc.get(nid, ""))
		if not dlg_id.is_empty():
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.text = "Talk -> %s [%s] (H:%d T:%d I:%d E:%d W:%d)" % [
				nname, tier_label,
				int(stats.get("harmony", 0)), int(stats.get("trust", 0)),
				int(stats.get("ingenuity", 0)), int(stats.get("eco_stewardship", 0)),
				int(stats.get("warmth", 0)),
			]
			btn.pressed.connect(func(): dialogue_requested.emit(dlg_id, nid))
			_drawer_body.add_child(btn)
		else:
			var nl := Label.new()
			nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nl.text = "  %s [%s] — H:%d T:%d I:%d E:%d W:%d" % [
				nname, tier_label,
				int(stats.get("harmony", 0)), int(stats.get("trust", 0)),
				int(stats.get("ingenuity", 0)), int(stats.get("eco_stewardship", 0)),
				int(stats.get("warmth", 0)),
			]
			_drawer_body.add_child(nl)

		if tier_id == "posture_estranged":
			var fbs := director.get_continuity_fallback_for_npc(nid)
			if not fbs.is_empty():
				var fl := Label.new()
				fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				fl.text = "    [Continuity Fallback] %s" % str(fbs[0].get("guarantee", ""))
				_drawer_body.add_child(fl)


func show_archipelago_map_drawer(
	locations_by_id: Dictionary,
	transit_routes: Array,
	current_loc_id: String,
	world_vars: Dictionary,
	active_mutations: Array,
	director: ReactiveWorldDirector
) -> void:
	_open_drawer("Pelagic Crown Map (8 Regions • 38 Zones)")
	var map_view := ArchipelagoMapView.new()
	map_view.name = "ArchipelagoMapView"
	_drawer_body.add_child(map_view)
	map_view.configure_map(locations_by_id, transit_routes, current_loc_id, world_vars, active_mutations, director)
	map_view.zone_travel_selected.connect(func(lid: String):
		close_drawer()
		location_travel_requested.emit(lid, {})
	)
	last_map_view = map_view

	var legend := Label.new()
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legend.text = "Gold Ring = You | Violet Ring = Active Mutation | Teal Line = Open Transit | Red Line = Disrupted Transit"
	_drawer_body.add_child(legend)


func show_journal_drawer(
	active_tab: String,
	quests_state: Dictionary,
	discovered_lore: Array,
	live_npc_stats: Dictionary,
	live_world_vars: Dictionary,
	director: ReactiveWorldDirector,
	cartridge: Dictionary,
	revealed_twists: Array = [],
	reveal_ripple_weights: bool = false,
	trials_mgr: SolarpunkTrialsAndMilestones = null,
	on_start_trial: Callable = Callable()
) -> void:
	_open_drawer("Pelagic Chronicle — Quests, Lore, Cast, Relations & Trials")
	var maybe_graph := ChronicleJournalDrawer.populate_journal_tabs(
		_drawer_body,
		active_tab,
		func(next_tab: String): journal_requested.emit(next_tab),
		quests_state,
		discovered_lore,
		live_npc_stats,
		live_world_vars,
		director,
		cartridge,
		revealed_twists,
		reveal_ripple_weights,
		trials_mgr,
		func(trial_id: String):
			close_drawer()
			if on_start_trial.is_valid():
				on_start_trial.call(trial_id)
	)
	if maybe_graph != null:
		last_relation_graph = maybe_graph


func show_skills_and_equipment_drawer(
	prog: PlayerSkillsAndEquipment,
	inventory: Array,
	items_by_id: Dictionary
) -> void:
	_open_drawer("Courier Skills (Lv.%d | %d XP | %d SP) & Loadout" % [
		prog.get_courier_level(), prog.total_xp, prog.get_available_skill_points()
	])

	var eq_hdr := Label.new()
	eq_hdr.text = "Equipped Loadout (4 Slots — Tap Carried Gear to Equip):"
	_drawer_body.add_child(eq_hdr)

	for slot_def in prog.equipment_slots:
		var sid := str(slot_def.get("id", ""))
		var slabel := str(slot_def.get("label", sid))
		var equipped_id := str(prog.equipped_by_slot.get(sid, ""))
		var eq_name := str(items_by_id.get(equipped_id, {}).get("name", equipped_id if not equipped_id.is_empty() else "[Empty]"))
		var sl := Label.new()
		sl.text = "  [%s]: %s" % [slabel, eq_name]
		_drawer_body.add_child(sl)

		for inv_item in inventory:
			var iid := str(inv_item)
			if iid == equipped_id or not prog.equippable_items.has(iid):
				continue
			if str(prog.equippable_items[iid].get("slot", "")) != sid:
				continue
			var ebtn := Button.new()
			ebtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			ebtn.text = "    -> Equip %s (Tier %d)" % [
				str(items_by_id.get(iid, {}).get("name", iid)),
				int(prog.equippable_items[iid].get("tier", 1)),
			]
			ebtn.pressed.connect(func(): equip_item_requested.emit(iid))
			_drawer_body.add_child(ebtn)

	var sk_hdr := Label.new()
	sk_hdr.text = "\nSolarpunk Skill Branches (5 Branches • 20 Skills):"
	_drawer_body.add_child(sk_hdr)

	for br in prog.skill_branches:
		var b_lbl := Label.new()
		b_lbl.text = "— %s (XP: %d) —" % [str(br.get("name", "")), int(prog.branch_xp.get(str(br.get("id", "")), 0))]
		_drawer_body.add_child(b_lbl)
		for sk in br.get("skills", []):
			var skid := str(sk.get("id", ""))
			var skname := str(sk.get("name", skid))
			var cost := int(sk.get("cost", 1))
			var unlocked := prog.has_skill(skid)
			var can_buy := prog.can_unlock_skill(skid)
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.disabled = unlocked or not can_buy
			btn.text = "%s %s (%d SP) — %s" % [
				"[UNLOCKED]" if unlocked else ("[Learn]" if can_buy else "[Locked]"),
				skname,
				cost,
				str(sk.get("description", "")),
			]
			btn.pressed.connect(func(): skill_unlock_requested.emit(skid))
			_drawer_body.add_child(btn)


func _open_drawer(title: String) -> void:
	_clear_body()
	_drawer_title.text = title
	_drawer_panel.visible = true
	if _joystick != null:
		_joystick.visible = false
	if _proximity_button != null:
		_proximity_button.visible = false
	if _toast_panel != null:
		_toast_panel.visible = false
		_toast_timer = 0.0
	drawer_visibility_changed.emit(true)


func _clear_body() -> void:
	for child in _drawer_body.get_children():
		child.queue_free()
