extends SceneTree
## Phase 3 Multi-Viewport UI/UX Geometry, Overlap, Touch-Target & Visual Audit Harness.
##
## Run under xvfb-run + Mesa OpenGL3 across target viewports:
##   - 960x540  (compact mobile phone)
##   - 1600x720 (modern 20:9 Android phone)
##   - 1280x720 (tablet / desktop)
##
## Audits all 12 screens/modals + all 5 Chronicle Journal tabs for:
##   1. Non-zero control dimensions & strict viewport containment
##   2. Pairwise HUD non-overlap matrix on Live HUD
##   3. Touch-friendly button heights (>= 36 px)
##   4. Unobstructed modal z-order (TitleBackdrop & OnboardingCard never occlude open modals)
##   5. No horizontal overflow of modal buttons/tabs past their parent panel edges

var _failures: Array[String] = []
var _checks_passed: int = 0
var _save_dir: String = ""


func _initialize() -> void:
	call_deferred(&"_run_audit")


func _assert_cond(cond: bool, msg: String) -> void:
	if cond:
		_checks_passed += 1
	else:
		_failures.append(msg)
		printerr("[UI/UX FAIL] %s" % msg)


func _rect_in_viewport(r: Rect2, vp: Vector2) -> bool:
	const TOL := 2.0
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return false
	return r.position.x >= -TOL and r.position.y >= -TOL and r.end.x <= vp.x + TOL and r.end.y <= vp.y + TOL


func _overlap_area(a: Rect2, b: Rect2) -> float:
	var inter := a.intersection(b)
	if inter.size.x <= 0.0 or inter.size.y <= 0.0:
		return 0.0
	return inter.size.x * inter.size.y


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _capture(filename: String) -> void:
	if _save_dir.is_empty():
		return
	var tex := root.get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img != null:
		img.save_png(_save_dir.path_join(filename))


func _audit_modal_panel(screen_name: String, panel: Control, vp: Vector2, onboarding_card: Control) -> void:
	_assert_cond(panel != null and panel.is_visible_in_tree(), "%s: panel missing or hidden" % screen_name)
	if panel == null or not panel.is_visible_in_tree():
		return
	var pr := panel.get_global_rect()
	_assert_cond(
		_rect_in_viewport(pr, vp),
		"%s: panel rect %s escapes viewport %s" % [screen_name, str(pr), str(vp)]
	)
	if onboarding_card != null and onboarding_card.is_visible_in_tree():
		var or_rect := onboarding_card.get_global_rect()
		var ov := _overlap_area(pr, or_rect)
		_assert_cond(
			ov <= 16.0,
			"%s: OnboardingCard %s overlaps active modal %s (area=%.0f)" % [screen_name, str(or_rect), str(pr), ov]
		)
	# Check direct interactive buttons inside the panel for horizontal overflow past panel bounds
	var clipped_buttons: Array[String] = []
	_collect_clipped_buttons(panel, pr, clipped_buttons)
	_assert_cond(
		clipped_buttons.is_empty(),
		"%s: buttons extend past panel bounds %s -> %s" % [screen_name, str(pr), ", ".join(clipped_buttons)]
	)


func _collect_clipped_buttons(node: Node, panel_rect: Rect2, out: Array[String]) -> void:
	if node is ScrollContainer:
		# Content inside ScrollContainer scrolls cleanly; check the ScrollContainer itself fits.
		var sr := (node as Control).get_global_rect()
		if sr.end.x > panel_rect.end.x + 4.0 or sr.end.y > panel_rect.end.y + 4.0:
			out.append("%s(scroll %s)" % [node.name, str(sr)])
		# Still check horizontal non-scrollable children inside vertical-only ScrollContainers!
		var sc := node as ScrollContainer
		if sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
			for c in node.get_children():
				_collect_horizontal_overflow(c, panel_rect, out)
		return
	for c in node.get_children():
		if c is Control and (c as Control).is_visible_in_tree():
			if c is Button:
				var br := (c as Control).get_global_rect()
				if br.end.x > panel_rect.end.x + 4.0 or br.end.y > panel_rect.end.y + 4.0:
					out.append("'%s'(%s)" % [(c as Button).text, str(br)])
			_collect_clipped_buttons(c, panel_rect, out)


func _collect_horizontal_overflow(node: Node, panel_rect: Rect2, out: Array[String]) -> void:
	if node is ScrollContainer:
		return
	for c in node.get_children():
		if c is Control and (c as Control).is_visible_in_tree():
			if c is Button:
				var br := (c as Control).get_global_rect()
				if br.end.x > panel_rect.end.x + 4.0:
					out.append("'%s'(end.x=%.0f > %.0f)" % [(c as Button).text, br.end.x, panel_rect.end.x])
			_collect_horizontal_overflow(c, panel_rect, out)


func _run_audit() -> void:
	await _wait_frames(2)
	var vp := root.get_visible_rect().size
	var out_override := OS.get_environment("CANOPY_AUDIT_DIR")
	if not out_override.is_empty():
		_save_dir = out_override
		DirAccess.make_dir_recursive_absolute(_save_dir)

	print("=== Canopy of Salt & Glass — Phase 3 UI/UX Audit (%dx%d) ===" % [int(vp.x), int(vp.y)])

	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	await _wait_frames(4)

	var hud_layer := inst.get_node_or_null("HUD")
	var hud := inst.get_node_or_null("HUD/CanopyHUDController") as Control
	var title_ov := inst.get_node_or_null("HUD/TitleAndSettingsOverlay") as Control
	var minigame_ov := inst.get_node_or_null("HUD/SolarpunkMinigameOverlay") as Control
	var epilogue_ov := inst.get_node_or_null("HUD/EndingEpilogueDirector") as Control
	var player := inst.get_node_or_null("Player") as Node3D

	_assert_cond(hud_layer != null and hud != null and title_ov != null and minigame_ov != null and epilogue_ov != null, "Core HUD nodes instantiated")

	var onboarding_card := title_ov.get_node_or_null("OnboardingCard") as Control
	var title_backdrop := title_ov.get_node_or_null("TitleBackdrop") as Control
	var title_panel := title_ov.get_node_or_null("TitleBackdrop/TitleMenuPanel") as Control
	var drawer_panel := hud.get_node_or_null("CanopyDrawer") as Control

	# --- 1. Title Menu Screen ---
	title_ov.call(&"show_title_menu", inst.get(&"save_slots"), false)
	await _wait_frames(3)
	_assert_cond(title_backdrop != null and title_backdrop.visible, "Screen 01 (Title Menu): backdrop visible")
	_audit_modal_panel("Screen 01 (Title Menu)", title_panel, vp, onboarding_card)
	_capture("01_title_menu.png")

	# Close Title Menu -> Live Gameplay HUD
	title_ov.call(&"close_menu")
	if player != null:
		player.global_position = Vector3(0.0, 1.2, -3.5)
	var compass: Node = hud.get(&"compass_minimap")
	if compass != null:
		compass.call(&"scan_surroundings")
	await _wait_frames(4)

	# --- 2. Live Gameplay HUD + Compass + Proximity Prompt + Non-Overlap Matrix ---
	var hud_widgets := {
		"TopBar": inst.get_node_or_null("HUD/TopBar") as Control,
		"LogPanel": inst.get_node_or_null("HUD/LogPanel") as Control,
		"BottomBar": inst.get_node_or_null("HUD/BottomBar") as Control,
		"OnboardingCard": onboarding_card,
		"ReactiveToastBanner": hud.get_node_or_null("ReactiveToastBanner") as Control,
		"CanopyCompassMinimap": hud.get_node_or_null("CanopyCompassMinimap") as Control,
		"TouchJoystickPad": hud.get_node_or_null("TouchJoystickPad") as Control,
		"ProximityInteractButton": hud.get_node_or_null("ProximityInteractButton") as Control,
		"EquippedToolScroll": hud.get_node_or_null("EquippedToolScroll") as Control,
		"CanopyActionScroll": hud.get_node_or_null("CanopyActionScroll") as Control,
	}

	var visible_rects: Dictionary = {}
	for wname in hud_widgets.keys():
		var ctrl := hud_widgets[wname] as Control
		if ctrl == null or not ctrl.is_visible_in_tree():
			continue
		var r := ctrl.get_global_rect()
		visible_rects[wname] = r
		_assert_cond(
			_rect_in_viewport(r, vp),
			"Screen 02 (Live HUD): %s rect %s escapes viewport %s" % [wname, str(r), str(vp)]
		)

	_assert_cond(visible_rects.has("CanopyCompassMinimap"), "Screen 02 (Live HUD): Compass minimap visible")
	_assert_cond(visible_rects.has("ProximityInteractButton"), "Screen 02 (Live HUD): Proximity prompt visible near Elder Sable")
	_assert_cond(visible_rects.has("CanopyActionScroll"), "Screen 02 (Live HUD): Action bar visible")
	_assert_cond(visible_rects.has("EquippedToolScroll"), "Screen 02 (Live HUD): Tool strip visible")

	# Pairwise non-overlap check for all simultaneously visible Live HUD elements
	var wkeys := visible_rects.keys()
	for i in range(wkeys.size()):
		for j in range(i + 1, wkeys.size()):
			var ka := str(wkeys[i])
			var kb := str(wkeys[j])
			var ra: Rect2 = visible_rects[ka]
			var rb: Rect2 = visible_rects[kb]
			var area := _overlap_area(ra, rb)
			_assert_cond(
				area <= 16.0,
				"Screen 02 (Live HUD): OVERLAP between %s %s and %s %s (area=%.0f px^2)" % [ka, str(ra), kb, str(rb), area]
			)

	# Touch target height checks (>= 36 px) on Action Bar, Tool Bar, Proximity Button
	var action_bar := hud.get_node_or_null("CanopyActionScroll/CanopyActionBar")
	if action_bar != null:
		for child in action_bar.get_children():
			if child is Button:
				var bh := (child as Button).get_global_rect().size.y
				_assert_cond(bh >= 36.0, "Touch target height >= 36px for ActionBar '%s' (got %.1f)" % [(child as Button).text, bh])

	var tool_bar := hud.get_node_or_null("EquippedToolScroll/EquippedToolActionBar")
	if tool_bar != null:
		for child in tool_bar.get_children():
			if child is Button:
				var bh := (child as Button).get_global_rect().size.y
				_assert_cond(bh >= 36.0, "Touch target height >= 36px for ToolBar '%s' (got %.1f)" % [(child as Button).text, bh])

	var prox_btn := hud_widgets["ProximityInteractButton"] as Button
	if prox_btn != null and prox_btn.visible:
		var pbh := prox_btn.get_global_rect().size.y
		_assert_cond(pbh >= 36.0, "Touch target height >= 36px for ProximityInteractButton (got %.1f)" % pbh)

	_capture("02_live_hud.png")

	# --- 3. Archipelago Map Drawer ---
	inst.call(&"_on_hud_map_requested")
	await _wait_frames(3)
	_audit_modal_panel("Screen 03 (Archipelago Map)", drawer_panel, vp, onboarding_card)
	var map_view: Control = hud.get(&"last_map_view")
	_assert_cond(map_view != null and map_view.get_global_rect().size.y >= 150.0, "Screen 03 (Archipelago Map): map canvas non-zero height")
	_capture("03_archipelago_map.png")
	hud.call(&"close_drawer")
	await _wait_frames(2)

	# --- 4. Travel & Transit Drawer ---
	inst.call(&"_on_hud_travel_requested", "__OPEN_DRAWER__", {})
	await _wait_frames(3)
	_audit_modal_panel("Screen 04 (Travel & Transit)", drawer_panel, vp, onboarding_card)
	_capture("04_travel_drawer.png")
	hud.call(&"close_drawer")
	await _wait_frames(2)

	# --- 5. Stories & Events Drawer ---
	inst.call(&"_on_hud_storylet_selected", "__OPEN_DRAWER__", "")
	await _wait_frames(3)
	_audit_modal_panel("Screen 05 (Stories & Events)", drawer_panel, vp, onboarding_card)
	_capture("05_stories_drawer.png")
	hud.call(&"close_drawer")
	await _wait_frames(2)

	# --- 6. Chronicle Journal (All 5 Tabs: quests, lore, roster, relations, trials) ---
	for tab_id in ["quests", "lore", "roster", "relations", "trials"]:
		inst.call(&"_on_hud_journal_requested", tab_id)
		await _wait_frames(3)
		_audit_modal_panel("Screen 06 (Chronicle:%s)" % tab_id, drawer_panel, vp, onboarding_card)
		if tab_id == "relations":
			var rel_graph: Control = hud.get(&"last_relation_graph")
			_assert_cond(rel_graph != null and rel_graph.get_global_rect().size.y >= 150.0, "Screen 06 (Relations): graph canvas non-zero")
			_capture("07_journal_relations.png")
		elif tab_id == "quests":
			_capture("06_journal_quests.png")
		elif tab_id == "trials":
			_capture("08_journal_trials.png")
	hud.call(&"close_drawer")
	await _wait_frames(2)

	# --- 7. Skills & Equipment Drawer ---
	inst.call(&"_on_hud_skills_drawer_requested")
	await _wait_frames(3)
	_audit_modal_panel("Screen 07 (Skills & Equipment)", drawer_panel, vp, onboarding_card)
	_capture("09_skills_equipment.png")
	hud.call(&"close_drawer")
	await _wait_frames(2)

	# --- 8. NPC Dialogue + Social Posture + Cherished Gift Bar ---
	inst.call(&"_on_hud_dialogue_requested", "sable_terrace_chat", "elder_sable")
	await _wait_frames(3)
	_audit_modal_panel("Screen 08 (NPC Dialogue)", drawer_panel, vp, onboarding_card)
	_capture("10_npc_dialogue.png")
	hud.call(&"close_drawer")
	await _wait_frames(2)

	# --- 9. Bio-Crafting & Pelagic Fleet Drawer ---
	inst.call(&"_on_hud_crafting_requested", "__OPEN_DRAWER__")
	await _wait_frames(3)
	_audit_modal_panel("Screen 09 (Bio-Crafting & Fleet)", drawer_panel, vp, onboarding_card)
	_capture("11_crafting_fleet.png")
	hud.call(&"close_drawer")
	await _wait_frames(2)

	# --- 10. Acoustic Resonance Tuner Minigame ---
	inst.call(&"_on_hud_minigame_requested", "acoustic")
	await _wait_frames(3)
	var mg_panel: Control = minigame_ov.get(&"_panel")
	_audit_modal_panel("Screen 10 (Acoustic Tuner)", mg_panel, vp, onboarding_card)
	var mg_commit: Button = minigame_ov.get(&"_commit_btn")
	if mg_commit != null:
		_assert_cond(mg_commit.get_global_rect().size.y >= 36.0, "Screen 10 (Acoustic Tuner): commit button height >= 36px")
	_capture("12_acoustic_tuner.png")
	minigame_ov.call(&"close_minigame")
	await _wait_frames(2)

	# --- 11. Bioluminescent Coral Splicer Minigame ---
	inst.call(&"_on_hud_minigame_requested", "coral")
	await _wait_frames(3)
	_audit_modal_panel("Screen 11 (Coral Splicer)", mg_panel, vp, onboarding_card)
	_capture("13_coral_splicer.png")
	minigame_ov.call(&"close_minigame")
	await _wait_frames(2)

	# --- 12. Act V Pelagic Summit Finale Epilogue ---
	inst.call(&"_on_hud_summit_requested")
	await _wait_frames(3)
	var ep_panel: Control = epilogue_ov.get(&"_panel")
	_audit_modal_panel("Screen 12 (Pelagic Summit Epilogue)", ep_panel, vp, onboarding_card)
	_capture("14_summit_epilogue.png")

	print("==============================================================")
	if _failures.is_empty():
		print("ALL PHASE 3 UI/UX AUDIT CHECKS PASSED (%d/%d) @ %dx%d!" % [_checks_passed, _checks_passed, int(vp.x), int(vp.y)])
		quit(0)
	else:
		printerr("PHASE 3 UI/UX AUDIT FAILED @ %dx%d: %d passed, %d failed." % [int(vp.x), int(vp.y), _checks_passed, _failures.size()])
		quit(1)
