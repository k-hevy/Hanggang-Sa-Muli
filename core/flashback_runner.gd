class_name FlashbackRunner
extends Node
## Owns the whole trip into a memory and back.
## Task asks (Events.task_requested). This script travels.
## It knows nothing about unlock rules or scoring.

@export var world: Node3D   ## the present-day house, taken out of the tree while we're away
@export var host: Node3D    ## where a flashback scene gets instanced
@export var player: Player

var _busy := false
var _returns := 0
var _world_parent: Node


func _ready() -> void:
	Events.task_requested.connect(_on_task_requested)


## Quitting to the menu during a memory: the house is out of the tree, so free it here.
func _exit_tree() -> void:
	if world and not world.is_inside_tree():
		world.queue_free()


func _on_task_requested(task: Task) -> void:
	if _busy:
		return
	_busy = true
	await _travel(task)
	_busy = false


func _travel(task: Task) -> void:
	var return_transform := player.global_transform   # remember where we stood

	# --- go there ---
	player.lock(self)
	if not GameState.has_flag(&"first_touch"):
		GameState.set_flag(&"first_touch")
		Audio.present.stop()
		Audio.music.stop()
		await get_tree().create_timer(1.0).timeout
		Audio.play_sfx("first_touch")
		await DialogueTrigger.show_line(load("res://data/dialogue/opening.dialogue"), "first_touch", load("res://ui/balloons/balloon_cold.tscn"))
	Audio.play_sfx("memory_in")
	await Transition.fade_out()
	_hide_world()
	var memory: Flashback = task.flashback_scene.instantiate()
	host.add_child(memory)
	_place_player(memory.player_spawn.global_transform)
	Events.flashback_started.emit(task.stage_id)
	await Transition.fade_in()
	player.unlock(self)

	# --- live the memory ---
	memory.begin()
	await memory.finished

	# --- come back ---
	player.lock(self)
	Audio.play_sfx("memory_out")
	await Transition.fade_out()
	memory.queue_free()
	get_tree().call_group(&"hud", "hold_objective", true)
	_show_world()
	_place_player(return_transform)
	Events.flashback_finished.emit(task.stage_id)
	await Transition.fade_in()

	task.complete()   # the prop lights up only once the house is visible again

	# --- what did that do to you? ---
	_returns += 1
	await _show_off(task.interactable)
	await DialogueTrigger.show_line(load("res://data/dialogue/opening.dialogue"), "back_%d" % mini(_returns, 4), load("res://ui/balloons/balloon_cold.tscn"))
	get_tree().call_group(&"hud", "hold_objective", false)
	player.unlock(self)


## Turns and zooms to the finished object while it lights up.
func _show_off(thing: Node3D) -> void:
	var camera: Camera3D = player.head.get_node("Camera3D")
	var to := thing.global_position - camera.global_position
	var yaw := player.rotation.y + angle_difference(player.rotation.y, atan2(-to.x, -to.z))
	var fov := camera.fov
	var look := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	look.tween_property(player, "rotation:y", yaw, 0.7)
	look.tween_property(player.head, "rotation:x", atan2(to.y, Vector2(to.x, to.z).length()), 0.7)
	look.tween_property(camera, "fov", 55.0, 0.7)
	await get_tree().create_timer(2.8).timeout
	create_tween().tween_property(camera, "fov", fov, 0.5)
	await get_tree().create_timer(0.5).timeout


func _place_player(t: Transform3D) -> void:
	player.global_transform = t
	player.velocity = Vector3.ZERO
	player.head.rotation.x = 0.0   # look straight ahead on arrival


# World is removed (not just hidden) so its walls can't collide with the memory.
func _hide_world() -> void:
	_world_parent = world.get_parent()
	_world_parent.remove_child(world)


func _show_world() -> void:
	_world_parent.add_child(world)
