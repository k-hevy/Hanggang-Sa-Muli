class_name Switch
extends Interactable
## A thing the player can turn on and off: a lamp or the TV.

enum Kind { LIGHT, TV }

@export var kind := Kind.LIGHT
@export var target: Node3D   ## the lamp or the TV
@export var box := Vector3(0.25, 0.25, 0.25)

var _on := false
var _screen: MeshInstance3D


func _ready() -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = box
	add_child(shape)
	interacted.connect(_toggle)
	prompt_text = ["Switch: The light", "Turn on: The TV"][kind]


## The TV picture flickers while it is on.
func _process(_delta: float) -> void:
	if _screen and _screen.visible:
		var t := Time.get_ticks_msec() * 0.001
		var glow := 0.85 + 0.1 * sin(t * 13.0) + 0.05 * sin(t * 47.0)
		(_screen.material_override as StandardMaterial3D).albedo_color = Color(0.45, 0.65, 1.0) * glow


func _toggle(_by: Node = null) -> void:
	_on = not _on
	Audio.play_sfx("light_switch")
	match kind:
		Kind.LIGHT:
			# decided by how bright the lamp is right now, so the first press always does something
			target.light_energy = 0.0 if target.light_energy > 0.2 else 1.2
		Kind.TV:
			if _screen == null:
				_build_screen()
			_screen.visible = _on
			if _on:
				Audio.play_sfx("interact_look")

## A glowing picture just in front of the TV model, on the side facing the couch (-x).
func _build_screen() -> void:
	var bounds := AABB()
	for mesh: MeshInstance3D in target.find_children("*", "MeshInstance3D", true, false):
		var part := mesh.global_transform * mesh.get_aabb()
		bounds = part if bounds.size == Vector3.ZERO else bounds.merge(part)
	var quad := QuadMesh.new()
	quad.size = Vector2(bounds.size.z * 0.7, bounds.size.y * 0.5)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.45, 0.65, 1.0)
	_screen = MeshInstance3D.new()
	_screen.mesh = quad
	_screen.material_override = glow
	add_child(_screen)
	var centre := bounds.get_center()
	_screen.global_position = Vector3(bounds.position.x - 0.01, centre.y, centre.z)
	_screen.global_rotation = Vector3(0, -PI / 2, 0)
