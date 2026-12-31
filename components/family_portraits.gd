@tool
extends Node3D
## Framed family photos on the walls of the house. Each line of HANGINGS is
## [photo, position, turn in degrees, width]. Move or add photos by editing it.
## The photos are renders of the game's own character models (assets/portraits).

# turn: 0 faces +Z, 180 faces -Z, 90 faces +X, -90 faces -X
const HANGINGS := [
	# the whole family above the TV
	["family", Vector3(0.93, 1.98, -2.4), -90.0, 1.1],
	# Lolo alone, in the hallway to the bedrooms
	["lolo", Vector3(2.3, 1.6, 0.93), 180.0, 0.46],
]


func _ready() -> void:
	for child in get_children():
		child.free()
	var wood := _material(Color(0.28, 0.15, 0.07))
	var gold := _material(Color(0.78, 0.58, 0.27))
	for hanging: Array in HANGINGS:
		var photo: Texture2D = load("res://assets/portraits/%s.jpg" % hanging[0])
		var width: float = hanging[3]
		var size := Vector2(width, width * photo.get_height() / photo.get_width())
		var frame := Node3D.new()
		frame.position = hanging[1]
		frame.rotation_degrees.y = hanging[2]
		add_child(frame)   # not owned by the scene, so it is never saved into it
		_box(frame, Vector3(size.x + 0.09, size.y + 0.09, 0.03), 0.015, wood)
		_box(frame, Vector3(size.x + 0.03, size.y + 0.03, 0.006), 0.032, gold)
		var picture := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = size
		var paper := _material(Color.WHITE)
		paper.albedo_texture = photo
		quad.material = paper
		picture.mesh = quad
		picture.position.z = 0.037
		frame.add_child(picture)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material


func _box(parent: Node3D, size: Vector3, depth: float, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position.z = depth
	parent.add_child(instance)
