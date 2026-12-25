class_name SaveSlotManager
extends Node
## Persistent 3-Slot Save/Load & Metadata Manager for Canopy of Salt & Glass.
## Wraps `ChronicleRuntime.export_save_json()` / `import_save_json()` with
## rich slot summaries (Day, Time Slot, Location, Reef Vitality, Discovered Lore, Timestamp).

const SLOT_COUNT := 3
const SLOT_PREFIX := "user://canopy_save_slot_"
const META_PREFIX := "user://canopy_meta_slot_"


func get_slot_path(slot_index: int) -> String:
	return "%s%d.json" % [SLOT_PREFIX, clampi(slot_index, 1, SLOT_COUNT)]


func get_meta_path(slot_index: int) -> String:
	return "%s%d.json" % [META_PREFIX, clampi(slot_index, 1, SLOT_COUNT)]


func has_slot(slot_index: int) -> bool:
	return FileAccess.file_exists(get_slot_path(slot_index))


func has_any_save() -> bool:
	if FileAccess.file_exists(ChronicleRuntime.SAVE_PATH):
		return true
	for i in range(1, SLOT_COUNT + 1):
		if has_slot(i):
			return true
	return false


func save_to_slot(slot_index: int, location_name: String, world_vars: Dictionary, lore_count: int, progression_data: Dictionary = {}) -> bool:
	var save_json := ChronicleRuntime.export_save_json()
	if save_json.length() < 10:
		return false

	var f := FileAccess.open(get_slot_path(slot_index), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(save_json)
	f.close()

	var meta := {
		"slot": slot_index,
		"day": ChronicleRuntime.current_day,
		"time_slot": ChronicleRuntime.current_time_slot,
		"location_name": location_name,
		"reef_health": int(world_vars.get("reef_health", 65)),
		"lore_count": lore_count,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"progression": progression_data,
	}
	var mf := FileAccess.open(get_meta_path(slot_index), FileAccess.WRITE)
	if mf != null:
		mf.store_string(JSON.stringify(meta, "\t"))
		mf.close()
	return true


func load_from_slot(slot_index: int) -> Dictionary:
	var path := get_slot_path(slot_index)
	if not FileAccess.file_exists(path):
		return {"ok": false, "reason": "Empty slot"}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "reason": "Cannot read slot"}
	var raw := f.get_as_text()
	f.close()
	var ok := ChronicleRuntime.import_save_json(raw)
	if not ok:
		return {"ok": false, "reason": "Rust import_save_json failed"}
	var parsed: Variant = JSON.parse_string(raw)
	var loc := "mangrove_terrace"
	if typeof(parsed) == TYPE_DICTIONARY:
		loc = str(parsed.get("current_location", "mangrove_terrace"))
	var summary := get_slot_summary(slot_index)
	return {"ok": true, "location_id": loc, "progression": summary.get("progression", {})}


func load_autosave() -> Dictionary:
	if not FileAccess.file_exists(ChronicleRuntime.SAVE_PATH):
		return {"ok": false, "reason": "No autosave"}
	var f := FileAccess.open(ChronicleRuntime.SAVE_PATH, FileAccess.READ)
	if f == null:
		return {"ok": false, "reason": "Cannot open autosave"}
	var raw := f.get_as_text()
	f.close()
	var ok := ChronicleRuntime.import_save_json(raw)
	if not ok:
		return {"ok": false, "reason": "Autosave import failed"}
	var parsed: Variant = JSON.parse_string(raw)
	var loc := "mangrove_terrace"
	if typeof(parsed) == TYPE_DICTIONARY:
		loc = str(parsed.get("current_location", "mangrove_terrace"))
	return {"ok": true, "location_id": loc}


func get_slot_summary(slot_index: int) -> Dictionary:
	var mpath := get_meta_path(slot_index)
	if FileAccess.file_exists(mpath):
		var f := FileAccess.open(mpath, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				return parsed
	if has_slot(slot_index):
		return {"slot": slot_index, "location_name": "Saved Voyage", "day": 1, "reef_health": 65, "lore_count": 0}
	return {}
