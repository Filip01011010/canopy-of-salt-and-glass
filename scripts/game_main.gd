extends Node3D
## Standalone Entry Scene Controller for Canopy of Salt & Glass.

const WORLD_PATH := "res://world/world.json"

@onready var title_label: Label = $HUD/TopBar/TitleLabel
@onready var status_label: Label = $HUD/TopBar/StatusLabel
@onready var log_box: RichTextLabel = $HUD/LogPanel/LogText
@onready var patron_button: Button = $HUD/BottomBar/PatronButton


func _ready() -> void:
	ChronicleRuntime.world_loaded.connect(_on_world_loaded)
	ChronicleRuntime.action_reported.connect(_on_action_reported)
	ChronicleRuntime.time_changed.connect(_on_time_changed)
	EthicalMonetization.patron_status_changed.connect(_update_patron_button)

	$HUD/BottomBar/NextSlotButton.pressed.connect(func(): ChronicleRuntime.advance_time_slot())
	$HUD/BottomBar/NextDayButton.pressed.connect(func(): ChronicleRuntime.advance_day())
	patron_button.pressed.connect(func(): EthicalMonetization.purchase_remove_ads_forever())

	_update_patron_button(EthicalMonetization.is_patron)
	ChronicleRuntime.load_world_file(WORLD_PATH)


func _on_world_loaded(world_id: String, manifest: Dictionary) -> void:
	title_label.text = "%s — %s" % [manifest.get("title", world_id), manifest.get("era", "")]
	var mode := "Native Rust GDExtension" if ChronicleRuntime.is_native_rust_active() else "Preview"
	log_box.clear()
	log_box.append_text("[b]%s[/b] (%s)\n[b]Modules:[/b] %s\n" % [
		manifest.get("title", world_id),
		mode,
		", ".join(manifest.get("enabled_modules", [])),
	])


func _on_time_changed(day: int, slot: String) -> void:
	var loc := str(ChronicleRuntime.manifest.get("starting_location", ""))
	var npcs := ChronicleRuntime.get_scheduled_npcs_for_location(loc)
	status_label.text = "Day %d | %s | NPCs Here: %d" % [day, slot, npcs.size()]


func _on_action_reported(report: Dictionary) -> void:
	for line in report.get("logs", []):
		log_box.append_text("%s\n" % str(line))


func _update_patron_button(is_patron: bool) -> void:
	patron_button.text = "Patron Active (Zero Ads)" if is_patron else "Remove Ads Forever ($1.99)"
	patron_button.disabled = is_patron
