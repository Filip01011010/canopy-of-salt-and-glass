class_name CanopyInteractable
extends StaticBody3D
## Tap-to-Interact 3D world object for Canopy of Salt & Glass.
## Automatically triggered by `hybrid_touch_controller.gd` via `on_player_interact()`.

signal interacted(interactable: CanopyInteractable)

@export var interaction_kind: String = "lore_clue"  # npc | chime | kelp | coral | lore_clue | zone_portal | whale_hatch
@export var target_id: String = ""
@export var display_name: String = ""
@export var aux_id: String = ""

var _label: Label3D
var _visual_mesh: MeshInstance3D
var _character_rig: StylizedCharacterBuilder
var _base_y: float = 0.0
var _pulse_timer: float = 0.0


func configure(
	p_kind: String,
	p_target_id: String,
	p_display_name: String,
	p_mesh: Mesh,
	p_material: Material,
	p_shape: Shape3D,
	p_aux_id: String = "",
	p_label_height: float = 2.2
) -> void:
	interaction_kind = p_kind
	target_id = p_target_id
	display_name = p_display_name
	aux_id = p_aux_id

	if p_mesh != null:
		_visual_mesh = MeshInstance3D.new()
		_visual_mesh.mesh = p_mesh
		_visual_mesh.material_override = p_material
		add_child(_visual_mesh)

	var col := CollisionShape3D.new()
	col.shape = p_shape
	add_child(col)

	_label = Label3D.new()
	_label.text = display_name
	_label.position = Vector3(0.0, p_label_height, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 28
	_label.outline_size = 8
	_label.modulate = Color(0.95, 0.99, 0.96, 1.0)
	add_child(_label)


func attach_character_rig(faction_id: String, seed_offset: float = 0.0) -> void:
	if _visual_mesh != null:
		_visual_mesh.visible = false
	_character_rig = StylizedCharacterBuilder.new()
	_character_rig.name = "CharacterRig"
	_character_rig.position = Vector3(0.0, -0.85, 0.0)
	add_child(_character_rig)
	_character_rig.build_character(faction_id, false, seed_offset)


func _ready() -> void:
	_base_y = position.y
	add_to_group(&"canopy_interactables")


func _process(delta: float) -> void:
	var target_node: Node3D = _character_rig if _character_rig != null else _visual_mesh
	if _pulse_timer > 0.0:
		_pulse_timer = maxf(0.0, _pulse_timer - delta)
		if target_node != null:
			var s := 1.0 + sin(_pulse_timer * 14.0) * 0.12
			target_node.scale = Vector3.ONE * s
	elif target_node != null and target_node.scale != Vector3.ONE:
		target_node.scale = Vector3.ONE


func on_player_interact() -> void:
	_pulse_timer = 0.65
	interacted.emit(self)


func set_label_color(col: Color) -> void:
	if _label != null:
		_label.modulate = col
	if _character_rig != null:
		_character_rig.set_posture_gem_color(col)
