@tool
class_name PinoyProp
extends Node3D
## Low-poly Filipino household items built from simple shapes.
## Put it under an Examinable: it also gives that Examinable its collision box.

enum Kind { KESO_DE_BOLA, BIBINGKA, RICE_COOKER, BANIG, VIDEOKE, BALIKBAYAN_BOX, NOTE }

@export var kind := Kind.KESO_DE_BOLA


func _ready() -> void:
	match kind:
		Kind.KESO_DE_BOLA:
			var ball := SphereMesh.new()
			ball.radius = 0.1
			ball.height = 0.2
			_part(ball, Vector3(0, 0.1, 0), Color(0.75, 0.05, 0.05))
		Kind.BIBINGKA:
			_disc(0.17, 0.01, 0.0, Color(0.15, 0.4, 0.12))   # banana leaf
			_disc(0.12, 0.05, 0.01, Color(0.9, 0.65, 0.25))
		Kind.RICE_COOKER:
			_disc(0.15, 0.22, 0.0, Color(0.85, 0.85, 0.82))
			_disc(0.13, 0.04, 0.22, Color(0.6, 0.6, 0.62))
			_block(Vector3(0.05, 0.03, 0.01), Vector3(0, 0.06, 0.155), Color(0.9, 0.2, 0.1))
		Kind.BANIG:
			for i in 8:   # woven stripes
				_block(Vector3(0.9, 0.02, 0.2), Vector3(0, 0.01, i * 0.2 - 0.7), Color(0.75, 0.6, 0.35) if i % 2 else Color(0.5, 0.2, 0.35))
		Kind.VIDEOKE:
			_block(Vector3(0.55, 0.9, 0.4), Vector3(0, 0.45, 0), Color(0.12, 0.1, 0.12))
			_block(Vector3(0.42, 0.28, 0.02), Vector3(0, 0.66, 0.21), Color(0.2, 0.4, 0.8))
			for x: float in [-0.13, 0.13]:
				_block(Vector3(0.18, 0.18, 0.02), Vector3(x, 0.25, 0.21), Color(0.3, 0.3, 0.32))
		Kind.BALIKBAYAN_BOX:
			_block(Vector3(0.6, 0.45, 0.45), Vector3(0, 0.225, 0), Color(0.6, 0.43, 0.22))
			_block(Vector3(0.62, 0.02, 0.1), Vector3(0, 0.455, 0), Color(0.8, 0.7, 0.45))
	if kind == Kind.NOTE:
		_block(Vector3(0.16, 0.006, 0.22), Vector3(0, 0.003, 0), Color(0.95, 0.92, 0.8))
	if not Engine.is_editor_hint():   # in the editor it stays where you put it
		_fit.call_deferred()


func _fit() -> void:
	var sizes := [Vector3(0.22, 0.22, 0.22), Vector3(0.34, 0.12, 0.34), Vector3(0.32, 0.3, 0.32),
			Vector3(0.9, 0.08, 1.6), Vector3(0.55, 0.9, 0.42), Vector3(0.62, 0.46, 0.46), Vector3(0.25, 0.1, 0.3)]
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = sizes[kind]
	shape.position.y = sizes[kind].y / 2.0
	get_parent().add_child(shape)
	Surface.drop(get_parent())


func _disc(radius: float, height: float, y: float, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	_part(mesh, Vector3(0, y + height / 2.0, 0), color)


func _block(size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_part(mesh, at, color)


func _part(mesh: PrimitiveMesh, at: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	add_child(node)
