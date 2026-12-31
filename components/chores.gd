class_name Chores
extends Node
## The mistletoe stays hidden until the player has looked at every one of `things`.

@export var things: Array[Interactable] = []
@export var reward: Node3D

var _left := {}
var _glows := {}   # a soft light on each thing still to be looked at


func _ready() -> void:
	for thing in things:
		_left[thing] = true
		_glows[thing] = _glow(thing)
		thing.interacted.connect(func(_by: Node) -> void: _seen(thing))
	_show_reward(false)


## The next thing still to look at, or null when all are seen.
func next_thing() -> Interactable:
	return null if _left.is_empty() else _left.keys()[0]


func _seen(thing: Interactable) -> void:
	_left.erase(thing)
	if _glows.has(thing):
		_glows[thing].queue_free()
		_glows.erase(thing)
	if _left.is_empty() and not GameState.has_flag(&"chores_done"):
		_show_reward(true)
		Puff.over(reward)
		GameState.set_flag(&"chores_done")


func _glow(thing: Node3D) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.75, 0.4)
	light.omni_range = 1.1
	light.light_energy = 0.4
	light.position = Vector3(0, 0.3, 0)
	thing.add_child.call_deferred(light)
	var pulse := create_tween().bind_node(light).set_loops()
	pulse.tween_property(light, "light_energy", 1.1, 1.2)
	pulse.tween_property(light, "light_energy", 0.4, 1.2)
	return light


func _show_reward(on: bool) -> void:
	reward.visible = on
	for shape: CollisionShape3D in reward.find_children("*", "CollisionShape3D", true, false):
		shape.set_deferred("disabled", not on)
