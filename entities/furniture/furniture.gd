@tool
class_name Furniture
extends StaticBody3D
## One piece of kit furniture or decoration.
## Drop a .glb into `model` and place the node. Everything else is automatic:
##   - the kit is scaled once (KIT_SCALE) so every piece keeps the kit's proportions
##   - the model is centred on this node's position, so "position" means "centre of its footprint"
##   - a box collider is built from the model's size (untick `solid` for rugs, paintings, lights)
##
## This is a @tool script, so the model also shows up in the editor viewport.
## Those editor-only copies are never saved into the scene file.

## The kit's doors are 2.68 m tall. Ours are 2.1 m, so the whole kit shrinks by 2.1 / 2.68.
const KIT_SCALE := 0.78

@export var model: PackedScene:
	set(value):
		model = value
		if is_inside_tree():
			_rebuild()

@export var solid := true:   ## untick for paintings, rugs, ceiling lights, small decor
	set(value):
		solid = value
		if is_inside_tree():
			_rebuild()

var _built: Array[Node] = []   # everything this script added, so a rebuild can remove it cleanly


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	for node in _built:
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	_built.clear()

	if model == null:
		if not Engine.is_editor_hint():
			push_error("Furniture '%s' has no model." % name)
		return

	var visual := model.instantiate() as Node3D
	visual.scale = Vector3.ONE * KIT_SCALE
	add_child(visual)   # no owner set on purpose: it is drawn but never saved into the scene
	_built.append(visual)

	var box := _measure(visual)
	if box.size == Vector3.ZERO:
		return
	# centre the model on this node horizontally (height is left alone, so wall pieces keep their pivot height)
	var shift := Vector3(-box.get_center().x, 0.0, -box.get_center().z)
	visual.position += shift
	box.position += shift

	# colliders are only needed when the game runs
	if solid and not Engine.is_editor_hint():
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = box.size
		shape.shape = box_shape
		shape.position = box.get_center()
		add_child(shape)
		_built.append(shape)


## Bounding box of every mesh in `root`, in this node's local space.
func _measure(root: Node) -> AABB:
	var result := AABB()
	var first := true
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var to_local := global_transform.affine_inverse() * mesh.global_transform
		var box: AABB = to_local * mesh.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result
