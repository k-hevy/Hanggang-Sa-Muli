@tool
class_name PickupSpot
extends Interactable
## A small thing you can pick up or look at. Drag it anywhere in the editor:
## in game it rests on whatever is underneath it.

@export_file("*.glb") var model_path := "":   ## empty = a folded note
	set(value):
		model_path = value
		_build()
@export var size := 0.3:   ## longest side, in metres
	set(value):
		size = value
		_build()
@export var drop_to_surface := true   ## off = stays exactly where you put it

var _built: Array[Node] = []


func _ready() -> void:
	_build()
	if drop_to_surface and not Engine.is_editor_hint():
		_settle()


## Shows or hides it, and makes it usable or not.
func set_present(on: bool) -> void:
	visible = on
	enabled = on
	collision_layer = 1 if on else 0
	if on and drop_to_surface:
		_settle()


func _build() -> void:
	if not is_inside_tree():
		return
	for child in _built:
		child.free()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.45, 0.4, 0.45)
	shape.position.y = 0.15
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.85, 0.5)
	light.light_energy = 0.7
	light.omni_range = 0.8
	light.position.y = 0.3
	_built = [shape, _look(), light]
	for child in _built:
		add_child(child)   # no owner, so these are never saved into the scene


func _look() -> Node3D:
	if model_path == "":
		var paper := MeshInstance3D.new()
		var sheet := BoxMesh.new()
		sheet.size = Vector3(0.22, 0.01, 0.16)
		var cream := StandardMaterial3D.new()
		cream.albedo_color = Color(0.95, 0.9, 0.75)
		cream.emission_enabled = true
		cream.emission = Color(0.4, 0.35, 0.2)
		sheet.material = cream
		paper.mesh = sheet
		paper.position.y = 0.01
		return paper
	var holder := Node3D.new()
	var model: Node3D = (load(model_path) as PackedScene).instantiate()
	holder.add_child(model)
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var node: Node3D = mesh
		while node != holder:
			at = node.transform * at
			node = node.get_parent()
		var part := at * mesh.get_aabb()
		bounds = part if first else bounds.merge(part)
		first = false
	var shrink := size / maxf(bounds.get_longest_axis_size(), 0.001)
	holder.scale = Vector3.ONE * shrink
	holder.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * shrink
	return holder


func _settle() -> void:
	for i in 2:
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	var from := global_position + Vector3.UP * 0.4
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.0)
	ray.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit:
		global_position = hit.position
