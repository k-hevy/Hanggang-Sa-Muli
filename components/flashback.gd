extends Node3D
class_name Flashback
## Base for every flashback scene. The runner brings the player in and calls begin().
## The flow lives here once, so each level scene only holds data:
##   begin()           -> Intro dialogue -> activity.start()
##   activity.solved   -> complete_task() -> exit unlocks -> Outro dialogue -> leave()
##
## An "activity" is any node with a `solved` signal and a `start()` method.
## TimingGame is one today. Other mini-games can follow the same contract.

signal task_done   ## the activity was completed
signal finished    ## the player actually left the flashback

@export var player_spawn: Marker3D
@export var intro: DialogueTrigger
@export var outro: DialogueTrigger
@export var activity: Node
@export var exit_cube: Interactable
## Untick to test a level before its activity exists.
@export var require_task: bool = true

var is_task_done := false
var _has_left := false
var _exit_layer := 0


func _ready() -> void:
	if exit_cube:
		_exit_layer = exit_cube.collision_layer
		exit_cube.interacted.connect(leave)
	_set_exit_enabled(can_leave())
	if activity:
		if activity.has_signal(&"solved") and activity.has_method(&"start"):
			activity.connect(&"solved", complete_task)
		else:
			push_error("%s: the activity needs a `solved` signal and a `start()` method." % name)


## Called by the runner once the player has arrived and the screen is visible.
func begin() -> void:
	if intro:
		await intro.play()
	if activity:
		activity.call(&"start")


func can_leave() -> bool:
	return is_task_done or not require_task


## Called when the activity is solved.
func complete_task() -> void:
	if is_task_done:
		return
	is_task_done = true
	_set_exit_enabled(true)
	task_done.emit()
	if outro:
		await outro.play()
		leave()


func leave(_by: Node = null) -> void:
	if _has_left or not can_leave():
		return
	_has_left = true
	finished.emit()


func _set_exit_enabled(on: bool) -> void:
	if exit_cube == null:
		return
	exit_cube.visible = on
	exit_cube.collision_layer = _exit_layer if on else 0
