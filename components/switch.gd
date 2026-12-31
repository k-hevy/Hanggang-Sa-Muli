class_name Switch
extends Interactable
## A thing the player can turn on and off: a lamp, the TV or a curtain.

enum Kind { LIGHT, TV, CURTAIN }

@export var kind := Kind.LIGHT
@export var target: Node3D   ## the lamp, the TV or the curtain
@export var box := Vector3(0.25, 0.25, 0.25)

var _on := false
var _energy := -1.0
var _home := []
var _screen: MeshInstance3D


func _ready() -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = box
	add_child(shape)
	interacted.connect(_toggle)
	prompt_text = ["Ilaw (light)", "Buksan ang TV", "Kurtina (curtain)"][kind]


func _toggle(_by: Node) -> void:
	_on = not _on
	Audio.play_sfx("light_switch")
	match kind:
		Kind.LIGHT:
			if _energy < 0.0:
				_energy = target.light_energy
			# a lamp that is nearly dark switches up, a bright one switches off
			var other := 1.2 if _energy < 0.4 else 0.0
			target.light_energy = other if _on else _energy
		Kind.CURTAIN:
			_slide_curtain()
		Kind.TV:
			if _screen == null:
				_screen = MeshInstance3D.new()
				_screen.mesh = QuadMesh.new()
				_screen.mesh.size = Vector2(0.7, 0.4)
				var glow := StandardMaterial3D.new()
				glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				glow.albedo_color = Color(0.45, 0.65, 1.0)
				_screen.material_override = glow
				target.add_child(_screen)
				_screen.global_position = target.global_position + Vector3(-0.12, 0.28, 0)
				_screen.rotation.y = -PI / 2 - target.global_rotation.y
			_screen.visible = _on
			if _on:
				Audio.play_sfx("interact_look")

## Gathers the curtain toward one end of its rail, along whichever side is wide.
func _slide_curtain() -> void:
	if _home.is_empty():
		var bounds := AABB()
		for mesh: MeshInstance3D in target.find_children("*", "MeshInstance3D", true, false):
			var box := target.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
			bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
		var axis := 0 if bounds.size.x > bounds.size.z else 2
		_home = [axis, bounds.position[axis], target.scale, target.position]
	var axis: int = _home[0]
	var scale_to: Vector3 = _home[2]
	var move_to: Vector3 = _home[3]
	if _on:
		scale_to[axis] *= 0.35
		move_to += target.transform.basis[axis].normalized() * _home[1] * _home[2][axis] * 0.65
	var tween := create_tween().set_parallel()
	tween.tween_property(target, "scale", scale_to, 0.5)
	tween.tween_property(target, "position", move_to, 0.5)
