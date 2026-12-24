class_name ModDivingSalvage
extends ChronicleModule
## Tier-3 Pluggable Mechanics Module (`Mod_Diving_Salvage`).
## Handles shallow & abyssal diving salvage, hydrophone buoy deployment, 5D opti-crystal
## decryption, non-lethal Pelagia sentinel recalibration, and bioluminescent strobe signaling.

var equipped_submersible_id: String = "veh_manta_dive_sled"


func _init() -> void:
	module_id = "Mod_Diving_Salvage"


func dive_salvage(salvage_target: String, tool_item: String = "recalibration_pulse_wand") -> Dictionary:
	return emit_semantic_action("DIVE_SALVAGE", salvage_target, tool_item)


func deploy_buoy(buoy_target: String, buoy_item: String = "hydrophone_lure_buoy") -> Dictionary:
	return emit_semantic_action("DEPLOY_BUOY", buoy_target, buoy_item)


func decrypt_prism(prism_target: String, lens_item: String = "opti_decryptor_lens") -> Dictionary:
	return emit_semantic_action("DECRYPT_PRISM", prism_target, lens_item)


func recalibrate_drone(drone_target: String, key_item: String = "recalibration_pulse_wand") -> Dictionary:
	return emit_semantic_action("RECALIBRATE_DRONE", drone_target, key_item)


func pulse_strobe(strobe_target: String, lamp_item: String = "biolum_strobe_lantern") -> Dictionary:
	return emit_semantic_action("PULSE_STROBE", strobe_target, lamp_item)


func can_dive_to_elevation(location_elevation_m: int, vehicle_max_depth_m: int) -> bool:
	if location_elevation_m >= 0:
		return true
	return absi(location_elevation_m) <= vehicle_max_depth_m
