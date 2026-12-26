class_name TitleAndSettingsOverlay
extends Control
## Solarpunk Title Screen, Pause Menu, 3-Slot Save/Load Manager, Audio/Quality Settings,
## and Skippable First-5-Minute Diegetic Onboarding Card for Canopy of Salt & Glass.

signal new_voyage_requested()
signal continue_voyage_requested()
signal save_slot_requested(slot_index: int)
signal load_slot_requested(slot_index: int)
signal audio_volumes_changed(chime_linear: float, ambient_linear: float)
signal quality_tier_changed(tier_name: String)

var _backdrop: ColorRect
var _panel: PanelContainer
var _title_lbl: Label
var _body: VBoxContainer
var _onboarding_panel: PanelContainer
var _onboarding_lbl: Label
var _onboarding_dismissed: bool = false
var _modal_active: bool = false
var _all_steps_done: bool = false

var chime_volume: float = 0.85
var ambient_volume: float = 0.70
var active_quality: String = "HIGH"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_modal()
	_build_onboarding_banner()


func _build_modal() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "TitleBackdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.03, 0.14, 0.20, 0.78)
	_backdrop.visible = false
	add_child(_backdrop)

	_panel = PanelContainer.new()
	_panel.name = "TitleMenuPanel"
	_panel.anchor_left = 0.22
	_panel.anchor_right = 0.78
	_panel.anchor_top = 0.10
	_panel.anchor_bottom = 0.90
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.04, 0.14, 0.21, 0.97)
	pstyle.border_color = Color(0.38, 0.92, 0.86, 0.85)
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(12)
	pstyle.set_content_margin_all(16)
	_panel.add_theme_stylebox_override(&"panel", pstyle)
	_backdrop.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 10)
	_panel.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.text = "CANOPY OF SALT & GLASS"
	vbox.add_child(_title_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override(&"separation", 8)
	scroll.add_child(_body)


func _build_onboarding_banner() -> void:
	_onboarding_panel = PanelContainer.new()
	_onboarding_panel.name = "OnboardingCard"
	_onboarding_panel.anchor_left = 0.0
	_onboarding_panel.anchor_right = 0.0
	_onboarding_panel.anchor_top = 0.0
	_onboarding_panel.anchor_bottom = 0.0
	_onboarding_panel.offset_left = 16.0
	_onboarding_panel.offset_top = 60.0
	_onboarding_panel.offset_right = 386.0
	_onboarding_panel.offset_bottom = 175.0
	_onboarding_panel.visible = false
	var ostyle := StyleBoxFlat.new()
	ostyle.bg_color = Color(0.03, 0.13, 0.20, 0.86)
	ostyle.border_color = Color(0.42, 0.88, 0.82, 0.55)
	ostyle.set_border_width_all(1)
	ostyle.set_corner_radius_all(8)
	ostyle.set_content_margin_all(10)
	_onboarding_panel.add_theme_stylebox_override(&"panel", ostyle)
	add_child(_onboarding_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 4)
	_onboarding_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var t := Label.new()
	t.text = "First Voyage Guide (3400 CE)"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(t)

	var skip_btn := Button.new()
	skip_btn.text = "Dismiss"
	skip_btn.pressed.connect(func():
		_onboarding_dismissed = true
		_onboarding_panel.visible = false
	)
	hdr.add_child(skip_btn)

	_onboarding_lbl = Label.new()
	_onboarding_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_onboarding_lbl)


func set_modal_active(active: bool) -> void:
	_modal_active = active
	_refresh_onboarding_visibility()


func _refresh_onboarding_visibility() -> void:
	if _onboarding_panel == null:
		return
	var has_text := _onboarding_lbl != null and not _onboarding_lbl.text.is_empty()
	_onboarding_panel.visible = (
		not _onboarding_dismissed
		and not _all_steps_done
		and not _modal_active
		and (_backdrop == null or not _backdrop.visible)
		and has_text
	)


func update_onboarding_progress(talked_sable: bool, read_buoy: bool, visited_spires: bool, whale_surfaced: bool) -> void:
	if _onboarding_dismissed or _onboarding_panel == null:
		return
	_all_steps_done = talked_sable and read_buoy and visited_spires and whale_surfaced
	if _all_steps_done:
		_onboarding_panel.visible = false
		return
	var lines: Array[String] = [
		"%s 1. Speak with Elder Sable on Mangrove Terrace" % ("[Done]" if talked_sable else "[ ]"),
		"%s 2. Inspect Buoy Seven to read the Diver's Rhyme" % ("[Done]" if read_buoy else "[ ]"),
		"%s 3. Catch the golden thermal or launch pad to Glass Spires" % ("[Done]" if visited_spires else "[ ]"),
		"%s 4. Ring High-C -> Low-G -> Note-E at twilight_glow" % ("[Done]" if whale_surfaced else "[ ]"),
	]
	_onboarding_lbl.text = "\n".join(lines)
	_refresh_onboarding_visibility()


func show_title_menu(save_mgr: SaveSlotManager, is_pause: bool = false) -> void:
	move_to_front()
	_clear_body()
	_backdrop.visible = true
	if _onboarding_panel != null:
		_onboarding_panel.visible = false
	_title_lbl.text = "PAUSE MENU — CANOPY OF SALT & GLASS" if is_pause else "CANOPY OF SALT & GLASS — 3400 CE"

	var sub := Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.text = "Post-Flood Solarpunk Archipelagos • 42 Reactive NPCs • 115 Quests • 20 Lore-Driven Secrets"
	_body.add_child(sub)

	if is_pause:
		var resume_btn := Button.new()
		resume_btn.text = "Resume Voyage"
		resume_btn.pressed.connect(close_menu)
		_body.add_child(resume_btn)
	else:
		if save_mgr != null and save_mgr.has_any_save():
			var cont_btn := Button.new()
			cont_btn.text = "Continue Last Voyage"
			cont_btn.pressed.connect(func():
				close_menu()
				continue_voyage_requested.emit()
			)
			_body.add_child(cont_btn)

		var start_btn := Button.new()
		start_btn.text = "Begin Voyage (Mangrove Terrace)"
		start_btn.pressed.connect(func():
			close_menu()
			new_voyage_requested.emit()
		)
		_body.add_child(start_btn)

	# 3-Slot Save / Load Section
	var slot_hdr := Label.new()
	slot_hdr.text = "Voyage Save Slots (1–3):"
	_body.add_child(slot_hdr)

	for i in range(1, SaveSlotManager.SLOT_COUNT + 1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		_body.add_child(row)

		var summary := save_mgr.get_slot_summary(i) if save_mgr != null else {}
		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if summary.is_empty():
			info.text = "Slot %d — [Empty]" % i
		else:
			info.text = "Slot %d — %s | Day %d (%s) | Reef %d | Lore %d" % [
				i,
				str(summary.get("location_name", "Canopy")),
				int(summary.get("day", 1)),
				str(summary.get("time_slot", "sun_rise")),
				int(summary.get("reef_health", 65)),
				int(summary.get("lore_count", 0)),
			]
		row.add_child(info)

		if is_pause:
			var sbtn := Button.new()
			sbtn.text = "Save"
			var s_idx := i
			sbtn.pressed.connect(func():
				save_slot_requested.emit(s_idx)
				show_title_menu(save_mgr, true)
			)
			row.add_child(sbtn)

		var lbtn := Button.new()
		lbtn.text = "Load"
		lbtn.disabled = summary.is_empty()
		var l_idx := i
		lbtn.pressed.connect(func():
			close_menu()
			load_slot_requested.emit(l_idx)
		)
		row.add_child(lbtn)

	# Settings Section
	var set_hdr := Label.new()
	set_hdr.text = "Audio & Graphics Settings:"
	_body.add_child(set_hdr)

	var chime_row := HBoxContainer.new()
	_body.add_child(chime_row)
	var clbl := Label.new()
	clbl.text = "Chimes & SFX: %d%%" % int(round(chime_volume * 100.0))
	clbl.custom_minimum_size = Vector2(180, 0)
	chime_row.add_child(clbl)
	var cslider := HSlider.new()
	cslider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cslider.min_value = 0.0
	cslider.max_value = 1.0
	cslider.step = 0.05
	cslider.value = chime_volume
	cslider.value_changed.connect(func(v: float):
		chime_volume = v
		clbl.text = "Chimes & SFX: %d%%" % int(round(v * 100.0))
		audio_volumes_changed.emit(chime_volume, ambient_volume)
	)
	chime_row.add_child(cslider)

	var amb_row := HBoxContainer.new()
	_body.add_child(amb_row)
	var albl := Label.new()
	albl.text = "Ambient Music: %d%%" % int(round(ambient_volume * 100.0))
	albl.custom_minimum_size = Vector2(180, 0)
	amb_row.add_child(albl)
	var aslider := HSlider.new()
	aslider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aslider.min_value = 0.0
	aslider.max_value = 1.0
	aslider.step = 0.05
	aslider.value = ambient_volume
	aslider.value_changed.connect(func(v: float):
		ambient_volume = v
		albl.text = "Ambient Music: %d%%" % int(round(v * 100.0))
		audio_volumes_changed.emit(chime_volume, ambient_volume)
	)
	amb_row.add_child(aslider)

	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override(&"separation", 8)
	_body.add_child(qrow)
	var qlbl := Label.new()
	qlbl.text = "Android Quality Tier:"
	qrow.add_child(qlbl)
	for tier in ["LOW", "MEDIUM", "HIGH"]:
		var qbtn := Button.new()
		qbtn.text = "[%s]" % tier if tier == active_quality else tier
		var tname: String = tier
		qbtn.pressed.connect(func():
			active_quality = tname
			quality_tier_changed.emit(tname)
			show_title_menu(save_mgr, is_pause)
		)
		qrow.add_child(qbtn)

	if is_pause:
		var reset_btn := Button.new()
		reset_btn.text = "Start Fresh New Voyage"
		reset_btn.pressed.connect(func():
			close_menu()
			new_voyage_requested.emit()
		)
		_body.add_child(reset_btn)


func close_menu() -> void:
	_backdrop.visible = false
	if get_parent() != null:
		get_parent().move_child(self, 0)
	_refresh_onboarding_visibility()


func is_menu_open() -> bool:
	return _backdrop != null and _backdrop.visible


func _clear_body() -> void:
	for child in _body.get_children():
		child.queue_free()
