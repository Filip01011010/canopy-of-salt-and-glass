class_name ModEcologyWeb
extends ChronicleModule
## Tier-3 Pluggable Mechanics Module (`Mod_Ecology_Web`).
## Manages ethical kelp harvesting, coral grafting, alkaline brine buffering,
## and mycelium root-knot nutrient injection.

func _init() -> void:
	module_id = "Mod_Ecology_Web"


func harvest_kelp(tool_item: String = "kelp_harvester_shears") -> Dictionary:
	return emit_semantic_action("HARVEST_KELP", "", tool_item)


func plant_coral(reef_zone: String, coral_spore: String = "coral_spore_ampoule") -> Dictionary:
	return emit_semantic_action("PLANT_CORAL", reef_zone, coral_spore)


func buffer_brine(plume_target: String, buffer_item: String = "alkaline_buffer_pod") -> Dictionary:
	return emit_semantic_action("BUFFER_BRINE", plume_target, buffer_item)


func inject_spore(root_knot_target: String, pipette_item: String = "spore_splicer_pipette") -> Dictionary:
	return emit_semantic_action("INJECT_SPORE", root_knot_target, pipette_item)


func is_zenith_blight_risk(location_id: String, time_slot: String) -> bool:
	return location_id == "luminous_kelp_reef" and time_slot == "zenith_tide"
