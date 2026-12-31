extends Node3D
## Puts a night-view window behind every curtain under `furniture`.

@export var furniture: Node3D
@export var house_center := Vector3(-1.2, 1.2, 0.5)


func _ready() -> void:
	for curtain: Node3D in furniture.get_children():
		if curtain.name.begins_with("Curtains"):
			_build(curtain)


func _build(curtain: Node3D) -> void:
	var bounds := AABB()
	for mesh: MeshInstance3D in curtain.find_children("*", "MeshInstance3D", true, false):
		var box := global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	var thin := 0 if bounds.size.x < bounds.size.z else 2
	var wide := 2 - thin
	var out := signf(bounds.get_center()[thin] - house_center[thin])   # toward the wall
	var at := bounds.get_center()
	at[thin] += out * (bounds.size[thin] / 2.0 - 0.02)
	var width := bounds.size[wide] * 0.7
	var height := bounds.size.y * 0.6
	_pane(at, thin, wide, width, height, Color(0.07, 0.11, 0.26), 0.01)
	var wood := Color(0.35, 0.2, 0.1)
	for offset: Vector2 in [Vector2(-0.5, 0), Vector2(0, 0), Vector2(0.5, 0)]:
		var post := at
		post[wide] += offset.x * width
		_pane(post, thin, wide, 0.05, height, wood, 0.03)
	for y: float in [-0.5, 0.0, 0.5]:
		_pane(at + Vector3(0, y * height, 0), thin, wide, width + 0.05, 0.05, wood, 0.03)


func _pane(at: Vector3, thin: int, wide: int, width: float, height: float, color: Color, depth: float) -> void:
	var size := Vector3(0, height, 0)
	size[thin] = depth
	size[wide] = width
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)
