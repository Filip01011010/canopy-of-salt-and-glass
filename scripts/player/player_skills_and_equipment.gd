class_name PlayerSkillsAndEquipment
extends Node
## Live Player Skill Tree (5 Solarpunk Branches / 20 Skills) & 4-Slot Equipment Loadout Manager.
##
## Loads canonical definitions from `res://lore/db/player_skills_and_equipment.json`,
## awards XP from every in-world player verb, quest, lore discovery, and encounter,
## lets players unlock skills & swap equipped gear live, and computes real physics &
## gameplay modifiers applied directly to `CanopyPlayerController`, `WorldVFXManager`,
## and world action interactions.

signal progression_changed()
signal skill_unlocked(skill_id: String, skill_name: String)
signal equipment_changed(slot_id: String, item_id: String)

const DB_PATH := "res://lore/db/player_skills_and_equipment.json"

var xp_sources: Dictionary = {}
var xp_per_skill_point: int = 80
var skill_branches: Array = []
var skills_by_id: Dictionary = {}
var equipment_slots: Array = []
var equippable_items: Dictionary = {}

# Live Player Progression State
var total_xp: int = 0
var branch_xp: Dictionary = {}
var skill_points_earned: int = 1  # Start with 1 skill point so players can specialize early!
var skill_points_spent: int = 0
var unlocked_skills: Dictionary = {}  # skill_id -> true
var equipped_by_slot: Dictionary = {
	"traversal_wing": "solar_glider_wing",
	"acoustic_instrument": "tuning_fork_chime",
	"salvage_utility": "kelp_harvester_shears",
	"diving_rig": "",
}


func _ready() -> void:
	load_database()


func load_database() -> void:
	if not FileAccess.file_exists(DB_PATH):
		return
	var f := FileAccess.open(DB_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	xp_sources = parsed.get("xp_sources", {})
	xp_per_skill_point = int(parsed.get("xp_per_skill_point", 80))
	skill_branches = parsed.get("skill_branches", [])
	equipment_slots = parsed.get("equipment_slots", [])
	equippable_items = parsed.get("equippable_items", {})

	skills_by_id.clear()
	for br in skill_branches:
		if typeof(br) != TYPE_DICTIONARY:
			continue
		var bid := str(br.get("id", ""))
		if not branch_xp.has(bid):
			branch_xp[bid] = 0
		for sk in br.get("skills", []):
			if typeof(sk) == TYPE_DICTIONARY and sk.has("id"):
				skills_by_id[str(sk["id"])] = sk


func reset_progression() -> void:
	total_xp = 0
	for k in branch_xp.keys():
		branch_xp[k] = 0
	skill_points_earned = 1
	skill_points_spent = 0
	unlocked_skills.clear()
	equipped_by_slot = {
		"traversal_wing": "solar_glider_wing",
		"acoustic_instrument": "tuning_fork_chime",
		"salvage_utility": "kelp_harvester_shears",
		"diving_rig": "",
	}
	progression_changed.emit()


func get_available_skill_points() -> int:
	return maxi(0, skill_points_earned - skill_points_spent)


func get_courier_level() -> int:
	return 1 + int(total_xp / maxf(float(xp_per_skill_point), 1.0))


func award_xp_for_source(source_key: String) -> Dictionary:
	var src: Dictionary = xp_sources.get(source_key, {})
	if src.is_empty():
		return {"xp": 0, "leveled_up": false}
	var base_xp := float(src.get("xp", 15))
	var branch := str(src.get("branch", "branch_diplomacy"))
	var mods := get_computed_modifiers()
	if branch == "branch_acoustics":
		base_xp *= float(mods.get("acoustic_xp_mult", 1.0))
	elif branch == "branch_deep_salvage":
		base_xp *= float(mods.get("salvage_xp_mult", 1.0))
	elif branch == "branch_diplomacy":
		base_xp *= float(mods.get("diplomacy_xp_mult", 1.0))
		if source_key == "GIVE_GIFT":
			base_xp *= float(mods.get("gift_xp_mult", 1.0))

	var gained := maxi(1, int(round(base_xp)))
	var prev_pts := skill_points_earned
	total_xp += gained
	branch_xp[branch] = int(branch_xp.get(branch, 0)) + gained
	skill_points_earned = 1 + int(total_xp / maxi(xp_per_skill_point, 1))
	var leveled := skill_points_earned > prev_pts
	progression_changed.emit()
	return {"xp": gained, "branch": branch, "leveled_up": leveled, "level": get_courier_level()}


func has_skill(skill_id: String) -> bool:
	return bool(unlocked_skills.get(skill_id, false))


func can_unlock_skill(skill_id: String) -> bool:
	if has_skill(skill_id) or not skills_by_id.has(skill_id):
		return false
	var sk: Dictionary = skills_by_id[skill_id]
	var cost := int(sk.get("cost", 1))
	if get_available_skill_points() < cost:
		return false
	var pre: Variant = sk.get("prerequisite")
	if pre != null and not str(pre).is_empty() and not has_skill(str(pre)):
		return false
	return true


func unlock_skill(skill_id: String) -> bool:
	if not can_unlock_skill(skill_id):
		return false
	var sk: Dictionary = skills_by_id[skill_id]
	skill_points_spent += int(sk.get("cost", 1))
	unlocked_skills[skill_id] = true
	skill_unlocked.emit(skill_id, str(sk.get("name", skill_id)))
	progression_changed.emit()
	return true


func equip_item(item_id: String, player_inventory: Array) -> bool:
	if not equippable_items.has(item_id):
		return false
	if not (item_id in player_inventory):
		return false
	var cfg: Dictionary = equippable_items[item_id]
	var slot_id := str(cfg.get("slot", ""))
	if slot_id.is_empty():
		return false
	equipped_by_slot[slot_id] = item_id
	equipment_changed.emit(slot_id, item_id)
	progression_changed.emit()
	return true


func auto_equip_upgrades(player_inventory: Array) -> Array[String]:
	var equipped_now: Array[String] = []
	for item_id in player_inventory:
		var iid := str(item_id)
		if not equippable_items.has(iid):
			continue
		var cfg: Dictionary = equippable_items[iid]
		var slot_id := str(cfg.get("slot", ""))
		var cur_id := str(equipped_by_slot.get(slot_id, ""))
		var cur_tier := int(equippable_items.get(cur_id, {}).get("tier", 0))
		if int(cfg.get("tier", 1)) > cur_tier:
			equipped_by_slot[slot_id] = iid
			equipped_now.append(iid)
			equipment_changed.emit(slot_id, iid)
	if not equipped_now.is_empty():
		progression_changed.emit()
	return equipped_now


func get_active_tool_actions() -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	for slot_def in equipment_slots:
		var sid := str(slot_def.get("id", ""))
		var iid := str(equipped_by_slot.get(sid, ""))
		if iid.is_empty() or not equippable_items.has(iid):
			continue
		var cfg: Dictionary = equippable_items[iid]
		actions.append({
			"slot": sid,
			"item_id": iid,
			"verb": str(cfg.get("active_verb", "")),
			"label": str(cfg.get("verb_label", iid)),
		})
	return actions


func get_computed_modifiers() -> Dictionary:
	var out := {
		"glide_speed_bonus": 0.0,
		"glide_sink_mult": 1.0,
		"thermal_lift_mult": 1.0,
		"skiff_speed_bonus": 0.0,
		"swim_speed_bonus": 0.0,
		"chime_ring_scale": 1.0,
		"acoustic_xp_mult": 1.0,
		"salvage_xp_mult": 1.0,
		"diplomacy_xp_mult": 1.0,
		"gift_xp_mult": 1.0,
		"reef_heal_bonus": 0.0,
		"reveal_ripple_weights": 0.0,
		"storm_stability": 0.0,
	}
	var add_keys := ["glide_speed_bonus", "skiff_speed_bonus", "swim_speed_bonus", "reef_heal_bonus", "reveal_ripple_weights", "storm_stability"]
	var mult_keys := ["glide_sink_mult", "thermal_lift_mult", "chime_ring_scale", "acoustic_xp_mult", "salvage_xp_mult", "diplomacy_xp_mult", "gift_xp_mult"]

	# 1. Aggregate unlocked skills
	for sk_id in unlocked_skills.keys():
		if not bool(unlocked_skills[sk_id]):
			continue
		var mods: Dictionary = skills_by_id.get(sk_id, {}).get("modifiers", {})
		for k in mods.keys():
			if k in add_keys:
				out[k] = float(out.get(k, 0.0)) + float(mods[k])
			elif k in mult_keys:
				out[k] = float(out.get(k, 1.0)) * float(mods[k])

	# 2. Aggregate equipped gear across all 4 slots
	for slot_id in equipped_by_slot.keys():
		var iid := str(equipped_by_slot[slot_id])
		if iid.is_empty() or not equippable_items.has(iid):
			continue
		var stats: Dictionary = equippable_items[iid].get("stats", {})
		for k in stats.keys():
			if k in add_keys:
				out[k] = float(out.get(k, 0.0)) + float(stats[k])
			elif k in mult_keys:
				out[k] = float(out.get(k, 1.0)) * float(stats[k])
	return out


func to_dict() -> Dictionary:
	return {
		"total_xp": total_xp,
		"branch_xp": branch_xp.duplicate(true),
		"skill_points_earned": skill_points_earned,
		"skill_points_spent": skill_points_spent,
		"unlocked_skills": unlocked_skills.duplicate(true),
		"equipped_by_slot": equipped_by_slot.duplicate(true),
	}


func from_dict(data: Dictionary) -> void:
	if data.is_empty():
		return
	total_xp = int(data.get("total_xp", 0))
	branch_xp = data.get("branch_xp", {}).duplicate(true)
	skill_points_earned = int(data.get("skill_points_earned", 1))
	skill_points_spent = int(data.get("skill_points_spent", 0))
	unlocked_skills = data.get("unlocked_skills", {}).duplicate(true)
	var eq: Variant = data.get("equipped_by_slot")
	if typeof(eq) == TYPE_DICTIONARY and not eq.is_empty():
		equipped_by_slot = eq.duplicate(true)
	progression_changed.emit()
