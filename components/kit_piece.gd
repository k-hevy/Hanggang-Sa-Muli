@tool
class_name KitPiece
extends Node3D
## One object taken out of a model pack, resized and stood on this node's origin.

@export var pack: PackedScene
@export var piece := ""          ## node name inside the pack
@export var width := 0.3         ## longest side along the floor, in metres
@export var solid := false       ## furniture the player can't walk through


func _ready() -> void:
	var source := pack.instantiate()
	var found := source.find_child(piece, true, false) as MeshInstance3D
	if found == null:
		push_warning("KitPiece: no '%s' in the pack." % piece)
		source.free()
		return
	var copy := MeshInstance3D.new()
	copy.mesh = found.mesh
	copy.transform.basis = found.transform.basis
	var parent := found.get_parent() as Node3D
	while parent and parent != source:
		copy.transform.basis = parent.transform.basis * copy.transform.basis
		parent = parent.get_parent() as Node3D
	source.free()
	var bounds := copy.transform * copy.get_aabb()
	var s := width / maxf(bounds.size.x, bounds.size.z)
	var base := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	copy.transform = Transform3D(copy.transform.basis.scaled(Vector3.ONE * s), -base * s)
	add_child(copy)
	if solid:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = bounds.size * s
		shape.position.y = bounds.size.y * s / 2.0
		var body := StaticBody3D.new()
		body.add_child(shape)
		add_child(body)
