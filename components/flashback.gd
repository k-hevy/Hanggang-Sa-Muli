extends Node3D
class_name Flashback
## Base for every flashback scene. The player can't leave until the task is done.
##
## Mini-actions (untangle the parol, stir the pot...) call complete_task() when
## they succeed. That enables the exit and emits task_done, which the scene can
## connect to the Outro dialogue. Leaving emits finished, which Task listens to.

signal task_done   ## the mini-action was completed
signal finished    ## the player actually left the flashback

@export var exit_cube: Interactable
## Untick in the inspector to test a flashback before its mini-action exists.
@export var require_task: bool = true

var is_task_done := false
var _exit_layer := 0


func _ready() -> void:
	if exit_cube:
		_exit_layer = exit_cube.collision_layer
	_set_exit_enabled(can_leave())


func can_leave() -> bool:
	return is_task_done or not require_task


## Called by the mini-action when the player succeeds.
func complete_task() -> void:
	if is_task_done:
		return
	is_task_done = true
	_set_exit_enabled(true)
	task_done.emit()


## Connect this to the ExitCube's "interacted" signal (or an Outro "finished").
func leave(_by: Node = null) -> void:
	if can_leave():
		finished.emit()


func _set_exit_enabled(on: bool) -> void:
	if exit_cube == null:
		return
	exit_cube.visible = on
	exit_cube.collision_layer = _exit_layer if on else 0
