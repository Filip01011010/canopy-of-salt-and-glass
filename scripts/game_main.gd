extends Node3D
## Standalone Entry Scene Controller for Canopy of Salt & Glass.
## Wires the native Rust ChronicleRuntime, all 4 Tier-3 Gameplay Modules,
## ReactiveWorldDirector, and dynamic 4-slot solarpunk atmosphere lighting.

const WORLD_PATH := "res://world/world.json"

@onready var title_label: Label = $HUD/TopBar/TitleLabel
@onready var status_label: Label = $HUD/TopBar/StatusLabel
@onready var log_box: RichTextLabel = $HUD/LogPanel/LogText
@onready var patron_button: Button = $HUD/BottomBar/PatronButton
@onready var world_env: WorldEnvironment = $Environment/WorldEnvironment
@onready var sun_light: DirectionalLight3D = $Environment/SunLight

var reactive_director: ReactiveWorldDirector
var mod_skiff_glider: ModSkiffAndGlider
var mod_diving_salvage: ModDivingSalvage
var mod_bio_crafting: ModBioCrafting
var mod_ecology_web: ModEcologyWeb
var current_location_id: String = "mangrove_terrace"
var cached_world_vars: Dictionary = {}


func _ready() -> void:
	reactive_director = ReactiveWorldDirector.new()
	reactive_director.name = "ReactiveWorldDirector"
	add_child(reactive_director)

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

	title_label.text = "%s — %s" % [manifest.get("title", world_id), manifest.get("era", "")]
	var mode := "Native Rust GDExtension" if ChronicleRuntime.is_native_rust_active() else "Preview"
	var loc_count: int = manifest.get("locations", []).size()
	log_box.clear()
	log_box.append_text("[b]%s[/b] (%s)\n[b]Modules:[/b] %s\n[b]Pelagic Crown:[/b] %d zones | %d transit routes loaded\n" % [
		manifest.get("title", world_id),
		mode,
		", ".join(manifest.get("enabled_modules", [])),
		loc_count,
		reactive_director.transit_routes.size(),
	])


func _on_time_changed(day: int, slot: String) -> void:
	_apply_atmosphere_for_slot(slot)
	var npcs := ChronicleRuntime.get_scheduled_npcs_for_location(current_location_id)
	var routes := reactive_director.get_available_transit_routes(current_location_id, slot, cached_world_vars)
	var storylets := ChronicleRuntime.available_storylets()
	status_label.text = "Day %d | %s | NPCs: %d | Transit: %d | Events: %d" % [
		day,
		slot,
		npcs.size(),
		routes.size(),
		storylets.size(),
	]


func _on_action_reported(report: Dictionary) -> void:
	for line in report.get("logs", []):
		log_box.append_text("%s\n" % str(line))


func _on_silent_lore_awakened(trigger: Dictionary) -> void:
	log_box.append_text("[color=#66ffd9][b][LORE AWAKENED (%s)][/b] %s[/color]\n" % [
		str(trigger.get("mode", "Intentional")),
		str(trigger.get("title", "")),
	])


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
