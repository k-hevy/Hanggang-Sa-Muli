class_name Task
extends Node
## One task = one object in the house (parol, stove, tree...).
## It owns only its own state: LOCKED -> READY -> ACTIVE -> DONE.
## It never swaps scenes. It asks the FlashbackRunner, through Events.

signal state_changed(new_state: State)
enum State { LOCKED, READY, ACTIVE, DONE }

@export var task_id: StringName
@export var stage_id: int               ## which memory this is (sent with the flashback events)
@export var requires_flag: StringName   ## GameState flag that unlocks this task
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
	add_to_group(&"tasks")
	interactable.interacted.connect(_on_interacted)
	GameState.flag_changed.connect(_on_flag_changed)
	state_changed.connect(func(_s): _sync_interactable())
	_refresh_lock()
	_sync_interactable()


## Called by the FlashbackRunner when the memory is finished.
func complete() -> void:
	state = State.DONE
	warmth.light_up()
	Events.task_completed.emit(task_id)


func _on_interacted(_by: Node) -> void:
	if state != State.READY:
		return
	state = State.ACTIVE
	Events.task_requested.emit(self)


func _sync_interactable() -> void:
	interactable.enabled = state == State.READY


func _on_flag_changed(_flag: StringName) -> void:
	_refresh_lock()


func _refresh_lock() -> void:
	if state == State.ACTIVE or state == State.DONE:
		return
	var unlocked := requires_flag == &"" or GameState.has_flag(requires_flag)
	state = State.READY if unlocked else State.LOCKED
