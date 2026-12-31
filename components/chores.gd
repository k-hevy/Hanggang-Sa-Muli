class_name Chores
extends Node
## The mistletoe stays hidden until the player has looked at every one of `things`.

@export var things: Array[Interactable] = []
@export var reward: Node3D

var _left := {}


func _ready() -> void:
	for thing in things:
		_left[thing] = true
		thing.interacted.connect(func(_by: Node) -> void: _seen(thing))
	_show_reward(false)


## The next thing still to look at, or null when all are seen.
func next_thing() -> Interactable:
	return null if _left.is_empty() else _left.keys()[0]


func _seen(thing: Interactable) -> void:
	_left.erase(thing)
	if _left.is_empty() and not GameState.has_flag(&"chores_done"):
		_show_reward(true)
		Puff.over(reward)
		GameState.set_flag(&"chores_done")


func _show_reward(on: bool) -> void:
	reward.visible = on
	for shape: CollisionShape3D in reward.find_children("*", "CollisionShape3D", true, false):
		shape.set_deferred("disabled", not on)
