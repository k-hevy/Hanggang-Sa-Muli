class_name Task
extends Node

## One task = one object in the house (parol, stove, tree...).
## Flow: LOCKED -> READY -> ACTIVE (flashback running) -> DONE]

signal state_changed(new_state: State)
enum State { LOCKED, READY, ACTIVE, DONE }

@export var task_id: StringName
@export var stage_id: int               ## which memory this is (sent with the flashback events)
@export var requires_flag: StringName   ## flag in GameState that unlocks this task ("mistletoe", "parol_done"...)
@export var interactable: Interactable
@export var warmth: Warmth
@export var flashback_scene: PackedScene


var state: State = State.LOCKED:
	set(value):
		if state == value:
			return
		state = value
		state_changed.emit(state)


func _ready() -> void:
	interactable.interacted.connect(_on_interacted)
	GameState.flag_changed.connect(_on_flag_changed)
	state_changed.connect(func(_s): _sync_interactable())   # new
	_refresh_lock()
	_sync_interactable()                                     # new


func _sync_interactable() -> void:                           # new function
	interactable.enabled = state == State.READY


func _on_flag_changed(_flag: StringName) -> void:
	_refresh_lock()


func _refresh_lock() -> void:
	if state == State.ACTIVE or state == State.DONE:
		return
	var unlocked := requires_flag == &"" or GameState.has_flag(requires_flag)
	state = State.READY if unlocked else State.LOCKED


func _on_interacted(by: Node) -> void:
	if state != State.READY:
		return
	_run_flashback(by as Player)

func _run_flashback(player : Player) -> void:
	state = State.ACTIVE
	# grab these BEFORE detaching: get_tree() returns null once we leave the tree
	var main := get_tree().current_scene
	var game := main.get_node("Game")
	player.can_move = false
	await Transition.fade_out()

	main.remove_child(game)
	var fb: Flashback = flashback_scene.instantiate()
	main.add_child(fb)
	Events.flashback_started.emit(stage_id)
	await Transition.fade_in()

	await fb.finished   # only fires when the task inside the flashback is done

	await Transition.fade_out()
	fb.queue_free()
	main.add_child(game)
	Events.flashback_finished.emit(stage_id)
	await Transition.fade_in()
	player.can_move = true

	state = State.DONE
	warmth.light_up()
	Events.task_completed.emit(task_id)
