extends Node3D
class_name Flashback
## Base for every flashback scene. The runner brings the player in and calls begin().
##   begin()                -> Intro dialogue -> the player explores freely
##   activity_trigger used  -> activity.start()
##   activity.solved        -> complete_task() -> Outro dialogue -> exit unlocks
##   exit_cube used         -> leave()
##
## An "activity" is any node with a `solved` signal and a `start()` method.

signal task_done   ## the activity was completed
signal finished    ## the player actually left the flashback

@export var player_spawn: Marker3D
@export var intro: DialogueTrigger
@export var outro: DialogueTrigger
@export var activity: Node
@export var activity_trigger: Interactable   ## the object that starts the activity (stove, tree, parol...)
@export var exit_cube: Interactable
## Untick to test a level before its activity exists.
@export var require_task: bool = true
## Off = after the Outro the player may keep exploring and leaves through the exit.
@export var auto_leave: bool = false

@export_group("Mood")
@export var fog_color := Color(0.5, 0.35, 0.25)
@export_range(0.0, 0.1) var fog_density := 0.012
@export var time_caption := ""   ## shown on arrival

var is_task_done := false
var _activity_started := false
var _has_left := false
var _exit_layer := 0


func _ready() -> void:
	_set_mood()
	if exit_cube:
		_exit_layer = exit_cube.collision_layer
		exit_cube.interacted.connect(leave)
	_set_exit_enabled(can_leave())
	if activity_trigger:
		activity_trigger.interacted.connect(_start_activity)
	if activity:
		if activity.has_signal(&"solved") and activity.has_method(&"start"):
			activity.connect(&"solved", complete_task)
		else:
			push_error("%s: the activity needs a `solved` signal and a `start()` method." % name)


## Called by the runner once the player has arrived and the screen is visible.
func begin() -> void:
	if intro:
		await intro.play()
	# No trigger object assigned = old behaviour: start right after the intro.
	if activity_trigger == null:
		_start_activity()


func can_leave() -> bool:
	return is_task_done or not require_task


func _start_activity(_by: Node = null) -> void:
	if _activity_started or is_task_done or activity == null:
		return
	_activity_started = true
	if activity_trigger:
		activity_trigger.enabled = false
	# Wait one frame so the same "E" press that started this isn't read by the minigame.
	await get_tree().process_frame
	activity.call(&"start")


## Called when the activity is solved.
func complete_task() -> void:
	if is_task_done:
		return
	is_task_done = true
	if activity_trigger and activity_trigger.has_node("Glow"):
		activity_trigger.get_node("Glow").hide()
	_set_exit_enabled(true)
	task_done.emit()
	if outro:
		await outro.play()
	if auto_leave:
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

func _set_mood() -> void:
	var world := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world:
		var environment: Environment = world.environment.duplicate()
		environment.fog_enabled = true
		environment.fog_light_color = fog_color
		environment.fog_density = fog_density
		world.environment = environment
	if time_caption == "":
		return
	var layer := CanvasLayer.new()
	var label := Label.new()
	label.text = time_caption
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 60.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 38)
	label.add_theme_constant_override("outline_size", 10)
	label.modulate.a = 0.0
	layer.add_child(label)
	add_child(layer)
	var tween := create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 1.0)
	tween.tween_interval(3.0)
	tween.tween_property(label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(layer.queue_free)
