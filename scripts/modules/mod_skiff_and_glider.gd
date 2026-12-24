class_name ModSkiffAndGlider
extends ChronicleModule
## Tier-3 Pluggable Mechanics Module (`Mod_Skiff_And_Glider`).
## Handles solar-wing thermal gliding, acoustic chime/glass-harp actions, mirror alignment,
## and reactive archipelago public transit boarding.

var equipped_aerial_vehicle_id: String = "veh_sunswift_glider"
var equipped_surface_vehicle_id: String = "veh_kelp_runner_skiff"


func _init() -> void:
	module_id = "Mod_Skiff_And_Glider"


func tune_chime(chime_target: String, tuning_item: String = "tuning_fork_chime") -> Dictionary:
	return emit_semantic_action("TUNE_CHIME", chime_target, tuning_item)


func glide_thermal(thermal_target: String, glider_item: String = "solar_glider_wing") -> Dictionary:
	return emit_semantic_action("GLIDE_THERMAL", thermal_target, glider_item)


func align_mirror(mirror_target: String, optical_item: String = "solar_mirror_prism_kit") -> Dictionary:
	return emit_semantic_action("ALIGN_MIRROR", mirror_target, optical_item)


func play_glass_harp(resonance_target: String, bow_item: String = "glass_harp_bow") -> Dictionary:
	return emit_semantic_action("PLAY_GLASS_HARP", resonance_target, bow_item)


func can_glide_to_elevation(target_elevation_m: int, max_altitude_m: int) -> bool:
	return target_elevation_m <= max_altitude_m


func board_transit_route(route: Dictionary, destination_location_id: String) -> Dictionary:
	var runtime := _get_runtime()
	if runtime == null:
		return {"ok": false, "error": "ChronicleRuntime unavailable"}
	var stops: Array = route.get("stops", [])
	if not (destination_location_id in stops):
		return {"ok": false, "error": "Destination not served by transit route"}
	var report: Dictionary = runtime.call(&"move_to", destination_location_id)
	return {
		"ok": true,
		"route_id": str(route.get("id", "")),
		"destination": destination_location_id,
		"report": report,
	}
