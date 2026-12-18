extends Node3D
class_name Warmth

signal lit

@export var light: OmniLight3D
@export var glow_mesh: MeshInstance3D
@export var warm_energy: float = 2.5
@export var warm_color: Color = Color(1.0, 0.75, 0.4)
@export var cold_color: Color = Color(0.5, 0.55, 0.65)
@export var duration: float = 1.5

var is_lit: bool = false
var _mat: StandardMaterial3D

func _ready() -> void:
	add_to_group(&"warmth")
	if glow_mesh:
		_mat = (glow_mesh.get_active_material(0) as StandardMaterial3D).duplicate()
		glow_mesh.set_surface_override_material(0, _mat)
		_mat.emission_enabled = true
	_set_state(0.0)


func light_up() -> void:
	if is_lit:
		return
	is_lit = true
	var t := create_tween()
	t.tween_method(_set_state, 0.0, 1.0, duration)
	t.finished.connect(func(): lit.emit())


func _set_state(v: float) -> void:
	if light:
		light.light_energy = lerpf(0.0, warm_energy, v)
		light.light_color = cold_color.lerp(warm_color, v)
	if _mat:
		_mat.albedo_color = cold_color.lerp(warm_color, v)
		_mat.emission = warm_color
		_mat.emission_energy_multiplier = lerpf(0.0, 2.0, v)
