extends Node3D
## Standalone Entry Scene Controller for Canopy of Salt & Glass.
## Wires the native Rust ChronicleRuntime, InnerCanopyWorld + ArchipelagoRegionBuilder
## (all 8 regions / 38 zones), surfacing Archive Whale Cetacea-IX, CanopyPlayerController
## (solar-wing gliding + thermal updrafts + diving), AcousticChimeSynth, mobile
## CanopyHUDController, ReactiveWorldDirector, and all 4 Tier-3 Gameplay Modules.

const WORLD_PATH := "res://world/world.json"
const INNER_CANOPY_3D_ZONES := [
	"mangrove_terrace",
	"glass_spire_rooftops",
	"luminous_kelp_reef",
	"sunken_atrium",
	"cetacea_surfacing_berth",
]

@onready var title_label: Label = $HUD/TopBar/TitleLabel
@onready var status_label: Label = $HUD/TopBar/StatusLabel
@onready var log_box: RichTextLabel = $HUD/LogPanel/LogText
@onready var patron_button: Button = $HUD/BottomBar/PatronButton
@onready var world_env: WorldEnvironment = $Environment/WorldEnvironment
@onready var sun_light: DirectionalLight3D = $Environment/SunLight
@onready var water_plane: MeshInstance3D = $Environment/WaterPlane
@onready var player_body: CanopyPlayerController = $Player

var reactive_director: ReactiveWorldDirector
var player_progression: PlayerSkillsAndEquipment
var trials_milestones: SolarpunkTrialsAndMilestones
var weather_director: EnvironmentWeatherDirector
var inner_canopy: InnerCanopyWorld
var outer_regions: ArchipelagoRegionBuilder
var world_vfx: WorldVFXManager
var acoustic_synth: AcousticChimeSynth
var save_slots: SaveSlotManager
var title_overlay: TitleAndSettingsOverlay
var ending_director: EndingEpilogueDirector
var minigame_overlay: SolarpunkMinigameOverlay
var canopy_hud: CanopyHUDController
var mod_skiff_glider: ModSkiffAndGlider
var mod_diving_salvage: ModDivingSalvage
var mod_bio_crafting: ModBioCrafting
var mod_ecology_web: ModEcologyWeb

var current_location_id: String = "mangrove_terrace"
var cached_world_vars: Dictionary = {}
var live_world_vars: Dictionary = {}
var live_npc_stats: Dictionary = {}
var live_discovered_lore: Array = []
var live_quests: Dictionary = {}
var live_triggered_twists: Array = []
var live_journal: Array = []
var dialogue_by_npc: Dictionary = {}
var player_inventory: Array[String] = []
var _last_outer_mutation_sig: String = ""
var _talked_sable: bool = false
var _visited_spires: bool = false


func _ready() -> void:
	reactive_director = ReactiveWorldDirector.new()
	reactive_director.name = "ReactiveWorldDirector"
	add_child(reactive_director)

	player_progression = PlayerSkillsAndEquipment.new()
	player_progression.name = "PlayerSkillsAndEquipment"
	player_progression.progression_changed.connect(_apply_progression_to_world)
	player_progression.skill_unlocked.connect(func(_sid: String, sname: String):
		log_box.append_text("[color=#a3f7bf][Skill Unlocked] %s[/color]\n" % sname)
		if acoustic_synth != null:
			acoustic_synth.play_lore_awakened()
		if canopy_hud != null:
			canopy_hud.show_toast("Skill Learned: %s" % sname, 3.0)
		if trials_milestones != null and player_progression.unlocked_skills.size() >= 3:
			trials_milestones.unlock_milestone("ms_skill_specialist")
	)
	add_child(player_progression)

	trials_milestones = SolarpunkTrialsAndMilestones.new()
	trials_milestones.name = "SolarpunkTrialsAndMilestones"
	trials_milestones.set_player_tracker(player_body)
	trials_milestones.trial_started.connect(func(_tid: String, ttitle: String, tgt: int):
		log_box.append_text("[color=#ffd166][Trial Started] %s (%d checkpoints)[/color]\n" % [ttitle, tgt])
		if canopy_hud != null:
			canopy_hud.show_toast("Trial Active: %s (%d)" % [ttitle, tgt], 3.0)
	)
	trials_milestones.trial_completed.connect(_on_trial_completed)
	trials_milestones.milestone_unlocked.connect(func(_mid: String, mtitle: String):
		log_box.append_text("[color=#ffd166][b][Milestone Unlocked][/b] %s[/color]\n" % mtitle)
		if canopy_hud != null:
			canopy_hud.show_toast("Milestone Unlocked: %s" % mtitle, 3.2)
	)
	add_child(trials_milestones)

	weather_director = EnvironmentWeatherDirector.new()
	weather_director.name = "EnvironmentWeatherDirector"
	weather_director.weather_changed.connect(func(_wid: String, wlabel: String):
		log_box.append_text("[color=#9bf6ff][Weather Shift] %s[/color]\n" % wlabel)
		if canopy_hud != null:
			canopy_hud.show_toast("Weather Shift: %s" % wlabel, 2.8)
	)
	add_child(weather_director)

	save_slots = SaveSlotManager.new()
	save_slots.name = "SaveSlotManager"
	add_child(save_slots)

	acoustic_synth = AcousticChimeSynth.new()
	acoustic_synth.name = "AcousticChimeSynth"
	add_child(acoustic_synth)

	inner_canopy = InnerCanopyWorld.new()
	inner_canopy.name = "InnerCanopyWorld"
	inner_canopy.interactable_activated.connect(_on_3d_interactable_activated)
	add_child(inner_canopy)

	outer_regions = ArchipelagoRegionBuilder.new()
	outer_regions.name = "ArchipelagoRegionBuilder"
	outer_regions.interactable_activated.connect(_on_3d_interactable_activated)
	add_child(outer_regions)

	world_vfx = WorldVFXManager.new()
	world_vfx.name = "WorldVFXManager"
	add_child(world_vfx)

	canopy_hud = CanopyHUDController.new()
	canopy_hud.name = "CanopyHUDController"
	canopy_hud.location_travel_requested.connect(_on_hud_travel_requested)
	canopy_hud.dialogue_requested.connect(_on_hud_dialogue_requested)
	canopy_hud.dialogue_option_chosen.connect(_on_hud_dialogue_option_chosen)
	canopy_hud.gift_offered.connect(_on_hud_gift_offered)
	canopy_hud.storylet_choice_selected.connect(_on_hud_storylet_selected)
	canopy_hud.crafting_requested.connect(_on_hud_crafting_requested)
	canopy_hud.encounter_resolve_requested.connect(_on_hud_encounter_resolve)
	canopy_hud.map_requested.connect(_on_hud_map_requested)
	canopy_hud.journal_requested.connect(_on_hud_journal_requested)
	canopy_hud.skills_drawer_requested.connect(_on_hud_skills_drawer_requested)
	canopy_hud.skill_unlock_requested.connect(_on_hud_skill_unlock_requested)
	canopy_hud.equip_item_requested.connect(_on_hud_equip_item_requested)
	canopy_hud.tool_action_requested.connect(_on_hud_tool_action_requested)
	canopy_hud.summit_epilogue_requested.connect(_on_hud_summit_requested)
	canopy_hud.minigame_requested.connect(_on_hud_minigame_requested)
	canopy_hud.skiff_toggle_requested.connect(_on_hud_skiff_toggle)
	canopy_hud.pause_menu_requested.connect(func(): title_overlay.show_title_menu(save_slots, true))
	canopy_hud.jump_or_glide_pressed.connect(_on_hud_jump_or_glide)
	canopy_hud.joystick_moved.connect(_on_hud_joystick_moved)
	canopy_hud.drawer_visibility_changed.connect(func(_open: bool): _sync_modal_onboarding_visibility())
	$HUD.add_child(canopy_hud)
	if player_body != null:
		canopy_hud.bind_compass_player(player_body)

	ending_director = EndingEpilogueDirector.new()
	ending_director.name = "EndingEpilogueDirector"
	ending_director.free_sail_requested.connect(func():
		log_box.append_text("[color=#ffd166][Pelagic Summit] Continuing Post-Summit Free Sail across the Pelagic Crown![/color]\n")
		if canopy_hud != null:
			canopy_hud.show_toast("Post-Summit Free Sail Active", 2.5)
	)
	ending_director.new_voyage_plus_requested.connect(_on_new_voyage_plus_requested)
	ending_director.visibility_changed.connect(_sync_modal_onboarding_visibility)
	$HUD.add_child(ending_director)

	minigame_overlay = SolarpunkMinigameOverlay.new()
	minigame_overlay.name = "SolarpunkMinigameOverlay"
	minigame_overlay.acoustic_tuning_completed.connect(_on_acoustic_tuning_completed)
	minigame_overlay.coral_splicing_completed.connect(_on_coral_splicing_completed)
	minigame_overlay.visibility_changed.connect(_sync_modal_onboarding_visibility)
	$HUD.add_child(minigame_overlay)

	title_overlay = TitleAndSettingsOverlay.new()
	title_overlay.name = "TitleAndSettingsOverlay"
	title_overlay.new_voyage_requested.connect(_on_new_voyage_requested)
	title_overlay.continue_voyage_requested.connect(_on_continue_voyage_requested)
	title_overlay.save_slot_requested.connect(_on_save_slot_requested)
	title_overlay.load_slot_requested.connect(_on_load_slot_requested)
	title_overlay.audio_volumes_changed.connect(func(c: float, a: float):
		if acoustic_synth != null:
			acoustic_synth.set_volumes(c, a)
	)
	title_overlay.quality_tier_changed.connect(_on_quality_tier_changed)
	$HUD.add_child(title_overlay)

	if player_body != null:
		player_body.glide_state_changed.connect(func(g: bool):
			if g and acoustic_synth != null:
				acoustic_synth.play_wing_whoosh()
			if canopy_hud != null:
				canopy_hud.update_glide_badge(g, player_body.is_submerged_zone)
		)
		player_body.vehicle_mode_changed.connect(func(mode: String):
			if canopy_hud != null:
				canopy_hud.update_vehicle_badge(mode)
		)
		player_body.thermal_entered.connect(func(tid: String):
			if acoustic_synth != null:
				acoustic_synth.play_wing_whoosh()
			if player_progression != null:
				player_progression.award_xp_for_source("GLIDE_THERMAL")
			log_box.append_text("[color=#9bf6ff]Caught sunlit thermal updraft (%s)![/color]\n" % tid)
		)

	mod_skiff_glider = ModSkiffAndGlider.new()
	mod_diving_salvage = ModDivingSalvage.new()
	mod_bio_crafting = ModBioCrafting.new()
	mod_ecology_web = ModEcologyWeb.new()
	add_child(mod_skiff_glider)
	add_child(mod_diving_salvage)
	add_child(mod_bio_crafting)
	add_child(mod_ecology_web)

	ChronicleRuntime.world_loaded.connect(_on_world_loaded)
	ChronicleRuntime.action_reported.connect(_on_action_reported)
	ChronicleRuntime.time_changed.connect(_on_time_changed)
	ChronicleRuntime.silent_lore_awakened.connect(_on_silent_lore_awakened)
	ChronicleRuntime.plot_twist_revealed.connect(_on_plot_twist_revealed)
	EthicalMonetization.patron_status_changed.connect(_update_patron_button)

	$HUD/BottomBar/NextSlotButton.pressed.connect(func(): ChronicleRuntime.advance_time_slot())
	$HUD/BottomBar/NextDayButton.pressed.connect(func(): ChronicleRuntime.advance_day())
	patron_button.pressed.connect(func(): EthicalMonetization.purchase_remove_ads_forever())

	_update_patron_button(EthicalMonetization.is_patron)
	ChronicleRuntime.load_world_file(WORLD_PATH)
	if DisplayServer.get_name() != "headless":
		title_overlay.show_title_menu(save_slots, false)


func _on_world_loaded(world_id: String, manifest: Dictionary) -> void:
	current_location_id = str(manifest.get("starting_location", "mangrove_terrace"))
	cached_world_vars.clear()
	live_world_vars.clear()
	live_npc_stats.clear()
	for wv in manifest.get("world_vars", []):
		if typeof(wv) == TYPE_DICTIONARY and wv.has("id"):
			cached_world_vars[str(wv["id"])] = wv.get("initial")
			live_world_vars[str(wv["id"])] = wv.get("initial")

	player_inventory.clear()
	for item_id in manifest.get("starting_items", []):
		player_inventory.append(str(item_id))

	dialogue_by_npc.clear()
	for dlg in ChronicleRuntime.cartridge_preview.get("dialogues", []):
		if typeof(dlg) == TYPE_DICTIONARY and dlg.has("npc_id") and dlg.has("id"):
			dialogue_by_npc[str(dlg["npc_id"])] = str(dlg["id"])

	title_label.text = "%s (3400 CE)" % str(manifest.get("title", world_id))
	var mode := "Native Rust GDExtension" if ChronicleRuntime.is_native_rust_active() else "Preview"
	var loc_count: int = manifest.get("locations", []).size()
	log_box.clear()
	log_box.append_text("[b]%s[/b] (%s)\n[b]Modules:[/b] %s\n[b]Pelagic Crown:[/b] %d zones | %d transit routes | All 8 Regions playable in 3D\n" % [
		manifest.get("title", world_id),
		mode,
		", ".join(manifest.get("enabled_modules", [])),
		loc_count,
		reactive_director.transit_routes.size(),
	])
	_sync_live_state_from_rust(false)
	_sync_player_to_location(current_location_id)
	_apply_progression_to_world()
	_refresh_status_bar()


func _sync_live_state_from_rust(log_deltas: bool = true) -> void:
	if not ChronicleRuntime.is_native_rust_active():
		return
	var raw := ChronicleRuntime.export_save_json()
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	var prev_vars := live_world_vars.duplicate(true)
	var prev_stats := live_npc_stats.duplicate(true)
	var prev_lore := live_discovered_lore.duplicate()
	var prev_quests := live_quests.duplicate(true)

	# 1. Sync World Variables
	var new_vars: Dictionary = parsed.get("world_vars", {})
	for k in new_vars.keys():
		var val: Variant = new_vars[k]
		if typeof(val) == TYPE_FLOAT and is_equal_approx(val, round(val)):
			val = int(round(val))
		if log_deltas and prev_vars.has(k) and prev_vars[k] != val:
			log_box.append_text("[color=#7bdff2][World Shift] %s: %s -> %s[/color]\n" % [str(k), str(prev_vars[k]), str(val)])
		live_world_vars[str(k)] = val
		cached_world_vars[str(k)] = val

	# 2. Sync Live NPC Social Stats (all 5 axes across all 42 NPCs)
	var new_stats: Dictionary = parsed.get("npc_stats", {})
	var net_social_delta := 0
	for npc_id in new_stats.keys():
		var raw_axes: Variant = new_stats[npc_id]
		if typeof(raw_axes) != TYPE_DICTIONARY:
			continue
		var clean_axes: Dictionary = {}
		for ax in raw_axes.keys():
			clean_axes[str(ax)] = int(round(float(raw_axes[ax])))
		if log_deltas and prev_stats.has(npc_id):
			var old_axes: Dictionary = prev_stats[npc_id]
			var diffs: Array[String] = []
			for ax in clean_axes.keys():
				var delta := int(clean_axes[ax]) - int(old_axes.get(ax, 0))
				if delta != 0:
					diffs.append("%s %+d" % [ax, delta])
					net_social_delta += delta
			if not diffs.is_empty():
				var nrec: Dictionary = reactive_director.npcs_by_id.get(npc_id, {})
				var nname := str(nrec.get("name", npc_id))
				var old_tier := str(reactive_director.get_npc_posture(npc_id, old_axes).get("tier_id", ""))
				var new_posture := reactive_director.get_npc_posture(npc_id, clean_axes)
				var new_tier := str(new_posture.get("tier_id", ""))
				var tier_note := ""
				if old_tier != new_tier:
					tier_note = " -> Posture: %s" % new_tier.replace("posture_", "").replace("_", " ").capitalize()
					if canopy_hud != null:
						canopy_hud.show_toast("Social Shift: %s is now %s" % [nname, new_tier.replace("posture_", "").replace("_", " ").capitalize()])
				log_box.append_text("[color=#ffd6a5][Social Shift] %s (%s)%s[/color]\n" % [nname, ", ".join(diffs), tier_note])
		live_npc_stats[str(npc_id)] = clean_axes

	if log_deltas and net_social_delta != 0 and acoustic_synth != null:
		acoustic_synth.play_social_chime(net_social_delta > 0)

	# 3. Sync Lore, Quests, Twists, Journal & Inventory
	live_discovered_lore = parsed.get("discovered_lore", [])
	live_quests = parsed.get("quests", {})
	live_triggered_twists = parsed.get("triggered_twists", [])
	live_journal = parsed.get("journal", [])

	var newly_acquired: Array[String] = []
	for item in parsed.get("inventory", []):
		var iid := str(item)
		if not (iid in player_inventory):
			player_inventory.append(iid)
			newly_acquired.append(iid)

	# Award XP for newly discovered lore / newly completed quests & auto-equip upgraded gear
	if player_progression != null:
		if log_deltas:
			for lid in live_discovered_lore:
				if not (lid in prev_lore):
					player_progression.award_xp_for_source("DISCOVER_LORE")
			for qid in live_quests.keys():
				var qstate := str(live_quests[qid])
				if qstate == "completed" and str(prev_quests.get(qid, "")) != "completed":
					player_progression.award_xp_for_source("COMPLETE_QUEST")
		if not newly_acquired.is_empty():
			var upgraded := player_progression.auto_equip_upgrades(player_inventory)
			for eq_id in upgraded:
				var eq_name := str(mod_bio_crafting.items_by_id.get(eq_id, {}).get("name", eq_id)) if mod_bio_crafting != null else eq_id
				log_box.append_text("[color=#a3f7bf][Gear Auto-Equipped] %s[/color]\n" % eq_name)
				if canopy_hud != null and log_deltas:
					canopy_hud.show_toast("Equipped Upgrade: %s" % eq_name, 3.0)

	# 4. Apply Live Visual Mutations to 3D World, Water Shader, Weather, VFX, Adaptive Music & Onboarding
	_apply_live_world_visuals()
	_refresh_onboarding()


func _apply_progression_to_world() -> void:
	if player_progression == null:
		return
	var mods := player_progression.get_computed_modifiers()
	if player_body != null:
		player_body.apply_skill_and_equipment_modifiers(mods)
		player_body.sync_equipped_gear_visuals(player_progression.equipped_by_slot)
	if canopy_hud != null:
		canopy_hud.update_skills_badge(player_progression.get_courier_level(), player_progression.get_available_skill_points())
		canopy_hud.update_tool_action_strip(player_progression.get_active_tool_actions())


func _apply_live_world_visuals() -> void:
	var blight := bool(live_world_vars.get("kelp_blight_active", false))
	var reef_hp := int(live_world_vars.get("reef_health", 65))
	var loc_meta: Dictionary = reactive_director.locations_by_id.get(current_location_id, {})
	var region_id := str(loc_meta.get("region_id", "inner_canopy"))

	if water_plane != null and water_plane.material_override is ShaderMaterial:
		var wmat := water_plane.material_override as ShaderMaterial
		wmat.set_shader_parameter(&"reef_vitality", clampf(float(reef_hp) / 100.0, 0.0, 1.0))
		wmat.set_shader_parameter(&"blight_intensity", 1.0 if blight else 0.0)

	if weather_director != null:
		var anchor := player_body.global_position if player_body != null else Vector3.ZERO
		weather_director.update_weather(
			region_id,
			ChronicleRuntime.current_time_slot,
			live_world_vars,
			world_env,
			water_plane,
			anchor
		)

	if world_vfx != null:
		world_vfx.sync_ecology_vfx(reef_hp, blight)
	if acoustic_synth != null:
		acoustic_synth.set_ecological_music_mood(reef_hp, blight)

	if inner_canopy != null:
		if bool(live_world_vars.get("archive_whale_surfaced", false)) and not inner_canopy.is_whale_surfaced():
			inner_canopy.surface_archive_whale()
		inner_canopy.set_kelp_blight_visual(blight)
		if not blight:
			inner_canopy.set_reef_bleaching_visual(reef_hp <= 45)

	var npc_colors: Dictionary = {}
	for npc_id in live_npc_stats.keys():
		var posture := reactive_director.get_npc_posture(npc_id, live_npc_stats[npc_id])
		npc_colors[npc_id] = reactive_director.get_posture_color(str(posture.get("tier_id", "posture_cordial")))
	if inner_canopy != null:
		inner_canopy.update_npc_posture_colors(npc_colors)
	if outer_regions != null:
		outer_regions.update_npc_posture_colors(npc_colors)

	# Rebuild outer stage if major regional mutation flipped while standing in an outer zone
	var mut_sig := "%s|%s|%s" % [
		str(int(live_world_vars.get("syndicate_pressure", 60)) <= 30),
		str(bool(live_world_vars.get("kelp_blight_active", false))),
		str(int(live_world_vars.get("reef_health", 65)) <= 45),
	]
	if mut_sig != _last_outer_mutation_sig:
		_last_outer_mutation_sig = mut_sig
		if not (current_location_id in INNER_CANOPY_3D_ZONES) and outer_regions != null and outer_regions.active_location_id == current_location_id:
			_rebuild_outer_stage(current_location_id)
			outer_regions.update_npc_posture_colors(npc_colors)


func _refresh_onboarding() -> void:
	if title_overlay == null:
		return
	var read_buoy := "diver_nursery_buoy" in live_discovered_lore
	var whale_up := bool(live_world_vars.get("archive_whale_surfaced", false))
	title_overlay.update_onboarding_progress(_talked_sable, read_buoy, _visited_spires, whale_up)


func get_live_npc_stats(npc_id: String) -> Dictionary:
	if live_npc_stats.has(npc_id):
		return live_npc_stats[npc_id]
	var npc_rec: Dictionary = reactive_director.npcs_by_id.get(npc_id, {})
	return npc_rec.get("initial_stats", {})


func offer_reconciliation_gift(npc_id: String, item_id: String) -> Dictionary:
	var rep := ChronicleRuntime.emit_action("GIVE_GIFT", npc_id, item_id)
	if player_progression != null:
		player_progression.award_xp_for_source("GIVE_GIFT")
	_sync_live_state_from_rust(true)
	_refresh_status_bar()
	return rep


func _on_time_changed(_day: int, slot: String) -> void:
	_apply_atmosphere_for_slot(slot)
	_sync_live_state_from_rust(true)
	if not (current_location_id in INNER_CANOPY_3D_ZONES):
		_rebuild_outer_stage(current_location_id)
		_apply_live_world_visuals()
	_refresh_status_bar()


func _refresh_status_bar() -> void:
	var day := ChronicleRuntime.current_day
	var slot := ChronicleRuntime.current_time_slot
	var npcs := ChronicleRuntime.get_scheduled_npcs_for_location(current_location_id)
	var routes := reactive_director.get_available_transit_routes(current_location_id, slot, live_world_vars)
	var storylets := ChronicleRuntime.available_storylets()
	var loc_meta: Dictionary = reactive_director.locations_by_id.get(current_location_id, {})
	var weather_tag := weather_director.current_weather_label if weather_director != null else "Clear"
	status_label.text = "%s | Day %d (%s) | %s | Reef: %d | NPCs: %d | Transit: %d" % [
		str(loc_meta.get("name", current_location_id)),
		day,
		slot,
		weather_tag,
		int(live_world_vars.get("reef_health", 65)),
		npcs.size(),
		routes.size(),
	]
	if canopy_hud != null:
		canopy_hud.update_events_badge(storylets.size())
		if player_progression != null:
			canopy_hud.update_skills_badge(player_progression.get_courier_level(), player_progression.get_available_skill_points())
			canopy_hud.update_tool_action_strip(player_progression.get_active_tool_actions())
		if player_body != null:
			canopy_hud.update_glide_badge(player_body.is_gliding, player_body.is_submerged_zone)
			canopy_hud.update_vehicle_badge(player_body.vehicle_mode)


func _on_3d_interactable_activated(item: CanopyInteractable) -> void:
	match item.interaction_kind:
		"npc", "whale_hatch":
			if item.target_id == "elder_sable":
				_talked_sable = true
			var dlg_id := item.aux_id if not item.aux_id.is_empty() else str(dialogue_by_npc.get(item.target_id, ""))
			if not dlg_id.is_empty():
				_open_dialogue(dlg_id, item.target_id)
			else:
				var npc_rec: Dictionary = reactive_director.npcs_by_id.get(item.target_id, {})
				var pre := reactive_director.build_reactive_npc_preamble(item.target_id, get_live_npc_stats(item.target_id), live_world_vars)
				log_box.append_text("[b]%s:[/b] %s\n%s\n" % [str(npc_rec.get("name", item.target_id)), str(npc_rec.get("bio", "")), pre])
		"chime":
			var equipped_acoustic := str(player_progression.equipped_by_slot.get("acoustic_instrument", "tuning_fork_chime")) if player_progression != null else "tuning_fork_chime"
			var tool := item.aux_id if not item.aux_id.is_empty() else equipped_acoustic
			var freq := acoustic_synth.play_chime_note(item.target_id)
			if world_vfx != null:
				world_vfx.spawn_chime_resonance_ring(item.global_position + Vector3(0.0, 1.2, 0.0))
			log_box.append_text("[color=#80ffdb]Struck %s (%.1f Hz)...[/color]\n" % [item.display_name, freq])
			mod_skiff_glider.tune_chime(item.target_id, tool)
			if player_progression != null:
				player_progression.award_xp_for_source("TUNE_CHIME")
		"kelp":
			var tool := item.aux_id if not item.aux_id.is_empty() else "kelp_harvester_shears"
			if mod_ecology_web.is_zenith_blight_risk(current_location_id, ChronicleRuntime.current_time_slot):
				log_box.append_text("[color=#d980fa]Shearing lantern-fronds at zenith tide stirs violet spores![/color]\n")
			mod_ecology_web.harvest_kelp(tool)
			if player_progression != null:
				player_progression.award_xp_for_source("HARVEST_KELP")
		"coral":
			var spore := item.aux_id if not item.aux_id.is_empty() else "coral_spore_ampoule"
			mod_ecology_web.plant_coral(item.target_id, spore)
			if player_progression != null:
				player_progression.award_xp_for_source("PLANT_CORAL")
		"lore_clue":
			acoustic_synth.play_lore_awakened()
			ChronicleRuntime.discover_lore(item.target_id)
		"encounter":
			var enm: Dictionary = reactive_director.enemies_by_id.get(item.target_id, {})
			if not enm.is_empty():
				var res := reactive_director.resolve_non_lethal_encounter(item.target_id, player_inventory)
				canopy_hud.show_encounter_modal(enm, res)
		"zone_portal":
			_travel_to_location(item.target_id, {})
	_refresh_onboarding()
	_refresh_status_bar()


func _on_hud_map_requested() -> void:
	_sync_live_state_from_rust(false)
	var muts := reactive_director.get_active_world_mutations(live_world_vars)
	canopy_hud.show_archipelago_map_drawer(
		reactive_director.locations_by_id,
		reactive_director.transit_routes,
		current_location_id,
		live_world_vars,
		muts,
		reactive_director
	)


func _on_hud_journal_requested(tab_id: String) -> void:
	_sync_live_state_from_rust(false)
	var reveal_weights := player_progression != null and player_progression.has_skill("sk_rumor_listener")
	canopy_hud.show_journal_drawer(
		tab_id,
		live_quests,
		live_discovered_lore,
		live_npc_stats,
		live_world_vars,
		reactive_director,
		ChronicleRuntime.cartridge_preview,
		live_triggered_twists,
		reveal_weights,
		trials_milestones,
		_on_start_trial_requested
	)


func _on_start_trial_requested(trial_id: String) -> void:
	if trials_milestones == null:
		return
	var origin := player_body.global_position if player_body != null else Vector3.ZERO
	if trial_id == "sky_ring_glide":
		trials_milestones.start_sky_ring_trial(origin)
	elif trial_id == "dive_optical_salvage":
		trials_milestones.start_dive_salvage_trial(origin)


func _on_trial_completed(trial_id: String, elapsed_sec: float, bonus_xp: int) -> void:
	if acoustic_synth != null:
		acoustic_synth.play_lore_awakened()
	if world_vfx != null and player_body != null:
		world_vfx.spawn_chime_resonance_ring(player_body.global_position + Vector3(0.0, 1.2, 0.0))
	var verb := "GLIDE_THERMAL" if trial_id == "sky_ring_glide" else "DIVE_SALVAGE"
	var branch := "branch_aero_gliding" if trial_id == "sky_ring_glide" else "branch_deep_salvage"
	ChronicleRuntime.emit_action(verb, current_location_id, "")
	if player_progression != null:
		player_progression.award_xp_for_source(verb)
		player_progression.total_xp += bonus_xp
		player_progression.branch_xp[branch] = int(player_progression.branch_xp.get(branch, 0)) + bonus_xp
		player_progression.skill_points_earned = 1 + int(player_progression.total_xp / maxi(player_progression.xp_per_skill_point, 1))
		player_progression.progression_changed.emit()
	log_box.append_text("[color=#ffd166][Trial Complete] %s finished in %.1fs (+%d bonus XP)![/color]\n" % [trial_id, elapsed_sec, bonus_xp])
	if canopy_hud != null:
		canopy_hud.show_toast("Trial Complete! (+%d XP)" % bonus_xp, 3.2)
	_sync_live_state_from_rust(true)
	_refresh_status_bar()


func _on_hud_skills_drawer_requested() -> void:
	if player_progression == null:
		return
	canopy_hud.show_skills_and_equipment_drawer(
		player_progression,
		player_inventory,
		mod_bio_crafting.items_by_id if mod_bio_crafting != null else {}
	)


func _on_hud_skill_unlock_requested(skill_id: String) -> void:
	if player_progression != null and player_progression.unlock_skill(skill_id):
		_on_hud_skills_drawer_requested()
		_refresh_status_bar()


func _on_hud_equip_item_requested(item_id: String) -> void:
	if player_progression != null and player_progression.equip_item(item_id, player_inventory):
		var iname := str(mod_bio_crafting.items_by_id.get(item_id, {}).get("name", item_id)) if mod_bio_crafting != null else item_id
		if trials_milestones != null and int(player_progression.equippable_items.get(item_id, {}).get("tier", 1)) >= 2:
			trials_milestones.unlock_milestone("ms_gear_outfitted")
		if canopy_hud != null:
			canopy_hud.show_toast("Equipped: %s" % iname, 2.2)
		_on_hud_skills_drawer_requested()
		_refresh_status_bar()


func _on_hud_tool_action_requested(verb: String, item_id: String) -> void:
	if verb.is_empty():
		return
	if verb == "GLIDE_THERMAL" and player_body != null:
		player_body.trigger_jump_or_glide()
	if verb in ["TUNE_CHIME", "PLAY_GLASS_HARP", "DEPLOY_BUOY"]:
		if trials_milestones != null:
			trials_milestones.unlock_milestone("ms_first_chime")
		if acoustic_synth != null:
			acoustic_synth.play_chime_note("glass_spire_chime_low")
		if world_vfx != null and player_body != null:
			world_vfx.spawn_chime_resonance_ring(player_body.global_position + Vector3(0.0, 1.0, 0.0))
	ChronicleRuntime.emit_action(verb, current_location_id, item_id)
	var xp_res := player_progression.award_xp_for_source(verb) if player_progression != null else {"xp": 0}
	var xp_gained := int(xp_res.get("xp", 0))
	log_box.append_text("[color=#9bf6ff][Equipped Tool] %s (%s) +%d XP[/color]\n" % [verb, item_id, xp_gained])
	if canopy_hud != null:
		canopy_hud.show_toast("Used %s (+%d XP)" % [item_id.replace("_", " ").capitalize(), xp_gained], 2.2)
	_sync_live_state_from_rust(true)
	_refresh_status_bar()


func _on_hud_summit_requested() -> void:
	if ending_director == null:
		return
	_sync_live_state_from_rust(false)
	if trials_milestones != null:
		trials_milestones.unlock_milestone("ms_pelagic_summit")
	ending_director.show_summit_epilogue(
		live_world_vars,
		live_quests,
		live_npc_stats,
		live_discovered_lore,
		live_triggered_twists,
		reactive_director,
		player_progression
	)


func _on_new_voyage_plus_requested() -> void:
	_talked_sable = false
	_visited_spires = false
	if trials_milestones != null:
		trials_milestones.unlock_milestone("ms_new_voyage_plus")
	var saved_skills := player_progression.to_dict() if player_progression != null else {}
	ChronicleRuntime.load_world_file(WORLD_PATH)
	if player_progression != null and not saved_skills.is_empty():
		player_progression.from_dict(saved_skills)
		_apply_progression_to_world()
	if canopy_hud != null:
		canopy_hud.show_toast("New Voyage+ Started — Courier Skills & Milestones Preserved!", 3.5)


func _on_hud_minigame_requested(kind: String) -> void:
	if minigame_overlay == null:
		return
	if kind == "acoustic":
		var tool_id := str(player_progression.equipped_by_slot.get("acoustic_instrument", "tuning_fork_chime")) if player_progression != null else "tuning_fork_chime"
		var target_hz := 392.0 if current_location_id == "glass_spire_rooftops" else 329.6
		minigame_overlay.open_acoustic_tuner(current_location_id, target_hz, tool_id, acoustic_synth)
	elif kind == "coral":
		var tool_id := str(player_progression.equipped_by_slot.get("salvage_utility", "coral_spore_ampoule")) if player_progression != null else "coral_spore_ampoule"
		minigame_overlay.open_coral_splicer(current_location_id, tool_id)


func _on_acoustic_tuning_completed(target_id: String, tool_id: String, accuracy_pct: float, bonus_xp: int) -> void:
	if acoustic_synth != null:
		acoustic_synth.play_chime_note("glass_spire_chime_high")
	if world_vfx != null and player_body != null:
		world_vfx.spawn_chime_resonance_ring(player_body.global_position + Vector3(0.0, 1.2, 0.0))
	if trials_milestones != null:
		trials_milestones.unlock_milestone("ms_first_chime")
		trials_milestones.unlock_milestone("ms_harmonic_virtuoso")
	ChronicleRuntime.emit_action("TUNE_CHIME", target_id, tool_id)
	if player_progression != null:
		player_progression.award_xp_for_source("TUNE_CHIME")
		player_progression.total_xp += bonus_xp
		player_progression.branch_xp["branch_acoustics"] = int(player_progression.branch_xp.get("branch_acoustics", 0)) + bonus_xp
		player_progression.skill_points_earned = 1 + int(player_progression.total_xp / maxi(player_progression.xp_per_skill_point, 1))
		player_progression.progression_changed.emit()
	log_box.append_text("[color=#80ffdb][Acoustic Harmonic Locked] %.1f%% match on %s (+%d bonus Acoustics XP)![/color]\n" % [accuracy_pct, target_id, bonus_xp])
	if canopy_hud != null:
		canopy_hud.show_toast("Harmonic Locked (%.0f%%) +%d XP!" % [accuracy_pct, bonus_xp], 3.0)
	_sync_live_state_from_rust(true)
	_refresh_status_bar()


func _on_coral_splicing_completed(target_id: String, tool_id: String, strain_name: String, stability_pct: float, bonus_xp: int) -> void:
	if acoustic_synth != null:
		acoustic_synth.play_lore_awakened()
	if trials_milestones != null:
		trials_milestones.unlock_milestone("ms_coral_symbiont")
	ChronicleRuntime.emit_action("PLANT_CORAL", target_id, tool_id)
	if player_progression != null:
		player_progression.award_xp_for_source("PLANT_CORAL")
		player_progression.total_xp += bonus_xp
		player_progression.branch_xp["branch_reef_ecology"] = int(player_progression.branch_xp.get("branch_reef_ecology", 0)) + bonus_xp
		player_progression.skill_points_earned = 1 + int(player_progression.total_xp / maxi(player_progression.xp_per_skill_point, 1))
		player_progression.progression_changed.emit()
	log_box.append_text("[color=#7bf1a8][Coral Spliced] Cultured %s (%.0f%% stability, +%d bonus Reef Ecology XP)![/color]\n" % [strain_name, stability_pct, bonus_xp])
	if canopy_hud != null:
		canopy_hud.show_toast("Spliced %s (+%d XP)!" % [strain_name, bonus_xp], 3.0)
	_sync_live_state_from_rust(true)
	_refresh_status_bar()


func _on_hud_skiff_toggle() -> void:
	if player_body != null:
		player_body.toggle_reef_skiff()
		if canopy_hud != null:
			canopy_hud.show_toast("Vessel Mode: %s" % player_body.vehicle_mode.replace("_", " ").capitalize(), 2.0)


func _on_new_voyage_requested() -> void:
	_talked_sable = false
	_visited_spires = false
	if player_progression != null:
		player_progression.reset_progression()
	ChronicleRuntime.load_world_file(WORLD_PATH)
	canopy_hud.show_toast("New Voyage Started — Mangrove Canopy Terrace")


func _on_continue_voyage_requested() -> void:
	var res := save_slots.load_autosave()
	if not bool(res.get("ok", false)):
		for i in range(1, SaveSlotManager.SLOT_COUNT + 1):
			if save_slots.has_slot(i):
				res = save_slots.load_from_slot(i)
				break
	if bool(res.get("ok", false)):
		current_location_id = str(res.get("location_id", "mangrove_terrace"))
		var prog_data: Variant = res.get("progression", {})
		if player_progression != null and typeof(prog_data) == TYPE_DICTIONARY and not prog_data.is_empty():
			player_progression.from_dict(prog_data)
		_sync_live_state_from_rust(false)
		_sync_player_to_location(current_location_id)
		_apply_progression_to_world()
		_refresh_status_bar()
		canopy_hud.show_toast("Voyage Restored — %s" % current_location_id)


func _on_save_slot_requested(slot_index: int) -> void:
	var loc_meta: Dictionary = reactive_director.locations_by_id.get(current_location_id, {})
	var lname := str(loc_meta.get("name", current_location_id))
	var prog_dict := player_progression.to_dict() if player_progression != null else {}
	if save_slots.save_to_slot(slot_index, lname, live_world_vars, live_discovered_lore.size(), prog_dict):
		canopy_hud.show_toast("Saved Voyage to Slot %d (%s)" % [slot_index, lname])


func _on_load_slot_requested(slot_index: int) -> void:
	var res := save_slots.load_from_slot(slot_index)
	if bool(res.get("ok", false)):
		current_location_id = str(res.get("location_id", "mangrove_terrace"))
		var prog_data: Variant = res.get("progression", {})
		if player_progression != null and typeof(prog_data) == TYPE_DICTIONARY and not prog_data.is_empty():
			player_progression.from_dict(prog_data)
		_sync_live_state_from_rust(false)
		_sync_player_to_location(current_location_id)
		_apply_progression_to_world()
		_refresh_status_bar()
		canopy_hud.show_toast("Loaded Save Slot %d" % slot_index)


func _on_quality_tier_changed(tier_name: String) -> void:
	match tier_name:
		"LOW":
			QualityScaler.apply_tier(QualityScaler.Tier.LOW)
		"MEDIUM":
			QualityScaler.apply_tier(QualityScaler.Tier.MEDIUM)
		_:
			QualityScaler.apply_tier(QualityScaler.Tier.HIGH)
	canopy_hud.show_toast("Android Quality Tier: %s" % tier_name, 2.0)


func _on_hud_travel_requested(location_id: String, via_transit_route: Dictionary) -> void:
	if location_id == "__OPEN_DRAWER__":
		var cur: Dictionary = reactive_director.locations_by_id.get(current_location_id, {"id": current_location_id, "name": current_location_id})
		var routes := reactive_director.get_available_transit_routes(
			current_location_id, ChronicleRuntime.current_time_slot, live_world_vars
		)
		canopy_hud.show_travel_drawer(cur, reactive_director.locations_by_id, routes)
		return
	_travel_to_location(location_id, via_transit_route)


func _on_hud_dialogue_requested(dialogue_id: String, npc_id: String) -> void:
	if dialogue_id == "__OPEN_CODEX__":
		_sync_live_state_from_rust(false)
		var muts := reactive_director.get_active_world_mutations(live_world_vars)
		var npcs_here := ChronicleRuntime.get_scheduled_npcs_for_location(current_location_id)
		canopy_hud.show_world_codex_drawer(
			live_world_vars, muts, npcs_here, dialogue_by_npc, reactive_director,
			live_npc_stats, live_discovered_lore.size(), live_triggered_twists
		)
		return
	_open_dialogue(dialogue_id, npc_id)


func _on_hud_dialogue_option_chosen(_option_id: String, npc_id: String) -> void:
	_sync_live_state_from_rust(true)
	_refresh_status_bar()
	if not npc_id.is_empty():
		var stats := get_live_npc_stats(npc_id)
		var posture := reactive_director.get_npc_posture(npc_id, stats)
		canopy_hud.refresh_active_dialogue_posture(
			str(posture.get("tier_id", "posture_cordial")).replace("posture_", "").replace("_", " ").capitalize(),
			stats,
			reactive_director.build_reactive_npc_preamble(npc_id, stats, live_world_vars)
		)


func _on_hud_gift_offered(npc_id: String, item_id: String) -> void:
	acoustic_synth.play_lore_awakened()
	offer_reconciliation_gift(npc_id, item_id)


func _on_hud_storylet_selected(storylet_id: String, choice_id: String) -> void:
	if storylet_id == "__OPEN_DRAWER__":
		canopy_hud.show_storylets_drawer(ChronicleRuntime.available_storylets())
		return
	ChronicleRuntime.choose_storylet(storylet_id, choice_id)
	_sync_live_state_from_rust(true)
	_refresh_status_bar()


func _on_hud_crafting_requested(item_id: String) -> void:
	if item_id == "__OPEN_DRAWER__":
		canopy_hud.show_crafting_and_fleet_drawer(mod_bio_crafting, player_inventory, reactive_director.vehicles_by_id)
		return
	if mod_bio_crafting.can_craft_item(item_id, player_inventory):
		player_inventory.append(item_id)
		if player_progression != null:
			player_progression.auto_equip_upgrades(player_inventory)
		log_box.append_text("[color=#a3f7bf][Bio-Crafted] %s[/color]\n" % item_id)


func _on_hud_encounter_resolve(enemy_id: String) -> void:
	var res := reactive_director.resolve_non_lethal_encounter(enemy_id, player_inventory)
	if bool(res.get("ok", false)):
		acoustic_synth.play_lore_awakened()
		if trials_milestones != null:
			trials_milestones.unlock_milestone("ms_zero_violence_paragon")
		if player_progression != null:
			player_progression.award_xp_for_source("RESOLVE_ENCOUNTER")
		log_box.append_text("[color=#7bf1a8][Non-Lethal Resolution] %s: %s[/color]\n" % [
			str(res.get("enemy_name", enemy_id)),
			str(res.get("non_lethal_resolution", "")),
		])
		for drop_id in res.get("drops", []):
			if not (str(drop_id) in player_inventory):
				player_inventory.append(str(drop_id))
		if player_progression != null:
			player_progression.auto_equip_upgrades(player_inventory)


func _on_hud_jump_or_glide() -> void:
	if player_body != null:
		player_body.trigger_jump_or_glide()


func _on_hud_joystick_moved(vec: Vector2) -> void:
	if player_body != null:
		player_body.set_virtual_joystick_vector(vec)


func _open_dialogue(dialogue_id: String, npc_id: String) -> void:
	if npc_id == "elder_sable":
		_talked_sable = true
	_sync_live_state_from_rust(false)
	var dlg: Variant = ChronicleRuntime.start_dialogue(dialogue_id)
	if typeof(dlg) != TYPE_DICTIONARY or dlg.is_empty():
		log_box.append_text("[i]Dialogue '%s' is not available right now.[/i]\n" % dialogue_id)
		return
	var npc_rec: Dictionary = reactive_director.npcs_by_id.get(npc_id, {})
	var live_stats := get_live_npc_stats(npc_id)
	var posture := reactive_director.get_npc_posture(npc_id, live_stats)
	var preamble := reactive_director.build_reactive_npc_preamble(npc_id, live_stats, live_world_vars)
	var fav_items: Array = npc_rec.get("favorite_items", [])
	canopy_hud.show_dialogue_node(
		dlg,
		npc_id,
		str(npc_rec.get("name", npc_id)),
		str(posture.get("tier_id", "posture_cordial")).replace("posture_", "").replace("_", " ").capitalize(),
		live_stats,
		preamble,
		fav_items,
		player_inventory
	)


func _travel_to_location(destination_id: String, via_transit_route: Dictionary) -> void:
	if destination_id == "glass_spire_rooftops":
		_visited_spires = true
	if not via_transit_route.is_empty():
		mod_skiff_glider.board_transit_route(via_transit_route, destination_id)
	else:
		ChronicleRuntime.move_to(destination_id)
	current_location_id = destination_id
	_sync_player_to_location(destination_id)
	_apply_live_world_visuals()
	_refresh_onboarding()
	_refresh_status_bar()


func _sync_player_to_location(location_id: String) -> void:
	if player_body == null:
		return
	player_body.clear_thermal_columns()
	var loc_meta: Dictionary = reactive_director.locations_by_id.get(location_id, {})
	var elev := int(loc_meta.get("elevation_m", 0))
	var region_id := str(loc_meta.get("region_id", "inner_canopy"))
	player_body.set_submerged_zone(elev < -15 and location_id != "sunken_atrium")
	if acoustic_synth != null:
		acoustic_synth.set_region_soundscape(region_id, elev, ChronicleRuntime.current_time_slot)

	if location_id in INNER_CANOPY_3D_ZONES:
		outer_regions.clear_stage()
		# Inner Canopy thermal updraft linking Mangrove Terrace up toward Glass Spire Rooftops
		player_body.register_thermal_column("inner_canopy_spire_draft", Vector3(0.0, 0.0, -18.0), 5.0, 10.5, 19.0)
		player_body.global_position = inner_canopy.get_spawn_position(location_id)
	else:
		_rebuild_outer_stage(location_id)
		player_body.global_position = outer_regions.get_stage_spawn_position()
	player_body.velocity = Vector3.ZERO


func _rebuild_outer_stage(location_id: String) -> void:
	var loc_meta: Dictionary = reactive_director.locations_by_id.get(location_id, {"id": location_id, "name": location_id})
	var npcs_here := ChronicleRuntime.get_scheduled_npcs_for_location(location_id)
	var enemies_here := reactive_director.get_zone_enemies(location_id, ChronicleRuntime.current_time_slot)
	outer_regions.load_outer_location(loc_meta, npcs_here, enemies_here, live_world_vars, dialogue_by_npc, player_body)


func _on_action_reported(report: Dictionary) -> void:
	for line in report.get("logs", []):
		log_box.append_text("%s\n" % str(line))
	_sync_live_state_from_rust(true)
	_refresh_status_bar()


func _on_silent_lore_awakened(trigger: Dictionary) -> void:
	var trig_id := str(trigger.get("trigger_id", trigger.get("id", "")))
	var title := str(trigger.get("title", trig_id))
	var mode := str(trigger.get("mode", "Intentional"))
	log_box.append_text("[color=#66ffd9][b][LORE AWAKENED (%s)][/b] %s[/color]\n" % [mode, title])
	if canopy_hud != null:
		canopy_hud.show_toast("Lore Awakened (%s): %s" % [mode, title], 4.5)
	if trig_id == "silent_archive_whale_song":
		live_world_vars["archive_whale_surfaced"] = true
		cached_world_vars["archive_whale_surfaced"] = true
		acoustic_synth.play_whale_song()
		if trials_milestones != null:
			trials_milestones.unlock_milestone("ms_whale_caller")
		if inner_canopy != null:
			inner_canopy.surface_archive_whale()
	elif trig_id == "silent_kelp_blight_trigger":
		live_world_vars["kelp_blight_active"] = true
		cached_world_vars["kelp_blight_active"] = true
		acoustic_synth.play_lore_awakened()
		if inner_canopy != null:
			inner_canopy.set_kelp_blight_visual(true)
	else:
		acoustic_synth.play_lore_awakened()
	_sync_live_state_from_rust(false)


func _on_plot_twist_revealed(twist_id: String) -> void:
	log_box.append_text("[color=#ffd166][b][PLOT TWIST REVEALED][/b] %s[/color]\n" % twist_id)
	if canopy_hud != null:
		canopy_hud.show_toast("Plot Twist Revealed: %s" % twist_id, 4.5)
	if twist_id == "twist_sable_echo_symbiosis" and trials_milestones != null:
		trials_milestones.unlock_milestone("ms_living_silicon_pact")
	_sync_live_state_from_rust(false)


func _apply_atmosphere_for_slot(slot: String) -> void:
	if reactive_director == null:
		return
	var pal := reactive_director.get_time_slot_palette(slot)
	if world_env != null and world_env.environment != null:
		world_env.environment.background_color = pal["sky"]
		world_env.environment.ambient_light_energy = float(pal["ambient"])
	if sun_light != null:
		sun_light.light_color = pal["sun"]


func _update_patron_button(is_patron: bool) -> void:
	patron_button.text = "Patron Active (Zero Ads)" if is_patron else "Remove Ads Forever ($1.99)"
	patron_button.disabled = is_patron


func _sync_modal_onboarding_visibility() -> void:
	if title_overlay == null:
		return
	var any_modal := (
		(canopy_hud != null and canopy_hud.is_drawer_open())
		or (minigame_overlay != null and minigame_overlay.visible)
		or (ending_director != null and ending_director.visible)
	)
	title_overlay.set_modal_active(any_modal)
