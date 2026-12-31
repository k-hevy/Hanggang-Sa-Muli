@tool
extends Node3D
## The world outside the windows: night sky, ground, road and lit neighbour houses.


func _ready() -> void:
	var sky := SphereMesh.new()
	sky.radius = 70.0
	sky.height = 140.0
	sky.flip_faces = true
	_add(sky, Vector3.ZERO, Color(0.04, 0.06, 0.14), true)
	_box(Vector3(120, 0.1, 120), Vector3(0, -0.25, 0), Color(0.07, 0.12, 0.07))
	_box(Vector3(120, 0.1, 4), Vector3(0, -0.18, -11), Color(0.08, 0.08, 0.09))
	var rng := RandomNumberGenerator.new()
	rng.seed = 24   # the same neighbourhood every time
	var pines: PackedScene = load("res://assets/kit/props/PinetreeGroup.glb")
	for at: Vector3 in [Vector3(-12, -0.2, -6), Vector3(10, -0.2, -7), Vector3(-11, -0.2, 7), Vector3(11, -0.2, 6)]:
		var tree: Node3D = pines.instantiate()
		tree.position = at
		tree.rotation.y = rng.randf() * TAU
		add_child(tree)
	for x in range(-24, 25, 8):
		for z: float in [-18.0, 14.0]:
			var at := Vector3(x + rng.randf_range(-1, 1), 0, z + rng.randf_range(-1, 1))
			var height := rng.randf_range(2.4, 4.0)
			_box(Vector3(5, height, 4), at + Vector3(0, height / 2, 0), Color.from_hsv(rng.randf(), 0.3, 0.22))
			_box(Vector3(5.6, 0.3, 4.6), at + Vector3(0, height + 0.15, 0), Color(0.2, 0.08, 0.06))
			var face := -signf(z) * 2.05
			for side: float in [-1.3, 1.3]:
				_box(Vector3(0.9, 0.8, 0.05), at + Vector3(side, 1.4, face), Color(1, 0.75, 0.35), true)
			_box(Vector3(0.45, 0.45, 0.1), at + Vector3(0, 2.0, face), Color.from_hsv(rng.randf(), 0.7, 1), true).rotation.z = PI / 4
	for i in 120:   # stars
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.15, 1), rng.randf_range(-1, 1)).normalized()
		_box(Vector3.ONE * 0.2, dir * 60.0, Color.WHITE, true)


func _box(size: Vector3, at: Vector3, color: Color, glow := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(mesh, at, color, glow)


func _add(mesh: PrimitiveMesh, at: Vector3, color: Color, unshaded: bool) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)
	return node
