class_name SolarpunkMinigameOverlay
extends Control
## Tactile Touch-Friendly Solarpunk Minigames for Core Verbs:
## 1. Acoustic Resonance Tuner: Match target Glass Spire / Cetacea-IX harmonic frequencies
##    using dual-sine waveform phase visualization & live AcousticChimeSynth audio preview.
## 2. Bioluminescent Coral Splicer: Balance 3 living reef parameters (Salinity Buffer,
##    Photon Luminance, Alkaline pH) into optimal symbiotic equilibrium without thermal stress.

signal acoustic_tuning_completed(target_id: String, tool_id: String, accuracy_pct: float, bonus_xp: int)
signal coral_splicing_completed(target_id: String, tool_id: String, strain_name: String, stability_pct: float, bonus_xp: int)

var active_mode: String = ""  # "acoustic" | "coral" | ""
var _target_id: String = ""
var _tool_id: String = ""
var _synth: AcousticChimeSynth = null

# Acoustic Tuner State
var target_freq_hz: float = 392.0
var player_freq_hz: float = 280.0
var _wave_phase: float = 0.0

# Coral Splicer State
var splice_salinity: int = 3
var splice_luminance: int = 4
var splice_alkaline: int = 3
var target_salinity: int = 7
var target_luminance: int = 8
var target_alkaline: int = 7

var _panel: PanelContainer
var _title_lbl: Label
var _status_lbl: Label
var _wave_canvas: Control
var _controls_box: VBoxContainer
var _freq_slider: HSlider
var _commit_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.08, 0.14, 0.78)
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.12
	_panel.anchor_right = 0.88
	_panel.anchor_top = 0.14
	_panel.anchor_bottom = 0.86
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.14, 0.21, 0.97)
	st.border_color = Color(0.38, 0.92, 0.86, 0.90)
	st.set_border_width_all(3)
	st.set_corner_radius_all(14)
	st.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", st)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", Color(0.75, 0.98, 0.94, 1.0))
	hdr.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "Cancel"
	close_btn.custom_minimum_size = Vector2(90, 40)
	close_btn.pressed.connect(close_minigame)
	hdr.add_child(close_btn)

	_status_lbl = Label.new()
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_status_lbl)

	_wave_canvas = Control.new()
	_wave_canvas.custom_minimum_size = Vector2(360, 140)
	_wave_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wave_canvas.draw.connect(_on_canvas_draw)
	vbox.add_child(_wave_canvas)

	_controls_box = VBoxContainer.new()
	_controls_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_controls_box)

	_commit_btn = Button.new()
	_commit_btn.custom_minimum_size = Vector2(0, 48)
	_commit_btn.pressed.connect(_on_commit_pressed)
	vbox.add_child(_commit_btn)


func close_minigame() -> void:
	active_mode = ""
	visible = false


func open_acoustic_tuner(target_id: String, target_hz: float, tool_id: String, synth: AcousticChimeSynth = null) -> void:
	active_mode = "acoustic"
	_target_id = target_id
	_tool_id = tool_id
	_synth = synth
	target_freq_hz = clampf(target_hz, 220.0, 660.0)
	player_freq_hz = 260.0 if target_freq_hz > 340.0 else 460.0

	_title_lbl.text = "Acoustic Resonance Tuning — %s" % target_id.replace("_", " ").capitalize()
	_clear_controls()

	_freq_slider = HSlider.new()
	_freq_slider.min_value = 220.0
	_freq_slider.max_value = 660.0
	_freq_slider.step = 2.0
	_freq_slider.value = player_freq_hz
	_freq_slider.value_changed.connect(func(v: float): set_tuner_frequency(v))
	_controls_box.add_child(_freq_slider)

	var step_row := HBoxContainer.new()
	step_row.add_theme_constant_override("separation", 8)
	_controls_box.add_child(step_row)
	for delta_hz in [-25.0, -5.0, 5.0, 25.0]:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 42)
		b.text = "%+.0f Hz" % delta_hz
		var dh: float = delta_hz
		b.pressed.connect(func(): set_tuner_frequency(player_freq_hz + dh))
		step_row.add_child(b)

	var ping_btn := Button.new()
	ping_btn.text = "Strike Reference Pitch (%.1f Hz)" % target_freq_hz
	ping_btn.custom_minimum_size = Vector2(0, 40)
	ping_btn.pressed.connect(func():
		if _synth != null:
			_synth.play_chime_note(_target_id)
	)
	_controls_box.add_child(ping_btn)

	_commit_btn.text = "Lock Harmonic Resonance"
	visible = true
	_refresh_minigame_status()


func set_tuner_frequency(freq_hz: float) -> void:
	player_freq_hz = clampf(freq_hz, 220.0, 660.0)
	if _freq_slider != null and not is_equal_approx(_freq_slider.value, player_freq_hz):
		_freq_slider.value = player_freq_hz
	_refresh_minigame_status()


func get_resonance_accuracy() -> float:
	var diff := absf(player_freq_hz - target_freq_hz)
	return clampf(100.0 - (diff / 220.0) * 100.0, 0.0, 100.0)


func attempt_lock_resonance() -> bool:
	if active_mode != "acoustic":
		return false
	var acc := get_resonance_accuracy()
	if acc < 92.0:
		return false
	var bonus_xp := 35 if acc >= 98.0 else 25
	var tid := _target_id
	var tool := _tool_id
	close_minigame()
	acoustic_tuning_completed.emit(tid, tool, acc, bonus_xp)
	return true


func open_coral_splicer(target_id: String, tool_id: String) -> void:
	active_mode = "coral"
	_target_id = target_id
	_tool_id = tool_id
	splice_salinity = 3
	splice_luminance = 4
	splice_alkaline = 3
	target_salinity = 7
	target_luminance = 8
	target_alkaline = 7

	_title_lbl.text = "Bioluminescent Coral Splicing — %s" % target_id.replace("_", " ").capitalize()
	_clear_controls()

	_add_splice_row("Salinity Buffer (Target %d)" % target_salinity, func(): set_splice_values(splice_salinity - 1, splice_luminance, splice_alkaline), func(): set_splice_values(splice_salinity + 1, splice_luminance, splice_alkaline))
	_add_splice_row("Photon Luminance (Target %d)" % target_luminance, func(): set_splice_values(splice_salinity, splice_luminance - 1, splice_alkaline), func(): set_splice_values(splice_salinity, splice_luminance + 1, splice_alkaline))
	_add_splice_row("Alkaline pH Buffer (Target %d)" % target_alkaline, func(): set_splice_values(splice_salinity, splice_luminance, splice_alkaline - 1), func(): set_splice_values(splice_salinity, splice_luminance, splice_alkaline + 1))

	_commit_btn.text = "Cultivate Symbiotic Coral Strain"
	visible = true
	_refresh_minigame_status()


func _add_splice_row(label_text: String, dec_cb: Callable, inc_cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_controls_box.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)

	var minus := Button.new()
	minus.text = " - "
	minus.custom_minimum_size = Vector2(56, 40)
	minus.pressed.connect(dec_cb)
	row.add_child(minus)

	var plus := Button.new()
	plus.text = " + "
	plus.custom_minimum_size = Vector2(56, 40)
	plus.pressed.connect(inc_cb)
	row.add_child(plus)


func set_splice_values(sal: int, lum: int, alk: int) -> void:
	splice_salinity = clampi(sal, 0, 10)
	splice_luminance = clampi(lum, 0, 10)
	splice_alkaline = clampi(alk, 0, 10)
	_refresh_minigame_status()


func get_splice_stability() -> float:
	var err: int = absi(splice_salinity - target_salinity) + absi(splice_luminance - target_luminance) + absi(splice_alkaline - target_alkaline)
	return clampf(100.0 - float(err) * 9.0, 0.0, 100.0)


func attempt_commit_splice() -> bool:
	if active_mode != "coral":
		return false
	var stab := get_splice_stability()
	if stab < 88.0:
		return false
	var strain := "Luminous Azure-Mangrove Hybrid" if stab >= 98.0 else "Alkaline Reef-Staghorn Strain"
	var bonus_xp := 35 if stab >= 98.0 else 25
	var tid := _target_id
	var tool := _tool_id
	close_minigame()
	coral_splicing_completed.emit(tid, tool, strain, stab, bonus_xp)
	return true


func _on_commit_pressed() -> void:
	if active_mode == "acoustic":
		attempt_lock_resonance()
	elif active_mode == "coral":
		attempt_commit_splice()


func _clear_controls() -> void:
	for ch in _controls_box.get_children():
		ch.queue_free()
	_freq_slider = null


func _refresh_minigame_status() -> void:
	if active_mode == "acoustic":
		var acc := get_resonance_accuracy()
		_status_lbl.text = "Target Spire Tone: %.1f Hz | Your Fork: %.1f Hz | Harmonic Match: %.1f%% (Need >= 92%%)" % [
			target_freq_hz, player_freq_hz, acc
		]
		_commit_btn.disabled = (acc < 92.0)
	elif active_mode == "coral":
		var stab := get_splice_stability()
		_status_lbl.text = "Salinity: %d/%d | Luminance: %d/%d | Alkaline pH: %d/%d | Symbiosis Stability: %.0f%% (Need >= 88%%)" % [
			splice_salinity, target_salinity,
			splice_luminance, target_luminance,
			splice_alkaline, target_alkaline,
			stab,
		]
		_commit_btn.disabled = (stab < 88.0)
	if _wave_canvas != null:
		_wave_canvas.queue_redraw()


func _process(delta: float) -> void:
	if visible and _wave_canvas != null:
		_wave_phase += delta * 4.5
		_wave_canvas.queue_redraw()


func _on_canvas_draw() -> void:
	if _wave_canvas == null:
		return
	var sz := _wave_canvas.size
	_wave_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.09, 0.15, 0.96), true)
	_wave_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.32, 0.78, 0.78, 0.45), false, 2.0)

	if active_mode == "acoustic":
		var mid_y := sz.y * 0.5
		var amp := sz.y * 0.30
		var steps := 64
		var ref_pts := PackedVector2Array()
		var usr_pts := PackedVector2Array()
		var ref_k := (target_freq_hz / 220.0) * 3.0
		var usr_k := (player_freq_hz / 220.0) * 3.0
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var x := t * sz.x
			ref_pts.append(Vector2(x, mid_y + sin(t * TAU * ref_k + _wave_phase) * amp))
			usr_pts.append(Vector2(x, mid_y + sin(t * TAU * usr_k + _wave_phase) * amp))
		_wave_canvas.draw_polyline(ref_pts, Color(1.0, 0.84, 0.32, 0.85), 2.5, true)
		var locked := get_resonance_accuracy() >= 92.0
		var usr_col := Color(0.34, 1.0, 0.74, 0.95) if locked else Color(0.36, 0.88, 1.0, 0.90)
		_wave_canvas.draw_polyline(usr_pts, usr_col, 3.0, true)
	elif active_mode == "coral":
		var vals := [
			[splice_salinity, target_salinity, Color(0.45, 0.88, 1.0, 0.92)],
			[splice_luminance, target_luminance, Color(0.98, 0.84, 0.36, 0.92)],
			[splice_alkaline, target_alkaline, Color(0.34, 0.98, 0.72, 0.92)],
		]
		var col_w := sz.x / 3.0
		for idx in range(3):
			var v := float(vals[idx][0]) / 10.0
			var tgt := float(vals[idx][1]) / 10.0
			var c: Color = vals[idx][2]
			var cx := col_w * (float(idx) + 0.5)
			var bar_h := v * (sz.y - 24.0)
			_wave_canvas.draw_rect(Rect2(cx - 24.0, sz.y - 12.0 - bar_h, 48.0, bar_h), c, true)
			var tgt_y := sz.y - 12.0 - tgt * (sz.y - 24.0)
			_wave_canvas.draw_line(Vector2(cx - 32.0, tgt_y), Vector2(cx + 32.0, tgt_y), Color(1.0, 1.0, 1.0, 0.95), 2.5)
