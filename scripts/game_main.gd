extends Node3D
## Standalone Entry Scene Controller for Canopy of Salt & Glass.
## Wires the native Rust ChronicleRuntime, procedural 3D Inner Canopy vertical slice,
## surfacing Archive Whale Cetacea-IX, mobile CanopyHUDController, ReactiveWorldDirector,
## all 4 Tier-3 Gameplay Modules, and dynamic 4-slot solarpunk atmosphere lighting.

const WORLD_PATH := "res://world/world.json"

@onready var title_label: Label = $HUD/TopBar/TitleLabel
@onready var status_label: Label = $HUD/TopBar/StatusLabel
@onready var log_box: RichTextLabel = $HUD/LogPanel/LogText
@onready var patron_button: Button = $HUD/BottomBar/PatronButton
@onready var world_env: WorldEnvironment = $Environment/WorldEnvironment
@onready var sun_light: DirectionalLight3D = $Environment/SunLight
@onready var player_body: CharacterBody3D = $Player

var reactive_director: ReactiveWorldDirector
var inner_canopy: InnerCanopyWorld
var canopy_hud: CanopyHUDController
var mod_skiff_glider: ModSkiffAndGlider
var mod_diving_salvage: ModDivingSalvage
var mod_bio_crafting: ModBioCrafting
var mod_ecology_web: ModEcologyWeb

var current_location_id: String = "mangrove_terrace"
var cached_world_vars: Dictionary = {}
var dialogue_by_npc: Dictionary = {}


func _ready() -> void:
	reactive_director = ReactiveWorldDirector.new()
	reactive_director.name = "ReactiveWorldDirector"
	add_child(reactive_director)

	inner_canopy = InnerCanopyWorld.new()
	inner_canopy.name = "InnerCanopyWorld"
	inner_canopy.interactable_activated.connect(_on_3d_interactable_activated)
	add_child(inner_canopy)

	canopy_hud = CanopyHUDController.new()
	canopy_hud.name = "CanopyHUDController"
	canopy_hud.location_travel_requested.connect(_on_hud_travel_requested)
	canopy_hud.dialogue_requested.connect(_on_hud_dialogue_requested)
	canopy_hud.storylet_choice_selected.connect(_on_hud_storylet_selected)
	$HUD.add_child(canopy_hud)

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


func _on_world_loaded(world_id: String, manifest: Dictionary) -> void:
	current_location_id = str(manifest.get("starting_location", "mangrove_terrace"))
	cached_world_vars.clear()
	for wv in manifest.get("world_vars", []):
		if typeof(wv) == TYPE_DICTIONARY and wv.has("id"):
			cached_world_vars[str(wv["id"])] = wv.get("initial")

	dialogue_by_npc.clear()
	for dlg in ChronicleRuntime.cartridge_preview.get("dialogues", []):
		if typeof(dlg) == TYPE_DICTIONARY and dlg.has("npc_id") and dlg.has("id"):
			dialogue_by_npc[str(dlg["npc_id"])] = str(dlg["id"])

	title_label.text = "%s — %s" % [manifest.get("title", world_id), manifest.get("era", "")]
	var mode := "Native Rust GDExtension" if ChronicleRuntime.is_native_rust_active() else "Preview"
	var loc_count: int = manifest.get("locations", []).size()
	log_box.clear()
	log_box.append_text("[b]%s[/b] (%s)\n[b]Modules:[/b] %s\n[b]Pelagic Crown:[/b] %d zones | %d transit routes | 4 playable 3D Inner Canopy zones\n" % [
		manifest.get("title", world_id),
		mode,
		", ".join(manifest.get("enabled_modules", [])),
		loc_count,
		reactive_director.transit_routes.size(),
	])
	_sync_player_to_location(current_location_id)
	_refresh_status_bar()


func _on_time_changed(_day: int, slot: String) -> void:
	_apply_atmosphere_for_slot(slot)
	_refresh_status_bar()


func _refresh_status_bar() -> void:
	var day := ChronicleRuntime.current_day
	var slot := ChronicleRuntime.current_time_slot
	var npcs := ChronicleRuntime.get_scheduled_npcs_for_location(current_location_id)
	var routes := reactive_director.get_available_transit_routes(current_location_id, slot, cached_world_vars)
	var storylets := ChronicleRuntime.available_storylets()
	var loc_meta: Dictionary = reactive_director.locations_by_id.get(current_location_id, {})
	status_label.text = "%s | Day %d (%s) | NPCs: %d | Transit: %d" % [
		str(loc_meta.get("name", current_location_id)),
		day,
		slot,
		npcs.size(),
		routes.size(),
	]
	if canopy_hud != null:
		canopy_hud.update_events_badge(storylets.size())


func _on_3d_interactable_activated(item: CanopyInteractable) -> void:
	match item.interaction_kind:
		"npc", "whale_hatch":
			var dlg_id := item.aux_id if not item.aux_id.is_empty() else str(dialogue_by_npc.get(item.target_id, ""))
			if not dlg_id.is_empty():
				_open_dialogue(dlg_id, item.target_id)
		"chime":
			var tool := item.aux_id if not item.aux_id.is_empty() else "tuning_fork_chime"
			log_box.append_text("[color=#80ffdb]Struck %s...[/color]\n" % item.display_name)
			mod_skiff_glider.tune_chime(item.target_id, tool)
		"kelp":
			var tool := item.aux_id if not item.aux_id.is_empty() else "kelp_harvester_shears"
			if mod_ecology_web.is_zenith_blight_risk(current_location_id, ChronicleRuntime.current_time_slot):
				log_box.append_text("[color=#d980fa]Shearing lantern-fronds at zenith tide stirs violet spores![/color]\n")
			mod_ecology_web.harvest_kelp(tool)
		"coral":
			var spore := item.aux_id if not item.aux_id.is_empty() else "coral_spore_ampoule"
			mod_ecology_web.plant_coral(item.target_id, spore)
		"lore_clue":
			ChronicleRuntime.discover_lore(item.target_id)
		"zone_portal":
			_travel_to_location(item.target_id, {})
	_refresh_status_bar()


func _on_hud_travel_requested(location_id: String, via_transit_route: Dictionary) -> void:
	if location_id == "__OPEN_DRAWER__":
		var cur: Dictionary = reactive_director.locations_by_id.get(current_location_id, {"id": current_location_id, "name": current_location_id})
		var routes := reactive_director.get_available_transit_routes(
			current_location_id, ChronicleRuntime.current_time_slot, cached_world_vars
		)
		canopy_hud.show_travel_drawer(cur, reactive_director.locations_by_id, routes)
		return
	_travel_to_location(location_id, via_transit_route)


func _on_hud_dialogue_requested(dialogue_id: String, npc_id: String) -> void:
	if dialogue_id == "__OPEN_CODEX__":
		var muts := reactive_director.get_active_world_mutations(cached_world_vars)
		var npcs_here := ChronicleRuntime.get_scheduled_npcs_for_location(current_location_id)
		canopy_hud.show_world_codex_drawer(cached_world_vars, muts, npcs_here, dialogue_by_npc, reactive_director)
		return
	_open_dialogue(dialogue_id, npc_id)


func _on_hud_storylet_selected(storylet_id: String, choice_id: String) -> void:
	if storylet_id == "__OPEN_DRAWER__":
		canopy_hud.show_storylets_drawer(ChronicleRuntime.available_storylets())
		return
	ChronicleRuntime.choose_storylet(storylet_id, choice_id)
	_refresh_status_bar()


func _open_dialogue(dialogue_id: String, npc_id: String) -> void:
	var dlg: Variant = ChronicleRuntime.start_dialogue(dialogue_id)
	if typeof(dlg) != TYPE_DICTIONARY or dlg.is_empty():
		log_box.append_text("[i]Dialogue '%s' is not available right now.[/i]\n" % dialogue_id)
		return
	var npc_rec: Dictionary = reactive_director.npcs_by_id.get(npc_id, {})
	var posture := reactive_director.get_npc_posture(npc_id, npc_rec.get("initial_stats", {}))
	canopy_hud.show_dialogue_node(
		dlg,
		str(npc_rec.get("name", npc_id)),
		str(posture.get("tier_id", "posture_cordial")).replace("posture_", "").capitalize(),
	)


func _travel_to_location(destination_id: String, via_transit_route: Dictionary) -> void:
	if not via_transit_route.is_empty():
		mod_skiff_glider.board_transit_route(via_transit_route, destination_id)
	else:
		ChronicleRuntime.move_to(destination_id)
	current_location_id = destination_id
	_sync_player_to_location(destination_id)
	_refresh_status_bar()


func _sync_player_to_location(location_id: String) -> void:
	if player_body != null and inner_canopy != null:
		player_body.global_position = inner_canopy.get_spawn_position(location_id)
		player_body.velocity = Vector3.ZERO


func _on_action_reported(report: Dictionary) -> void:
	for line in report.get("logs", []):
		log_box.append_text("%s\n" % str(line))
	_refresh_status_bar()


func _on_silent_lore_awakened(trigger: Dictionary) -> void:
	var trig_id := str(trigger.get("trigger_id", trigger.get("id", "")))
	log_box.append_text("[color=#66ffd9][b][LORE AWAKENED (%s)][/b] %s[/color]\n" % [
		str(trigger.get("mode", "Intentional")),
		str(trigger.get("title", trig_id)),
	])
	if trig_id == "silent_archive_whale_song":
		cached_world_vars["archive_whale_surfaced"] = true
		if inner_canopy != null:
			inner_canopy.surface_archive_whale()
	elif trig_id == "silent_kelp_blight_trigger":
		cached_world_vars["kelp_blight_active"] = true
		if inner_canopy != null:
			inner_canopy.set_kelp_blight_visual(true)


func _on_plot_twist_revealed(twist_id: String) -> void:
	log_box.append_text("[color=#ffd166][b][PLOT TWIST REVEALED][/b] %s[/color]\n" % twist_id)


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
