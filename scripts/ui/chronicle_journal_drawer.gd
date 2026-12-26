class_name ChronicleJournalDrawer
extends RefCounted
## Multi-Tab Builder for the Pelagic Crown Chronicle Journal:
## 1. Quests Tab       — Active & Completed quests + pending Multi-Stat quest unlocks
## 2. Lore Board Tab   — Discovered Lore excerpts + foreshadows/opposes graph links
##                       for solving the 20 dialogue-free Lore-Driven Quests!
## 3. 42-NPC Roster    — Complete cast with live 5-axis bars, Posture tier,
##                       Continuity Fallbacks when Estranged, and cherished gift hints.


static func populate_journal_tabs(
	container: VBoxContainer,
	active_tab: String,
	on_switch_tab: Callable,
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
) -> NpcRelationGraphView:
	# Responsive wrapping Tab Selector Strip (never overflows drawer width)
	var tabs := HFlowContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_constant_override(&"h_separation", 6)
	tabs.add_theme_constant_override(&"v_separation", 6)
	container.add_child(tabs)

	var ms_count := trials_mgr.get_unlocked_milestone_count() if trials_mgr != null else 0
	for tab_def in [
		{"id": "quests", "label": "Quests (%d)" % quests_state.size()},
		{"id": "lore", "label": "Lore (%d)" % discovered_lore.size()},
		{"id": "roster", "label": "42 NPCs"},
		{"id": "relations", "label": "Relations"},
		{"id": "trials", "label": "Trials (%d/12)" % ms_count},
	]:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 36)
		var tid := str(tab_def["id"])
		btn.text = "[%s]" % str(tab_def["label"]) if tid == active_tab else str(tab_def["label"])
		btn.pressed.connect(func(): on_switch_tab.call(tid))
		tabs.add_child(btn)

	match active_tab:
		"lore":
			_build_lore_deduction_board(container, discovered_lore, cartridge)
			return null
		"roster":
			_build_npc_roster(container, live_npc_stats, director)
			return null
		"relations":
			var hdr := Label.new()
			hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hdr.text = "Social Relations & 2-Hop Rumor Ripple Web (Revealed Twists: %d)\nTap any NPC node to inspect live posture & ripple pathways." % revealed_twists.size()
			container.add_child(hdr)
			var graph := NpcRelationGraphView.new()
			graph.name = "NpcRelationGraphView"
			container.add_child(graph)
			graph.configure_graph(cartridge, live_npc_stats, revealed_twists, director, reveal_ripple_weights)
			return graph
		"trials":
			_build_trials_and_milestones_tab(container, trials_mgr, on_start_trial)
			return null
		_:
			_build_quests_tab(container, quests_state, live_world_vars, cartridge)
			return null


static func _build_trials_and_milestones_tab(
	container: VBoxContainer,
	trials_mgr: SolarpunkTrialsAndMilestones,
	on_start_trial: Callable
) -> void:
	var hdr := Label.new()
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.text = "Solarpunk Field Trials & Persistent Chronicle Milestones (Preserved across New Voyage+)"
	container.add_child(hdr)

	var btn_col := VBoxContainer.new()
	btn_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_col.add_theme_constant_override(&"separation", 6)
	container.add_child(btn_col)

	var sky_btn := Button.new()
	sky_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sky_btn.custom_minimum_size = Vector2(0, 40)
	sky_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sky_btn.text = "Start Sky-Ring Glide Trial (5 Rings)"
	sky_btn.pressed.connect(func():
		if on_start_trial.is_valid():
			on_start_trial.call("sky_ring_glide")
	)
	btn_col.add_child(sky_btn)

	var dive_btn := Button.new()
	dive_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dive_btn.custom_minimum_size = Vector2(0, 40)
	dive_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dive_btn.text = "Start Deep-Dive Optical Salvage (4 Prisms)"
	dive_btn.pressed.connect(func():
		if on_start_trial.is_valid():
			on_start_trial.call("dive_optical_salvage")
	)
	btn_col.add_child(dive_btn)

	if trials_mgr == null:
		return

	if not trials_mgr.active_trial_id.is_empty():
		var active_lbl := Label.new()
		active_lbl.text = "Active Trial: %s (%d / %d checkpoints | %.1fs)" % [
			trials_mgr.active_trial_id, trials_mgr.trial_progress, trials_mgr.trial_target, trials_mgr.trial_elapsed_sec
		]
		container.add_child(active_lbl)

	var ms_hdr := Label.new()
	ms_hdr.text = "\nChronicle Milestones (%d / %d Unlocked):" % [
		trials_mgr.get_unlocked_milestone_count(),
		SolarpunkTrialsAndMilestones.MILESTONE_CATALOG.size(),
	]
	container.add_child(ms_hdr)

	for m in SolarpunkTrialsAndMilestones.MILESTONE_CATALOG:
		var mid := str(m["id"])
		var done := trials_mgr.has_milestone(mid)
		var ml := Label.new()
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ml.text = "%s %s — %s" % ["[UNLOCKED]" if done else "[LOCKED]", str(m["title"]), str(m["desc"])]
		container.add_child(ml)


static func _build_quests_tab(container: VBoxContainer, quests_state: Dictionary, live_world_vars: Dictionary, cartridge: Dictionary) -> void:
	var hdr := Label.new()
	hdr.text = "Active & Completed Quests (%d tracked):" % quests_state.size()
	container.add_child(hdr)

	if quests_state.is_empty():
		var empty := Label.new()
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.text = "Talk to Elder Sable, open Stories & Events, or follow a diegetic lore rhyme to begin your first chronicle thread."
		container.add_child(empty)
	else:
		var sorted_keys := quests_state.keys()
		sorted_keys.sort()
		for qid in sorted_keys:
			var ql := Label.new()
			ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ql.text = "  [%s] %s" % [str(quests_state[qid]).to_upper(), str(qid)]
			container.add_child(ql)

	var silent_hdr := Label.new()
	silent_hdr.text = "\nDialogue-Free Lore Secrets (%d total in Pelagic Crown):" % cartridge.get("silent_triggers", []).size()
	container.add_child(silent_hdr)

	var hint := Label.new()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = "Reef Vitality: %d | Solar Grid: %d | Coalition: %d | Syndicate Pressure: %d | Archive Awakening: %d" % [
		int(live_world_vars.get("reef_health", 65)),
		int(live_world_vars.get("salvage_power", 50)),
		int(live_world_vars.get("coalition_unity", 25)),
		int(live_world_vars.get("syndicate_pressure", 60)),
		int(live_world_vars.get("archive_awakening_level", 15)),
	]
	container.add_child(hint)


static func _build_lore_deduction_board(container: VBoxContainer, discovered_lore: Array, cartridge: Dictionary) -> void:
	var lore_section: Dictionary = cartridge.get("lore", {})
	var nodes_by_id: Dictionary = {}
	for n in lore_section.get("nodes", []):
		if typeof(n) == TYPE_DICTIONARY and n.has("id"):
			nodes_by_id[str(n["id"])] = n

	var edges: Array = lore_section.get("edges", [])

	var hdr := Label.new()
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.text = "Lore Deduction Board (%d / %d Clues Recovered)\nRead excerpts & follow foreshadowing links in-world—no dialogue prompts needed!" % [
		discovered_lore.size(), nodes_by_id.size()
	]
	container.add_child(hdr)

	for lid in discovered_lore:
		var id_str := str(lid)
		var node: Dictionary = nodes_by_id.get(id_str, {})
		var title := str(node.get("title", id_str))
		var kind := str(node.get("kind", "lore")).to_upper()
		var excerpt := str(node.get("excerpt", node.get("summary", "")))

		var card := Label.new()
		card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var out_links: Array[String] = []
		for e in edges:
			if typeof(e) == TYPE_DICTIONARY and str(e.get("from", "")) == id_str:
				out_links.append("  -> [%s] %s" % [str(e.get("kind", "")), str(e.get("note", e.get("to", "")))])
		var link_str := ("\n" + "\n".join(out_links)) if not out_links.is_empty() else ""
		card.text = "• [%s] %s\n  \"%s\"%s" % [kind, title, excerpt, link_str]
		container.add_child(card)


static func _build_npc_roster(container: VBoxContainer, live_npc_stats: Dictionary, director: ReactiveWorldDirector) -> void:
	var hdr := Label.new()
	hdr.text = "Pelagic Crown Cast (%d / 42 NPCs — Live 5-Axis Social Graph):" % director.npcs_by_id.size()
	container.add_child(hdr)

	var ids := director.npcs_by_id.keys()
	ids.sort()
	for raw_id in ids:
		var nid := str(raw_id)
		var npc: Dictionary = director.npcs_by_id[nid]
		var stats: Dictionary = live_npc_stats.get(nid, npc.get("initial_stats", {}))
		var posture := director.get_npc_posture(nid, stats)
		var tier_id := str(posture.get("tier_id", "posture_cordial"))
		var tier_lbl := tier_id.replace("posture_", "").replace("_", " ").capitalize()
		var favs: Array = npc.get("favorite_items", [])
		var fav_txt := ", ".join(favs.slice(0, 2)) if not favs.is_empty() else "Tea"

		var row := Label.new()
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var extra := ""
		if tier_id == "posture_estranged":
			var fbs := director.get_continuity_fallback_for_npc(nid)
			if not fbs.is_empty():
				extra = "\n    [Fallback Active] %s" % str(fbs[0].get("guarantee", ""))
		row.text = "• %s [%s] (%s)\n  H:%d T:%d I:%d E:%d W:%d | Gifts: %s%s" % [
			str(npc.get("name", nid)),
			tier_lbl,
			str(npc.get("faction_id", "")),
			int(stats.get("harmony", 0)),
			int(stats.get("trust", 0)),
			int(stats.get("ingenuity", 0)),
			int(stats.get("eco_stewardship", 0)),
			int(stats.get("warmth", 0)),
			fav_txt,
			extra,
		]
		container.add_child(row)
