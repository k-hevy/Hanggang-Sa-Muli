extends Node3D
class_name Warmth

signal lit

const SPARKLE := preload("res://components/sparkle.gd")

@export var light: OmniLight3D
@export var glow_mesh: MeshInstance3D
## Imported models are made of many meshes. Point this at the node that holds them
## and every mesh glows. (A PropModel next to this node is found automatically.)
@export var glow_root: Node3D
@export var warm_energy: float = 1.2
@export var warm_color: Color = Color(1.0, 0.75, 0.4)
@export var cold_color: Color = Color(0.75, 0.78, 0.88)
@export var duration: float = 1.5
## Models keep their own colours when lit. Untick to tint them warm instead.
@export var keep_model_colors: bool = true

@export_group("Memory glow")
## Already glowing when the scene loads. Tick this on the objects that glow in a memory.
@export var start_lit: bool = false

@export_group("Hint pulse")
## Pulse gently from the start. Use it on an object the player should walk up to.
@export var auto_hint: bool = false
@export_range(0.0, 1.0) var hint_strength: float = 0.6
@export var hint_time: float = 1.2   ## seconds for each half of the pulse

var is_lit: bool = false
var _glow: Array[Dictionary] = []   # one entry per material: {mat, albedo, had_emission, emission, energy, model}
var _current := 0.0
var _hint_tween: Tween


func _ready() -> void:
	add_to_group(&"warmth")
	_collect_glow()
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
	for step: float in [0.7, 0.15, 0.85, 0.4]:   # catches like an old bulb
		t.tween_method(_set_state, step, step, 0.09)
	t.tween_method(_set_state, 0.4, 1.0, duration)
	t.finished.connect(func(): lit.emit())


func start_hint() -> void:
	if is_lit or _hint_tween:
		return
	if get_parent() is Node3D:
		SPARKLE.glitter.call_deferred(get_parent())
	_hint_tween = create_tween().set_loops()
	_hint_tween.tween_method(_set_state, 0.0, hint_strength, hint_time).set_trans(Tween.TRANS_SINE)
	_hint_tween.tween_method(_set_state, hint_strength, 0.0, hint_time).set_trans(Tween.TRANS_SINE)


func stop_hint(reset: bool = true) -> void:
	if _hint_tween:
		_hint_tween.kill()
		_hint_tween = null
	if reset and not is_lit:
		_set_state(0.0)
		var dust := get_parent().get_node_or_null("Glitter")
		if dust:
			dust.free()


## Finds every mesh that should glow and gives each material its own copy.
func _collect_glow() -> void:
	var meshes: Array[MeshInstance3D] = []
	var is_model := false
	var prop_model := _find_prop_model()
	if prop_model and prop_model.has_model():
		_add_meshes(prop_model, meshes)
		is_model = true
	elif glow_root:
		_add_meshes(glow_root, meshes)
		is_model = true
	elif glow_mesh:
		meshes.append(glow_mesh)
	for mesh in meshes:
		var surface_count := mesh.mesh.get_surface_count() if mesh.mesh else 0
		for surface in surface_count:
			var base := mesh.get_active_material(surface) as StandardMaterial3D
			if base == null:
				continue
			var mat := base.duplicate() as StandardMaterial3D
			mesh.set_surface_override_material(surface, mat)
			_glow.append({"mat": mat, "albedo": base.albedo_color, "had_emission": base.emission_enabled,
					"emission": base.emission, "energy": base.emission_energy_multiplier, "model": is_model})
			mat.emission_enabled = true


func _find_prop_model() -> PropModel:
	if get_parent() == null:
		return null
	for sibling in get_parent().get_children():
		if sibling is PropModel:
			return sibling
	return null


func _add_meshes(root: Node, into: Array[MeshInstance3D]) -> void:
	if root is MeshInstance3D:
		into.append(root)
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		into.append(mesh)


func _set_state(v: float) -> void:
	_current = v
	if light:
		light.light_energy = lerpf(0.0, warm_energy, v)
		light.light_color = cold_color.lerp(warm_color, v)
	for g in _glow:
		var mat: StandardMaterial3D = g.mat
		var lit_tint: Color = Color.WHITE if (g.model and keep_model_colors) else warm_color
		mat.albedo_color = (g.albedo as Color) * cold_color.lerp(lit_tint, v)
		if g.had_emission:
			mat.emission = g.emission
			mat.emission_energy_multiplier = lerpf(0.0, maxf(g.energy, 1.0) * 1.5, v)   # models that already glow: switch their glow on
		else:
			mat.emission = warm_color
			mat.emission_energy_multiplier = lerpf(0.0, 0.12 if g.model else 2.0, v)   # a soft warm glow
