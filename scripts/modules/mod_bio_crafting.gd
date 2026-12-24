class_name ModBioCrafting
extends ChronicleModule
## Tier-3 Pluggable Mechanics Module (`Mod_Bio_Crafting`).
## Loads canonical recipes directly from `res://lore/db/items_and_crafting.json` and executes
## geothermal fissure sealing (`SEAL_VENT`) and bio-silicon item crafting.

const ITEMS_DB_PATH := "res://lore/db/items_and_crafting.json"

var items_by_id: Dictionary = {}


func _init() -> void:
	module_id = "Mod_Bio_Crafting"
	load_recipes()


func load_recipes() -> void:
	items_by_id.clear()
	if not FileAccess.file_exists(ITEMS_DB_PATH):
		return
	var f := FileAccess.open(ITEMS_DB_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	for item in parsed.get("items", []):
		if typeof(item) == TYPE_DICTIONARY and item.has("id"):
			items_by_id[str(item["id"])] = item


func seal_vent(vent_target: String, sealant_item: String = "bio_sealant_gel") -> Dictionary:
	return emit_semantic_action("SEAL_VENT", vent_target, sealant_item)


func get_recipe(item_id: String) -> Array:
	var item: Dictionary = items_by_id.get(item_id, {})
	return item.get("crafting_recipe", [])


func can_craft_item(item_id: String, inventory_items: Array) -> bool:
	var recipe: Array = get_recipe(item_id)
	if recipe.is_empty():
		return false
	for ingredient in recipe:
		if not (str(ingredient) in inventory_items):
			return false
	return true


func get_craftable_item_ids(inventory_items: Array) -> Array[String]:
	var result: Array[String] = []
	for item_id in items_by_id.keys():
		if can_craft_item(str(item_id), inventory_items):
			result.append(str(item_id))
	result.sort()
	return result
