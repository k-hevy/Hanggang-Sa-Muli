@tool
class_name PropModel
extends Node3D
## Swaps a placeholder box for a real model.
## Put a .glb in `model`. This node then:
##   - hides the placeholder mesh next to it
##   - shows the model, centred on the prop's position, with its lowest point resting there
##     (so it sits on whatever surface the prop is placed on; untick `sit_on_bottom` for hanging things)
##   - fits the prop's collision box around the model (when the game runs)
##   - lets a Warmth node next to it make the model glow
## It is a @tool script, so the model also shows in the editor. Editor copies are never saved.
## Leave this node at the prop's origin and use `offset` to nudge the model.

@export var model: PackedScene:
	set(value):
		model = value
		_rebuild_if_ready()
@export var model_scale := 1.0:
	set(value):
		model_scale = value
		_rebuild_if_ready()
@export_range(-180.0, 180.0) var yaw_degrees := 0.0:
	set(value):
		yaw_degrees = value
		_rebuild_if_ready()
@export var offset := Vector3.ZERO:
	set(value):
		offset = value
		_rebuild_if_ready()
@export var sit_on_bottom := true   ## the model's lowest point rests at the prop's position. Untick for hanging things (like the parol).
@export var fit_collision := true

var _visual: Node3D


func _enter_tree() -> void:
	if _visual == null:   # rebuilding on every return would throw away the glow
		_rebuild()


func has_model() -> bool:
	return _visual != null


func _rebuild_if_ready() -> void:
	if is_inside_tree():
		_rebuild()


func _rebuild() -> void:
	if _visual:
		remove_child(_visual)
		_visual.queue_free()
		_visual = null
	var prop := get_parent() as Node3D
	if prop == null:
		return
	var placeholder := _find_placeholder(prop)
	if model == null:
		if placeholder:
			placeholder.visible = true
		return

	_visual = model.instantiate() as Node3D
	_visual.scale = Vector3.ONE * model_scale
	_visual.rotation_degrees.y = yaw_degrees
	add_child(_visual)   # no owner on purpose: drawn, but never saved into the scene

	var box := _measure(_visual, prop)
	if box.size == Vector3.ZERO:
		return
	var shift := Vector3(-box.get_center().x, -box.position.y if sit_on_bottom else 0.0, -box.get_center().z) + offset
	_visual.position += shift
	box.position += shift
	if placeholder:
		placeholder.visible = false
	if fit_collision and not Engine.is_editor_hint():
		_fit_collision(prop, box)


## The placeholder is the prop's own box mesh (called Visual or MeshInstance3D).
func _find_placeholder(prop: Node) -> Node3D:
	for child in prop.get_children():
		if child is MeshInstance3D:
			return child
	return null


func _fit_collision(prop: Node, box: AABB) -> void:
	for child in prop.get_children():
		if child is CollisionShape3D:
			var shape := BoxShape3D.new()   # a fresh shape, so props that share a scene don't share a size
			shape.size = box.size
			child.shape = shape
			child.position = box.get_center()
			return


## Bounding box of every mesh in `root`, in `space`'s local coordinates.
func _measure(root: Node, space: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var to_local := space.global_transform.affine_inverse() * mesh.global_transform
		var box: AABB = to_local * mesh.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result
