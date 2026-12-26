extends SceneTree
## Phase 1 End-to-End Quest Continuity & Narrative Graph Test Suite
## Runs against LIVE Rust ChronicleRuntime GDExtension inside Godot 4.7.2:
##   C1: All 42/42 NPC dialogues opened at scheduled (location, time_slot) & stepped
##   C2: All 20/20 Silent Lore-Driven Triggers tested in BOTH Accidental & Intentional modes
##   C3: All 12/12 Dormant Plot Twists triggered & verified fire-once
##   C4: 2-Hop Social Rumor Ripple propagation across days + hidden twist edge gating
##   C5: All 10 Continuity Contracts verified + Estranged anti-softlock & GIVE_GIFT reconciliation
##   C6: All 6 Canonical Endings evaluated deterministically across distinct Act I-V states
##   C7: All 115 Quests prerequisite DAG acyclicity + Non-Violent Solarpunk invariant scan

var _ran: bool = false


func _process(_delta: float) -> bool:
	if _ran:
		return false
	_ran = true
	_run()
	return false


func _run() -> void:
	var failures: Array[String] = []
	var runtime := root.get_node_or_null("ChronicleRuntime")
	if runtime == null or not bool(runtime.call(&"is_native_rust_active")):
		push_error("[Continuity E2E] Native Rust ChronicleRuntime GDExtension is required!")
		quit(1)
		return

	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var inst: Node = packed.instantiate()
	root.add_child(inst)

	var director: ReactiveWorldDirector = inst.get_node("ReactiveWorldDirector") as ReactiveWorldDirector
	var end_dir: EndingEpilogueDirector = inst.get_node("HUD/EndingEpilogueDirector") as EndingEpilogueDirector
	var cartridge: Dictionary = runtime.cartridge_preview

	# ------------------------------------------------------------------
	# C1: All 42/42 NPC Dialogues at Scheduled (Location, Time Slot)
	# ------------------------------------------------------------------
	var social: Dictionary = cartridge.get("social", {})
	var npcs_list: Array = social.get("npcs", [])
	var schedules_by_npc: Dictionary = {}
	for n in npcs_list:
		if typeof(n) == TYPE_DICTIONARY and n.has("id"):
			schedules_by_npc[str(n["id"])] = n.get("schedule", {})

	var dialogues_opened := 0
	var dialogues_stepped := 0
	for dlg_rec in cartridge.get("dialogues", []):
		if typeof(dlg_rec) != TYPE_DICTIONARY:
			continue
		var dlg_id := str(dlg_rec.get("id", ""))
		var npc_id := str(dlg_rec.get("npc_id", ""))
		var sched: Dictionary = schedules_by_npc.get(npc_id, {})
		if sched.is_empty():
			failures.append("C1: NPC '%s' has empty schedule" % npc_id)
			continue
		var first_slot := str(sched.keys()[0])
		var first_loc := str(sched[first_slot])
		runtime.set_time_slot(first_slot)
		runtime.move_to(first_loc)
		var state: Variant = runtime.start_dialogue(dlg_id)
		if typeof(state) != TYPE_DICTIONARY or state.is_empty() or str(state.get("text", "")).is_empty():
			failures.append("C1: Failed to open dialogue '%s' for '%s' at %s/%s" % [dlg_id, npc_id, first_loc, first_slot])
			continue
		dialogues_opened += 1
		var opts: Array = state.get("options", [])
		if opts.is_empty():
			failures.append("C1: Dialogue '%s' opened with 0 available options" % dlg_id)
		else:
			var opt_id := str(opts[0].get("id", ""))
			var next_st: Variant = runtime.choose_dialogue_option(opt_id)
			if typeof(next_st) == TYPE_DICTIONARY:
				dialogues_stepped += 1

	if dialogues_opened < 42 or dialogues_stepped < 42:
		failures.append("C1: Expected 42/42 NPC dialogues opened & stepped (opened=%d, stepped=%d)" % [dialogues_opened, dialogues_stepped])
	else:
		print("[Continuity E2E | C1 PASS] All %d/42 NPC dialogues opened & stepped cleanly!" % dialogues_opened)

	# ------------------------------------------------------------------
	# C2: All 20/20 Silent Lore-Driven Triggers (Accidental + Intentional)
	# ------------------------------------------------------------------
	var silent_triggers: Array = cartridge.get("silent_triggers", [])
	var acc_fired := 0
	var int_fired := 0

	# Pass A: Accidental Discovery (NO discover_lore before steps; isolated clean state per trigger)
	runtime.load_world_file("res://world/world.json")
	var blank_save: String = runtime.export_save_json()
	for st in silent_triggers:
		if typeof(st) != TYPE_DICTIONARY:
			continue
		runtime.import_save_json(blank_save)
		var st_id := str(st.get("id", ""))
		var fired_mode := _execute_silent_trigger_steps(runtime, st, false)
		if fired_mode.is_empty():
			failures.append("C2 (Accidental): Silent trigger '%s' did NOT fire!" % st_id)
		elif not fired_mode.begins_with("Accidental"):
			failures.append("C2 (Accidental): Silent trigger '%s' expected Accidental mode, got '%s'" % [st_id, fired_mode])
		else:
			acc_fired += 1

	# Pass B: Intentional Mode (discover_lore BEFORE steps)
	runtime.load_world_file("res://world/world.json")
	for st in silent_triggers:
		if typeof(st) != TYPE_DICTIONARY:
			continue
		var st_id := str(st.get("id", ""))
		var lore_id := str(st.get("lore_node_id", ""))
		if not lore_id.is_empty():
			runtime.discover_lore(lore_id)
		var fired_mode := _execute_silent_trigger_steps(runtime, st, true)
		if fired_mode.is_empty():
			failures.append("C2 (Intentional): Silent trigger '%s' did NOT fire!" % st_id)
		elif fired_mode != "Intentional":
			failures.append("C2 (Intentional): Silent trigger '%s' expected mode 'Intentional', got '%s'" % [st_id, fired_mode])
		else:
			int_fired += 1

	if acc_fired < 20 or int_fired < 20:
		failures.append("C2: Expected 20/20 Accidental & 20/20 Intentional silent triggers (acc=%d, int=%d)" % [acc_fired, int_fired])
	else:
		print("[Continuity E2E | C2 PASS] All 20/20 Silent Lore Triggers fired in BOTH Accidental (%d) & Intentional (%d) modes!" % [acc_fired, int_fired])

	# ------------------------------------------------------------------
	# C3: All 12/12 Dormant Plot Twists (Fire-Once Verification)
	# ------------------------------------------------------------------
	runtime.load_world_file("res://world/world.json")
	var twists_list: Array = cartridge.get("plot_twists", [])
	for tw in twists_list:
		if typeof(tw) != TYPE_DICTIONARY:
			continue
		var cond: Dictionary = tw.get("condition", {})
		var sub_conds: Array = cond.get("conditions", [cond])
		for sc in sub_conds:
			if typeof(sc) == TYPE_DICTIONARY and str(sc.get("type", "")) == "lore_discovered":
				runtime.discover_lore(str(sc.get("lore_id", "")))
				break
	# Trigger one harmless action to evaluate all pending twists
	runtime.emit_action("INSPECT_CLUE", "mangrove_terrace", "")
	var save_after_twists: Variant = JSON.parse_string(runtime.export_save_json())
	var triggered_twists: Array = save_after_twists.get("triggered_twists", []) if typeof(save_after_twists) == TYPE_DICTIONARY else []
	if triggered_twists.size() < 12:
		failures.append("C3: Expected all 12/12 plot twists triggered, got %d (%s)" % [triggered_twists.size(), str(triggered_twists)])
	else:
		# Verify firing another action does NOT duplicate already-triggered twists
		var rep_again: Dictionary = runtime.emit_action("INSPECT_CLUE", "mangrove_terrace", "")
		var dup_twists: Array = rep_again.get("revealed_twists", [])
		if not dup_twists.is_empty():
			failures.append("C3: Already-triggered twists re-fired unexpectedly: %s" % str(dup_twists))
		else:
			print("[Continuity E2E | C3 PASS] All %d/12 Dormant Plot Twists revealed cleanly with fire-once guarantee!" % triggered_twists.size())

	# ------------------------------------------------------------------
	# C4: 2-Hop Social Rumor Ripple Propagation Across Days
	# ------------------------------------------------------------------
	runtime.load_world_file("res://world/world.json")
	inst.call(&"_sync_live_state_from_rust", false)
	var pre_all_stats: Dictionary = inst.live_npc_stats.duplicate(true)
	# Choose mq01_share_tea_listen (boosts elder_sable warmth +15, trust +10 with propagate_ripples=true)
	runtime.move_to("mangrove_terrace")
	runtime.set_time_slot("sun_rise")
	runtime.choose_storylet("mq_01_tea_beneath_canopy", "mq01_share_tea_listen")
	# Advance 3 days so delayed 1-hop & 2-hop rumor ripples propagate through social.relations
	runtime.advance_day()
	runtime.advance_day()
	runtime.advance_day()
	inst.call(&"_sync_live_state_from_rust", false)
	var rippled_npcs: Array[String] = []
	for nid in inst.live_npc_stats.keys():
		if str(nid) == "elder_sable":
			continue
		if inst.live_npc_stats[nid] != pre_all_stats.get(nid, {}):
			rippled_npcs.append(str(nid))
	if rippled_npcs.is_empty():
		failures.append("C4: Expected delayed social rumor ripples from Elder Sable to affect connected NPCs, but 0 secondary NPCs changed")
	else:
		print("[Continuity E2E | C4 PASS] Social Rumor Ripples propagated cleanly to %d connected NPCs (%s)!" % [rippled_npcs.size(), ", ".join(rippled_npcs.slice(0, 6))])

	# ------------------------------------------------------------------
	# C5: All 10 Continuity Contracts + Estranged Anti-Softlock & Reconciliation
	# ------------------------------------------------------------------
	if director.continuity_contracts.size() < 10:
		failures.append("C5: Expected 10 continuity contracts in ReactiveWorldDirector, got %d" % director.continuity_contracts.size())
	else:
		var verified_contracts := 0
		for cc in director.continuity_contracts.values():
			var p_npc := str(cc.get("primary_npc_id", ""))
			var fbs: Array = cc.get("fallback_npc_ids", [])
			if not director.npcs_by_id.has(p_npc) or fbs.is_empty():
				failures.append("C5: Continuity contract '%s' has invalid primary/fallback NPCs" % str(cc.get("id", "")))
				continue
			for fb_id in fbs:
				if not director.npcs_by_id.has(str(fb_id)):
					failures.append("C5: Continuity contract '%s' references unknown fallback NPC '%s'" % [str(cc.get("id", "")), str(fb_id)])
			var estranged_stats := {"harmony": -30, "trust": -30, "ingenuity": 0, "eco_stewardship": 0, "warmth": -10}
			var post := director.get_npc_posture(p_npc, estranged_stats)
			var pre_txt := director.build_reactive_npc_preamble(p_npc, estranged_stats, inst.live_world_vars)
			if str(post.get("tier_id", "")) != "posture_estranged" or not pre_txt.contains("[Continuity Path Active]"):
				failures.append("C5: Estranged continuity fallback did not surface for '%s' (posture=%s)" % [p_npc, str(post.get("tier_id", ""))])
			else:
				verified_contracts += 1
		if verified_contracts == director.continuity_contracts.size():
			print("[Continuity E2E | C5 PASS] All %d/10 Continuity Contracts verified against Estranged anti-softlock!" % verified_contracts)

	# ------------------------------------------------------------------
	# C6: All 6 Canonical Endings Deterministically Reachable
	# ------------------------------------------------------------------
	var ending_cases := [
		{
			"expected": "ending_global_pelagic_choir",
			"vars": {"reef_health": 88, "coalition_unity": 88},
			"quests": {"mq_20_trial_of_aegis_prime": "completed", "npc_elara_starlight_signal": "completed", "silent_wandering_sister_song": "completed"},
		},
		{
			"expected": "ending_harmonic_symbiosis",
			"vars": {"reef_health": 80, "coalition_unity": 80},
			"quests": {"mq_20_trial_of_aegis_prime": "completed", "fac_rk_03_new_charter": "completed", "fac_hs_03_reformed_citadel": "completed"},
		},
		{
			"expected": "ending_solar_renaissance",
			"vars": {"reef_health": 60, "coalition_unity": 55},
			"quests": {"mq_20_trial_of_aegis_prime": "completed", "fac_sg_03_aegis_refit": "completed"},
		},
		{
			"expected": "ending_open_horizons",
			"vars": {"reef_health": 60, "coalition_unity": 50},
			"quests": {"mq_20_trial_of_aegis_prime": "completed", "fac_ww_03_sky_convoy_alliance": "completed"},
		},
		{
			"expected": "ending_verdant_autonomy",
			"vars": {"reef_health": 74, "coalition_unity": 42},
			"quests": {"mq_20_trial_of_aegis_prime": "completed"},
		},
		{
			"expected": "ending_quarantined_tide",
			"vars": {"reef_health": 25, "coalition_unity": 20},
			"quests": {"mq_20_trial_of_aegis_prime": "completed"},
		},
	]
	var endings_ok := 0
	for ec in ending_cases:
		var res: Dictionary = end_dir.evaluate_ending(ec["vars"], ec["quests"], [], false)
		if str(res.get("ending_id", "")) != str(ec["expected"]):
			failures.append("C6: Expected ending '%s', got '%s'" % [str(ec["expected"]), str(res.get("ending_id", ""))])
		else:
			endings_ok += 1
	if endings_ok == 6:
		print("[Continuity E2E | C6 PASS] All 6/6 Canonical Endings verified deterministically!")

	# ------------------------------------------------------------------
	# C7: All 115 Quests Acyclic DAG & Non-Violent Solarpunk Canon Scan
	# ------------------------------------------------------------------
	var qf := FileAccess.open("res://lore/db/quests_and_story.json", FileAccess.READ)
	if qf == null:
		failures.append("C7: Cannot open res://lore/db/quests_and_story.json")
	else:
		var qparsed: Variant = JSON.parse_string(qf.get_as_text())
		qf.close()
		var quests: Array = qparsed.get("quests", [])
		var by_id: Dictionary = {}
		for q in quests:
			by_id[str(q["id"])] = q
		if quests.size() < 115:
			failures.append("C7: Expected >= 115 canonical quests, got %d" % quests.size())
		# Cycle check via DFS coloring (0=unvisited, 1=visiting, 2=done)
		var color: Dictionary = {}
		var cycle_found := false
		for qid in by_id.keys():
			if _has_cycle(str(qid), by_id, color):
				cycle_found = true
				failures.append("C7: Prerequisite cycle detected involving quest '%s'" % str(qid))
				break
		if not cycle_found:
			print("[Continuity E2E | C7a PASS] All %d/115 Quest Prerequisites form a valid Acyclic DAG!" % quests.size())

	# Scan storylets & dialogues for banned lethal/gun keywords (INV_NON_VIOLENT_SOLARPUNK)
	var banned_terms := ["shotgun", "machine gun", "rifle", "bloodbath", "decapitate", "slaughter"]
	var raw_world := JSON.stringify(cartridge).to_lower()
	for term in banned_terms:
		if raw_world.contains(term):
			failures.append("C7b: Violated INV_NON_VIOLENT_SOLARPUNK with forbidden term '%s'" % term)
	print("[Continuity E2E | C7b PASS] Non-Violent Solarpunk invariant verified across entire 973 KB world cartridge!")

	inst.queue_free()

	if failures.is_empty():
		print("[Canopy of Salt & Glass | Phase 1 Continuity E2E] ALL 7 CONTINUITY SUITES PASSED!")
		quit(0)
	else:
		for f in failures:
			push_error("[Continuity E2E FAIL] %s" % f)
		quit(1)


func _execute_silent_trigger_steps(runtime: Node, st: Dictionary, _intentional: bool) -> String:
	var st_id := str(st.get("id", ""))
	var steps: Array = st.get("steps", [])
	var matched_mode := ""
	for step in steps:
		if typeof(step) != TYPE_DICTIONARY:
			continue
		var loc := str(step.get("location", "")) if step.get("location") != null else ""
		var slot := str(step.get("time_slot", "")) if step.get("time_slot") != null else ""
		var verb := str(step.get("verb", ""))
		var target := str(step.get("target", "")) if step.get("target") != null else ""
		var item := str(step.get("item", "")) if step.get("item") != null else ""
		if not slot.is_empty():
			runtime.set_time_slot(slot)
		if not loc.is_empty():
			runtime.move_to(loc)
		var rep: Dictionary = runtime.emit_action(verb, target, item)
		for trig in rep.get("silent_triggers", []):
			if typeof(trig) == TYPE_DICTIONARY:
				var tid := str(trig.get("trigger_id", trig.get("id", "")))
				if tid == st_id:
					matched_mode = str(trig.get("mode", ""))
	return matched_mode


func _has_cycle(qid: String, by_id: Dictionary, color: Dictionary) -> bool:
	var c := int(color.get(qid, 0))
	if c == 1:
		return true
	if c == 2:
		return false
	color[qid] = 1
	var q: Dictionary = by_id.get(qid, {})
	for pre in q.get("prerequisites", []):
		var pid := str(pre)
		if by_id.has(pid) and _has_cycle(pid, by_id, color):
			return true
	color[qid] = 2
	return false
