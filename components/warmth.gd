extends Node3D
class_name Warmth

signal lit

@export var light: OmniLight3D
@export var glow_mesh: MeshInstance3D
@export var warm_energy: float = 2.5
@export var warm_color: Color = Color(1.0, 0.75, 0.4)
@export var cold_color: Color = Color(0.5, 0.55, 0.65)
@export var duration: float = 1.5

@export_group("Memory glow")
## Already glowing when the scene loads. Tick this on the objects that glow in a memory.
@export var start_lit: bool = false

@export_group("Hint pulse")
## Pulse gently from the start. Use it on an object the player should walk up to.
@export var auto_hint: bool = false
@export_range(0.0, 1.0) var hint_strength: float = 0.25
@export var hint_time: float = 1.2   ## seconds for each half of the pulse

var is_lit: bool = false
var _mat: StandardMaterial3D
var _current := 0.0
var _hint_tween: Tween


func _ready() -> void:
	add_to_group(&"warmth")
	if glow_mesh:
		var base := glow_mesh.get_active_material(0) as StandardMaterial3D
		if base:
			_mat = base.duplicate()
			glow_mesh.set_surface_override_material(0, _mat)
			_mat.emission_enabled = true
	if start_lit:
		is_lit = true
		_set_state(1.0)
	else:
		_set_state(0.0)
		if auto_hint:
			start_hint()


func light_up() -> void:
	if is_lit:
		return
	is_lit = true
	stop_hint(false)   # keep the current brightness so the light doesn't jump
	var t := create_tween()
	t.tween_method(_set_state, _current, 1.0, duration)
	t.finished.connect(func(): lit.emit())


func start_hint() -> void:
	if is_lit or _hint_tween:
		return
	_hint_tween = create_tween().set_loops()
	_hint_tween.tween_method(_set_state, 0.0, hint_strength, hint_time).set_trans(Tween.TRANS_SINE)
	_hint_tween.tween_method(_set_state, hint_strength, 0.0, hint_time).set_trans(Tween.TRANS_SINE)


func stop_hint(reset: bool = true) -> void:
	if _hint_tween:
		_hint_tween.kill()
		_hint_tween = null
	if reset and not is_lit:
		_set_state(0.0)


func _set_state(v: float) -> void:
	_current = v
	if light:
		light.light_energy = lerpf(0.0, warm_energy, v)
		light.light_color = cold_color.lerp(warm_color, v)
	if _mat:
		_mat.albedo_color = cold_color.lerp(warm_color, v)
		_mat.emission = warm_color
		_mat.emission_energy_multiplier = lerpf(0.0, 2.0, v)
