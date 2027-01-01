class_name Switch
extends Interactable
## A thing the player can turn on and off: a lamp or the TV.

enum Kind { LIGHT, TV }

@export var kind := Kind.LIGHT
@export var target: Node3D   ## the lamp or the TV
@export var box := Vector3(0.25, 0.25, 0.25)

var _on := false
var _screen: MeshInstance3D   ## the TV model's mesh
var _slot := -1               ## which of its surfaces is the glass
var _glow := StandardMaterial3D.new()


func _ready() -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = box
	add_child(shape)
	interacted.connect(_toggle)
	prompt_text = ["Switch: The light", "Turn on: The TV"][kind]


## The TV picture flickers while it is on.
func _process(_delta: float) -> void:
	if kind == Kind.TV and _on:
		var now := Time.get_ticks_msec() * 0.001
		var glow := 0.85 + 0.1 * sin(now * 13.0) + 0.05 * sin(now * 47.0)
		_glow.albedo_color = Color(0.45, 0.65, 1.0) * glow


func _toggle(_by: Node = null) -> void:
	_on = not _on
	Audio.play_sfx("light_switch")
	match kind:
		Kind.LIGHT:
			# decided by how bright the lamp is right now, so the first press always does something
			target.light_energy = 0.0 if target.light_energy > 0.2 else 1.2
		Kind.TV:
			if _screen == null:
				_find_screen()
			if _screen:
				_screen.set_surface_override_material(_slot, _glow if _on else null)
			if _on:
				Audio.play_sfx("interact_look")


## The model already has its own glass (the "tvScreen" material), so light that up.
func _find_screen() -> void:
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mesh: MeshInstance3D in target.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			if mesh.mesh.surface_get_material(i).resource_name == "tvScreen":
				_screen = mesh
				_slot = i
				return
	push_warning("Switch: no 'tvScreen' surface on the TV.")
