extends Node
class_name Task

@export var requires_flag: StringName
@export var task_id: StringName
@export var interactable: Interactable
@export var warmth: Warmth
@export var flashback_scene: PackedScene

var done := false
var busy := false

func _ready() -> void:
	interactable.interacted.connect(_on_interacted)

func _on_interacted(by: Node) -> void:
	if requires_flag != &"" and not GameState.has_flag(requires_flag):
		return
	if done or busy:
		return
	busy = true
	# grab these BEFORE detaching: get_tree() returns null once we leave the tree
	var main := get_tree().current_scene
	var game := main.get_node("Game")
	(by as Player).can_move = false
	await Transition.fade_out()

	main.remove_child(game)
	var fb: Flashback = flashback_scene.instantiate()
	main.add_child(fb)
	await Transition.fade_in()

	await fb.finished

	await Transition.fade_out()
	fb.queue_free()
	main.add_child(game)
	await Transition.fade_in()
	(by as Player).can_move = true

	done = true
	busy = false
	warmth.light_up()
	Events.task_completed.emit(task_id)
