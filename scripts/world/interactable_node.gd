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


func _ready() -> void:
	_base_y = position.y


func _process(delta: float) -> void:
	if _pulse_timer > 0.0:
		_pulse_timer = maxf(0.0, _pulse_timer - delta)
		if _visual_mesh != null:
			var s := 1.0 + sin(_pulse_timer * 14.0) * 0.14
			_visual_mesh.scale = Vector3.ONE * s
	elif _visual_mesh != null and _visual_mesh.scale != Vector3.ONE:
		_visual_mesh.scale = Vector3.ONE


func on_player_interact() -> void:
	_pulse_timer = 0.65
	interacted.emit(self)


func set_label_color(col: Color) -> void:
	if _label != null:
		_label.modulate = col
