class_name ReactiveWorldDirector
extends Node
## Runtime Reactive World & Continuity Director for Canopy of Salt & Glass.
##
## Loads canonical data directly from `res://lore/db/*.json` (Single Source of Truth)
## to evaluate active World Mutations, Public Transit availability, NPC Posture Tiers,
## Anti-Soft-Lock Continuity Contracts, and Non-Violent Encounter Countermeasures.

const DB_REACTIVE := "res://lore/db/reactive_world_events.json"
const DB_REALM := "res://lore/db/realm_and_locations.json"
const DB_NPCS := "res://lore/db/npcs.json"
const DB_ENEMIES := "res://lore/db/enemies_and_hazards.json"
const DB_VEHICLES := "res://lore/db/vehicles.json"

var surprise_events: Array = []
var world_mutation_rules: Array = []
var npc_posture_tiers: Array = []
var continuity_contracts: Dictionary = {}
var transit_routes: Array = []
var locations_by_id: Dictionary = {}
var npcs_by_id: Dictionary = {}
var enemies_by_id: Dictionary = {}
var vehicles_by_id: Dictionary = {}


func _ready() -> void:
	load_databases()


func load_databases() -> void:
	var reactive := _load_json_dict(DB_REACTIVE)
	surprise_events = reactive.get("surprise_events", [])
	world_mutation_rules = reactive.get("world_mutation_rules", [])
	npc_posture_tiers = reactive.get("npc_posture_tiers", [])
	continuity_contracts.clear()
	for cc in reactive.get("continuity_contracts", []):
		if typeof(cc) == TYPE_DICTIONARY and cc.has("milestone_quest_id"):
			continuity_contracts[str(cc["milestone_quest_id"])] = cc

	var realm := _load_json_dict(DB_REALM)
	transit_routes = realm.get("transit_routes", [])
	locations_by_id.clear()
	for loc in realm.get("locations", []):
		if typeof(loc) == TYPE_DICTIONARY and loc.has("id"):
			locations_by_id[str(loc["id"])] = loc

	var npcs_doc := _load_json_dict(DB_NPCS)
	npcs_by_id.clear()
	for n in npcs_doc.get("npcs", []):
		if typeof(n) == TYPE_DICTIONARY and n.has("id"):
			npcs_by_id[str(n["id"])] = n

	var enemies_doc := _load_json_dict(DB_ENEMIES)
	enemies_by_id.clear()
	for e in enemies_doc.get("enemies", []):
		if typeof(e) == TYPE_DICTIONARY and e.has("id"):
			enemies_by_id[str(e["id"])] = e

	var veh_doc := _load_json_dict(DB_VEHICLES)
	vehicles_by_id.clear()
	for v in veh_doc.get("vehicles", []):
		if typeof(v) == TYPE_DICTIONARY and v.has("id"):
			vehicles_by_id[str(v["id"])] = v


func evaluate_condition(expr: String, world_vars: Dictionary) -> bool:
	var cleaned := expr.strip_edges()
	if cleaned.is_empty() or cleaned.to_lower() == "always":
		return true

	for op in [">=", "<=", "=="]:
		var idx := cleaned.find(op)
		if idx != -1:
			var var_name := cleaned.substr(0, idx).strip_edges()
			var raw_rhs := cleaned.substr(idx + op.length()).strip_edges()
			if not world_vars.has(var_name):
				return false
			var lhs: Variant = world_vars[var_name]
			if raw_rhs.to_lower() == "true" or raw_rhs.to_lower() == "false":
				var bval := raw_rhs.to_lower() == "true"
				return bool(lhs) == bval
			if raw_rhs.is_valid_int():
				var ival := int(raw_rhs)
				var ilhs := int(lhs)
				if op == ">=":
					return ilhs >= ival
				if op == "<=":
					return ilhs <= ival
				return ilhs == ival
	return false


func get_active_world_mutations(world_vars: Dictionary) -> Array:
	var active: Array = []
	for rule in world_mutation_rules:
		if typeof(rule) == TYPE_DICTIONARY and evaluate_condition(str(rule.get("condition", "")), world_vars):
			active.append(rule)
	return active


func get_available_transit_routes(location_id: String, time_slot: String, world_vars: Dictionary) -> Array:
	var available: Array = []
	for route in transit_routes:
		if typeof(route) != TYPE_DICTIONARY:
			continue
		var stops: Array = route.get("stops", [])
		var slots: Array = route.get("active_time_slots", [])
		if not (location_id in stops) or not (time_slot in slots):
			continue
		var disrupt := str(route.get("disruption_condition", ""))
		if not disrupt.is_empty() and evaluate_condition(disrupt, world_vars):
			continue
		available.append(route)
	return available


func get_npc_posture(npc_id: String, npc_stats: Dictionary) -> Dictionary:
	var trust_val := int(npc_stats.get("trust", 0))
	var harmony_val := int(npc_stats.get("harmony", 0))
	var score := int(round((float(trust_val) + float(harmony_val)) * 0.5))

	var tier_id := "posture_cordial"
	if score <= -15 or trust_val <= -20 or harmony_val <= -20:
		tier_id = "posture_estranged"
	elif score < 0 or trust_val < 0 or harmony_val < 0:
		tier_id = "posture_wary"
	elif score >= 65:
		tier_id = "posture_confidant"
	elif score >= 35:
		tier_id = "posture_trusted_ally"

	var tier_data: Dictionary = {}
	for t in npc_posture_tiers:
		if typeof(t) == TYPE_DICTIONARY and str(t.get("id", "")) == tier_id:
			tier_data = t
			break

	var npc_record: Dictionary = npcs_by_id.get(npc_id, {})
	return {
		"npc_id": npc_id,
		"score": score,
		"tier_id": tier_id,
		"tier": tier_data,
		"reactive_profile": npc_record.get("reactive_profile", {}),
	}


func get_continuity_fallback(milestone_quest_id: String) -> Dictionary:
	return continuity_contracts.get(milestone_quest_id, {})


func get_continuity_fallback_for_npc(npc_id: String) -> Array:
	var matches: Array = []
	for cc in continuity_contracts.values():
		if typeof(cc) == TYPE_DICTIONARY and str(cc.get("primary_npc_id", "")) == npc_id:
			matches.append(cc)
	return matches


func get_posture_color(tier_id: String) -> Color:
	match tier_id:
		"posture_confidant":
			return Color(1.0, 0.88, 0.36, 1.0)
		"posture_trusted_ally":
			return Color(0.42, 0.96, 0.72, 1.0)
		"posture_wary":
			return Color(1.0, 0.68, 0.28, 1.0)
		"posture_estranged":
			return Color(1.0, 0.34, 0.42, 1.0)
		_:
			return Color(0.95, 0.99, 0.96, 1.0)


func build_reactive_npc_preamble(npc_id: String, npc_stats: Dictionary, world_vars: Dictionary) -> String:
	var posture := get_npc_posture(npc_id, npc_stats)
	var tier_id := str(posture.get("tier_id", "posture_cordial"))
	var tier_data: Dictionary = posture.get("tier", {})
	var profile: Dictionary = posture.get("reactive_profile", {})
	var lines: Array[String] = []

	if tier_id == "posture_estranged":
		var alien := str(profile.get("alienated_behavior", tier_data.get("dialogue_behavior", "Guarded and distant.")))
		lines.append("[Estranged] %s" % alien)
		var fallbacks := get_continuity_fallback_for_npc(npc_id)
		if not fallbacks.is_empty():
			var fb_names: Array[String] = []
			for f_id in fallbacks[0].get("fallback_npc_ids", []):
				var frec: Dictionary = npcs_by_id.get(str(f_id), {})
				fb_names.append(str(frec.get("name", f_id)))
			lines.append("[Continuity Path Active] Main story remains open via: %s." % ", ".join(fb_names))
	elif tier_id == "posture_wary":
		lines.append("[Wary] %s" % str(tier_data.get("dialogue_behavior", "Watches your recent actions cautiously.")))
	elif tier_id == "posture_confidant" or tier_id == "posture_trusted_ally":
		var warm := str(profile.get("warm_ally_behavior", tier_data.get("dialogue_behavior", "Greets you warmly.")))
		lines.append("[%s] %s" % [tier_id.replace("posture_", "").replace("_", " ").capitalize(), warm])

	# Surface immediate live world-state context
	if bool(world_vars.get("kelp_blight_active", false)):
		lines.append("[World Crisis] Violet Kelp Blight spores are active on the inner reef.")
	elif int(world_vars.get("reef_health", 65)) <= 45:
		lines.append("[World Crisis] Reef vitality has fallen critically (%d) — lantern-rays are migrating away." % int(world_vars.get("reef_health", 0)))
	if bool(world_vars.get("pact_publicly_known", false)):
		lines.append("[Canopy News] The Living Silicon Pact between Elder Sable and Echo-Seven is public knowledge.")
	if int(world_vars.get("syndicate_pressure", 60)) <= 30:
		lines.append("[Canopy News] Halite Syndicate dredging pressure has eased across Meridian Junction.")

	return "\n".join(lines)


func get_zone_enemies(location_id: String, time_slot: String) -> Array:
	var result: Array = []
	for enm in enemies_by_id.values():
		if typeof(enm) != TYPE_DICTIONARY:
			continue
		if location_id in enm.get("habitat_locations", []) and time_slot in enm.get("active_time_slots", []):
			result.append(enm)
	return result


func resolve_non_lethal_encounter(enemy_id: String, player_items: Array) -> Dictionary:
	var enm: Dictionary = enemies_by_id.get(enemy_id, {})
	if enm.is_empty():
		return {"ok": false, "reason": "Unknown adversary id"}
	var counters: Array = enm.get("countermeasure_items", [])
	var matched: Array[String] = []
	for item_id in counters:
		if str(item_id) in player_items:
			matched.append(str(item_id))
	return {
		"ok": not matched.is_empty(),
		"enemy_id": enemy_id,
		"enemy_name": str(enm.get("name", enemy_id)),
		"matched_countermeasures": matched,
		"non_lethal_resolution": str(enm.get("non_lethal_resolution", "")),
		"drops": enm.get("drops", []),
	}


func get_time_slot_palette(time_slot: String) -> Dictionary:
	match time_slot:
		"sun_rise":
			return {
				"sky": Color(0.95, 0.78, 0.56, 1.0),
				"sun": Color(1.0, 0.88, 0.70, 1.0),
				"ambient": 0.58,
			}
		"zenith_tide":
			return {
				"sky": Color(0.45, 0.88, 0.92, 1.0),
				"sun": Color(0.95, 1.0, 0.88, 1.0),
				"ambient": 0.65,
			}
		"twilight_glow":
			return {
				"sky": Color(0.84, 0.48, 0.44, 1.0),
				"sun": Color(1.0, 0.62, 0.42, 1.0),
				"ambient": 0.46,
			}
		"deep_night":
			return {
				"sky": Color(0.06, 0.14, 0.24, 1.0),
				"sun": Color(0.32, 0.88, 0.78, 1.0),
				"ambient": 0.34,
			}
		_:
			return {
				"sky": Color(0.45, 0.88, 0.92, 1.0),
				"sun": Color(0.95, 1.0, 0.88, 1.0),
				"ambient": 0.55,
			}


func _load_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	return {}
