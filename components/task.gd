class_name Task
extends Node
## One task = one object in the house (parol, stove, tree...).
## It owns only its own state: LOCKED -> READY -> ACTIVE -> DONE.
## It never swaps scenes. It asks the FlashbackRunner, through Events.

signal state_changed(new_state: State)
const SPARKLE := preload("res://components/sparkle.gd")
enum State { LOCKED, READY, ACTIVE, DONE }

@export var echo: DialogueTrigger   ## optional line that plays in the present after the memory
@export var task_id: StringName
@export var prompt := "Interact"   ## what "[E] ..." says for this task
@export var stage_id: int               ## which memory this is (sent with the flashback events)
@export var requires_flag: StringName   ## GameState flag that unlocks this task
@export var interactable: Interactable
@export var warmth: Warmth
@export var flashback_scene: PackedScene

var _shimmer := AudioStreamPlayer3D.new()   # soft glitter around the prop that is waiting

var state: State = State.LOCKED:
	set(value):
		if state == value:
			return
		state = value
		state_changed.emit(state)


func _ready() -> void:
	add_to_group(&"tasks")
	interactable.prompt_text = prompt
	_add_shimmer()
	interactable.interacted.connect(_on_interacted)
	GameState.flag_changed.connect(_on_flag_changed)
	state_changed.connect(_on_state_changed)
	_refresh_lock()
	_sync_interactable()


func _add_shimmer() -> void:
	var stream := Audio.sfx["prop_shimmer"].duplicate() as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_shimmer.stream = stream
	_shimmer.volume_db = -14.0    # louder or softer: change this
	_shimmer.max_distance = 5.0   # how far away you can hear it
	_shimmer.tree_entered.connect(_sync_shimmer, CONNECT_DEFERRED)
	interactable.add_child.call_deferred(_shimmer)


## Plays only while the prop is waiting for you.
func _sync_shimmer() -> void:
	if not _shimmer.is_inside_tree():
		return
	if state != State.READY:
		_shimmer.stop()
	elif not _shimmer.playing:
		_shimmer.play()


func complete() -> void:
	state = State.DONE
	warmth.light_up()
	Puff.over(interactable)
	Audio.play_sfx("light_up")
	Audio.play_sfx("glitter", -6.0)
	SPARKLE.burst(get_tree().current_scene, interactable.global_position + Vector3.UP * 0.5)
	SPARKLE.glitter(interactable)   # stays on, so you can see what is finished
	Events.task_completed.emit(task_id)
	if echo:
		await get_tree().create_timer(3.4).timeout   # let the player see it light up first
		await echo.play()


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


func _on_state_changed(_s: State) -> void:
	_sync_interactable()
	_sync_shimmer()
	if warmth == null:
		return
	match state:
		State.READY: warmth.start_hint()   # "go here next"
		State.DONE: pass                   # complete() lights it up
		_: warmth.stop_hint()
