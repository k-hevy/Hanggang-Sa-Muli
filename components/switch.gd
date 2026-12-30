class_name Switch
extends Interactable
## A thing the player can turn on and off: a lamp, the TV or a curtain.

enum Kind { LIGHT, TV, CURTAIN }

@export var kind := Kind.LIGHT
@export var target: Node3D   ## the lamp, the TV or the curtain
@export var box := Vector3(0.25, 0.25, 0.25)

var _on := false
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
			target.visible = not _on
		Kind.CURTAIN:
			create_tween().tween_property(target, "scale:x", target.scale.x * (0.35 if _on else 1.0 / 0.35), 0.5)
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
