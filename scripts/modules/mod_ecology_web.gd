class_name ModEcologyWeb
extends ChronicleModule
## Tier-3 Pluggable Mechanics Module (`Mod_Ecology_Web`).

func _init() -> void:
	module_id = "Mod_Ecology_Web"

func harvest_kelp(tool_item: String) -> Dictionary:
	return emit_semantic_action("HARVEST_KELP", "", tool_item)

func plant_coral(reef_zone: String, coral_spore: String) -> Dictionary:
	return emit_semantic_action("PLANT_CORAL", reef_zone, coral_spore)
