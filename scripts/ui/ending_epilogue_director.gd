class_name EndingEpilogueDirector
extends Control
## Act V Pelagic Summit Finale & 6 Canonical Ending Epilogue Director.
##
## Evaluates all 6 canonical endings from `res://lore/db/quests_and_story.json` against
## live world variables, quest completions, revealed plot twists, and all 42 NPC social
## postures, then presents an interactive Pelagic Summit Epilogue Overlay with
## Post-Summit Free Sail and New Voyage+ (retaining Courier skills) options.

signal free_sail_requested()
signal new_voyage_plus_requested()

const STORY_DB_PATH := "res://lore/db/quests_and_story.json"

var canonical_endings: Array = []
var last_epilogue_dossier: Dictionary = {}

var _panel: PanelContainer
var _title_lbl: Label
var _body_vbox: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_load_endings_db()
	_build_ui()


func _load_endings_db() -> void:
	if not FileAccess.file_exists(STORY_DB_PATH):
		return
	var f := FileAccess.open(STORY_DB_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		canonical_endings = parsed.get("endings", [])


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.08, 0.14, 0.88)
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.06
	_panel.anchor_right = 0.94
	_panel.anchor_top = 0.06
	_panel.anchor_bottom = 0.94
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.15, 0.22, 0.97)
	style.border_color = Color(0.95, 0.82, 0.36, 0.90)
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(18)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	_panel.add_child(outer)

	var hdr := HBoxContainer.new()
	outer.add_child(hdr)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.text = "Act V — Pelagic Summit & Chronicle Epilogue"
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48, 1.0))
	hdr.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(90, 42)
	close_btn.pressed.connect(func(): visible = false)
	hdr.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)

	_body_vbox = VBoxContainer.new()
	_body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_body_vbox)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	outer.add_child(footer)

	var free_btn := Button.new()
	free_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	free_btn.custom_minimum_size = Vector2(0, 48)
	free_btn.text = "Continue Post-Summit Free Sail"
	free_btn.pressed.connect(func():
		visible = false
		free_sail_requested.emit()
	)
	footer.add_child(free_btn)

	var ngp_btn := Button.new()
	ngp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ngp_btn.custom_minimum_size = Vector2(0, 48)
	ngp_btn.text = "Begin New Voyage+ (Keep Skills)"
	ngp_btn.pressed.connect(func():
		visible = false
		new_voyage_plus_requested.emit()
	)
	footer.add_child(ngp_btn)


func _quest_done(quests_state: Dictionary, qid: String, discovered_lore: Array) -> bool:
	if str(quests_state.get(qid, "")) == "completed":
		return true
	if qid in discovered_lore:
		return true
	return false


func evaluate_ending(
	world_vars: Dictionary,
	quests_state: Dictionary,
	discovered_lore: Array = [],
	ignore_summit_gate: bool = false
) -> Dictionary:
	var reef_hp := int(world_vars.get("reef_health", 65))
	var unity := int(world_vars.get("coalition_unity", 50))

	var by_id: Dictionary = {}
	for e in canonical_endings:
		if typeof(e) == TYPE_DICTIONARY and e.has("id"):
			by_id[str(e["id"])] = e

	# Evaluate in canonical priority order (rarest planetary ending first -> fallback last)
	var priority_order := [
		"ending_global_pelagic_choir",
		"ending_harmonic_symbiosis",
		"ending_solar_renaissance",
		"ending_open_horizons",
		"ending_verdant_autonomy",
		"ending_quarantined_tide",
	]

	var qualified: Array[String] = []
	for eid in priority_order:
		if not by_id.has(eid):
			continue
		var rec: Dictionary = by_id[eid]
		var req: Dictionary = rec.get("requirements", {})
		if reef_hp < int(req.get("min_reef_health", 0)):
			continue
		if unity < int(req.get("min_coalition_unity", 0)):
			continue
		var all_q := true
		for rq in req.get("required_quests", []):
			var rqid := str(rq)
			if ignore_summit_gate and rqid == "mq_20_trial_of_aegis_prime":
				continue
			if not _quest_done(quests_state, rqid, discovered_lore):
				all_q = false
				break
		if all_q:
			qualified.append(eid)

	var chosen_id := qualified[0] if not qualified.is_empty() else "ending_quarantined_tide"
	var chosen: Dictionary = by_id.get(chosen_id, {
		"id": "ending_quarantined_tide",
		"title": "The Quiet Seal (Bittersweet Survival Ending)",
		"summary": "Echo-One halts the Calcification Curtain and awaits a wiser century.",
	})
	return {
		"ending": chosen,
		"ending_id": chosen_id,
		"qualified_endings": qualified,
		"summit_ready": _quest_done(quests_state, "mq_20_trial_of_aegis_prime", discovered_lore) or reef_hp >= 75 or unity >= 75,
	}


func build_epilogue_dossier(
	world_vars: Dictionary,
	quests_state: Dictionary,
	live_npc_stats: Dictionary,
	discovered_lore: Array,
	triggered_twists: Array,
	director: ReactiveWorldDirector,
	progression: PlayerSkillsAndEquipment
) -> Dictionary:
	var eval := evaluate_ending(world_vars, quests_state, discovered_lore, true)
	var posture_counts := {
		"posture_confidant": 0,
		"posture_trusted_ally": 0,
		"posture_cordial": 0,
		"posture_wary": 0,
		"posture_estranged": 0,
	}
	var confidants: Array[String] = []
	var trusted: Array[String] = []
	var estranged: Array[String] = []

	if director != null:
		for npc_id in director.npcs_by_id.keys():
			var nid := str(npc_id)
			var nrec: Dictionary = director.npcs_by_id[nid]
			var nname := str(nrec.get("name", nid))
			var stats: Dictionary = live_npc_stats.get(nid, nrec.get("initial_stats", {}))
			var tier := str(director.get_npc_posture(nid, stats).get("tier_id", "posture_cordial"))
			posture_counts[tier] = int(posture_counts.get(tier, 0)) + 1
			if tier == "posture_confidant":
				confidants.append(nname)
			elif tier == "posture_trusted_ally":
				trusted.append(nname)
			elif tier == "posture_estranged":
				estranged.append(nname)

	var muts: Array = director.get_active_world_mutations(world_vars) if director != null else []
	last_epilogue_dossier = {
		"ending": eval["ending"],
		"ending_id": eval["ending_id"],
		"qualified_endings": eval["qualified_endings"],
		"summit_ready": eval["summit_ready"],
		"posture_counts": posture_counts,
		"confidants": confidants,
		"trusted": trusted,
		"estranged": estranged,
		"revealed_twists": triggered_twists.duplicate(),
		"surviving_mutations": muts,
		"courier_level": progression.get_courier_level() if progression != null else 1,
		"unlocked_skills": progression.unlocked_skills.size() if progression != null else 0,
		"world_vars": world_vars.duplicate(true),
	}
	return last_epilogue_dossier


func show_summit_epilogue(
	world_vars: Dictionary,
	quests_state: Dictionary,
	live_npc_stats: Dictionary,
	discovered_lore: Array,
	triggered_twists: Array,
	director: ReactiveWorldDirector,
	progression: PlayerSkillsAndEquipment
) -> Dictionary:
	var dossier := build_epilogue_dossier(
		world_vars, quests_state, live_npc_stats, discovered_lore, triggered_twists, director, progression
	)
	for child in _body_vbox.get_children():
		child.queue_free()

	var ending: Dictionary = dossier["ending"]
	_title_lbl.text = "Pelagic Summit Finale — %s" % str(ending.get("title", ""))

	_add_section("CANONICAL ENDING OUTCOME", str(ending.get("summary", "")), Color(0.95, 0.98, 0.82, 1.0))

	var wv: Dictionary = dossier["world_vars"]
	var metrics_txt := "Reef Vitality: %d/100 | Coalition Unity: %d/100 | Archive Awakening: %d | Syndicate Pressure: %d | Solar Grid: %d | Courier Lv.%d (%d Skills)" % [
		int(wv.get("reef_health", 65)),
		int(wv.get("coalition_unity", 50)),
		int(wv.get("archive_awakening_level", 15)),
		int(wv.get("syndicate_pressure", 60)),
		int(wv.get("salvage_power", 45)),
		int(dossier["courier_level"]),
		int(dossier["unlocked_skills"]),
	]
	_add_section("PELAGIC CROWN STATE OF THE WORLD", metrics_txt, Color(0.65, 0.94, 0.98, 1.0))

	# 6 Canonical Endings Tracker
	var qual: Array = dossier["qualified_endings"]
	var end_lines: Array[String] = []
	for e in canonical_endings:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var eid := str(e.get("id", ""))
		var mark := "[ACTIVE]" if eid == str(dossier["ending_id"]) else ("[ELIGIBLE]" if eid in qual else "[LOCKED]")
		end_lines.append("%s %s" % [mark, str(e.get("title", eid))])
	_add_section("ALL 6 CANONICAL ENDINGS", "\n".join(end_lines), Color(0.98, 0.88, 0.56, 1.0))

	# 42-NPC Fate Roll
	var pc: Dictionary = dossier["posture_counts"]
	var cast_lines := [
		"Confidants (%d): %s" % [int(pc["posture_confidant"]), ", ".join(dossier["confidants"].slice(0, 8)) if not dossier["confidants"].is_empty() else "None yet"],
		"Trusted Allies (%d): %s" % [int(pc["posture_trusted_ally"]), ", ".join(dossier["trusted"].slice(0, 10)) if not dossier["trusted"].is_empty() else "None yet"],
		"Cordial (%d) | Wary (%d) | Estranged (%d): %s" % [
			int(pc["posture_cordial"]),
			int(pc["posture_wary"]),
			int(pc["posture_estranged"]),
			", ".join(dossier["estranged"].slice(0, 8)) if not dossier["estranged"].is_empty() else "Zero Estranged!",
		],
	]
	_add_section("FATE OF THE 42 PELAGIC CAST", "\n".join(cast_lines), Color(0.76, 0.98, 0.84, 1.0))

	# Revealed Twists & Mutations
	var tw_txt := ", ".join(dossier["revealed_twists"]) if not dossier["revealed_twists"].is_empty() else "No hidden Archive conspiracies exposed yet."
	_add_section("REVEALED PLOT TWISTS (%d / 12)" % dossier["revealed_twists"].size(), tw_txt, Color(0.92, 0.72, 1.0, 1.0))

	var mut_lines: Array[String] = []
	for m in dossier["surviving_mutations"]:
		if typeof(m) == TYPE_DICTIONARY:
			mut_lines.append("- %s" % str(m.get("environment_changes", m.get("id", ""))))
	_add_section(
		"SURVIVING WORLD MUTATIONS (%d)" % mut_lines.size(),
		"\n".join(mut_lines) if not mut_lines.is_empty() else "The Pelagic Crown rests in serene baseline equilibrium.",
		Color(0.72, 0.90, 1.0, 1.0)
	)

	visible = true
	return dossier


func _add_section(heading: String, body: String, col: Color) -> void:
	var h := Label.new()
	h.text = heading
	h.add_theme_font_size_override("font_size", 15)
	h.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44, 1.0))
	_body_vbox.add_child(h)

	var b := Label.new()
	b.text = body
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_color_override("font_color", col)
	_body_vbox.add_child(b)
