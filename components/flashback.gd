extends Node3D
class_name Flashback
## Base for every flashback scene. The runner brings the player in and calls begin().
##   begin()                -> Intro dialogue -> the player explores freely
##   activity_trigger used  -> activity.start()
##   activity.solved        -> complete_task() -> Outro dialogue -> exit unlocks
##   Outro finished         -> a mistletoe appears somewhere; find it and use it -> leave()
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
## Unused now (the player always has to find the mistletoe). Kept so old scenes load.
@export var auto_leave: bool = false

@export_group("Way home")
@export var mistletoe_hint := "by a door"                      ## shown if the player takes a while

const BARKS := preload("res://components/bark.gd")
const SPARKLE := preload("res://components/sparkle.gd")
const SPARKLE_PATH := preload("res://components/sparkle_path.gd")
const FLOATING := preload("res://components/floating.gd")

## Who you have to check on in each memory before the activity will start:
## the node to interact with -> the name shown in the objective.
const MUST_TALK := {
	"level_1": {"talk_nanay": "Nanay", "talk_tatay": "Tatay", "lolo_song": "Lolo", "kids": "Ate and Bunso"},
	"level_2": {"talk_nanay": "Nanay", "talk_tatay": "Tatay", "lolo_blanket": "Lolo"},
	"level_3": {"talk_nanay": "Nanay", "tatay_door": "Tatay", "lolo_room": "Lolo", "bunso": "Bunso"},
	"level_4": {"siblings": "Ate and Bunso", "photo": "Lolo's photo", "chair": "Lolo's chair"},
}

var _waiting := {}   # Interactable -> name, for those not checked on yet

## After everyone: one small favor before the activity. Who asks for it; the words are
## the "ask", "waiting" and "found" titles in each level's .dialogue file.
const FAVORS := {
	"level_1": "talk_nanay", "level_2": "talk_tatay", "level_3": "talk_nanay", "level_4": "siblings",
}

## What the card says at each step.
const GOALS := {
	"level_1": {"find": "The kitchen.", "bring": "Back to Nanay.", "help": "The stove."},
	"level_2": {"find": "The bedroom by the sala.", "bring": "Back to Tatay.", "help": "The gifts."},
	"level_3": {"find": "The back bedroom.", "bring": "Back to Nanay.", "help": "The suitcases."},
	"level_4": {"find": "The room by the sala.", "bring": "Back to Bunso.", "help": "Lolo's parol."},
}

enum Favor { NOT_ASKED, SEARCHING, CARRYING, DONE }
var _favor := Favor.NOT_ASKED
var _item: PickupSpot
var _receiver: Interactable

@export_group("Mood")
@export var fog_color := Color(0.5, 0.35, 0.25)
@export_range(0.0, 0.1) var fog_density := 0.012
@export var time_caption := ""   ## shown on arrival

var is_task_done := false
var _activity_started := false
var _holding_mistletoe := false
var _has_left := false
var _exit_layer := 0


func _ready() -> void:
	_set_mood()
	_add_people()
	if exit_cube:
		_exit_layer = exit_cube.collision_layer
		exit_cube.interacted.connect(leave)
	_set_exit_enabled(can_leave())
	if activity_trigger:
		activity_trigger.interacted.connect(_start_activity)
		SPARKLE.glitter.call_deferred(activity_trigger)
	if activity:
		if activity.has_signal(&"solved") and activity.has_method(&"start"):
			activity.connect(&"solved", complete_task)
			if activity.has_signal(&"cancelled"):
				activity.connect(&"cancelled", _activity_left)
		else:
			push_error("%s: the activity needs a `solved` signal and a `start()` method." % name)
	_gather_family()
	($WayHome as Node3D).hide()   # until the task is done
	if has_node("Favor"):
		($Favor as PickupSpot).set_present(false)
	_hide_note()


## Called by the runner once the player has arrived and the screen is visible.
func begin() -> void:
	if intro:
		await intro.play()
	_show_family_objective()
	# No trigger object assigned = old behaviour: start right after the intro.
	if activity_trigger == null:
		_start_activity()


func can_leave() -> bool:
	return is_task_done or not require_task


func _start_activity(_by: Node = null) -> void:
	if _activity_started or is_task_done or activity == null:
		return
	if not _waiting.is_empty() or (_receiver and _favor != Favor.DONE):
		Audio.play_sfx("knock", -8.0)
		_show_family_objective()
		return
	_activity_started = true
	if activity_trigger:
		activity_trigger.enabled = false
	# Wait one frame so the same "E" press that started this isn't read by the minigame.
	await get_tree().process_frame
	activity.call(&"start")


## Backed out of the minigame: the object can be used again.
func _activity_left() -> void:
	_activity_started = false
	if activity_trigger:
		activity_trigger.enabled = true
	_show_family_objective()


## Called when the activity is solved.
func complete_task() -> void:
	if is_task_done:
		return
	is_task_done = true
	if activity_trigger and activity_trigger.has_node("Glow"):
		activity_trigger.get_node("Glow").hide()
	_set_exit_enabled(true)
	if activity_trigger and activity_trigger.has_node("Glitter"):
		activity_trigger.get_node("Glitter").queue_free()
	task_done.emit()
	_celebrate()
	if outro:
		await outro.play()
	_show_mistletoe()


## Sparks, falling glitter and a little fanfare when a memory's activity is done.
func _celebrate() -> void:
	Audio.play_sfx("level_done", -3.0)
	SPARKLE.shower(get_tree())
	if activity_trigger:
		SPARKLE.burst(self, activity_trigger.global_position + Vector3.UP * 0.6)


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
	layer.add_to_group(&"hud")   # so minigames hide the caption too
	add_child(layer)
	var tween := create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 1.0)
	tween.tween_interval(3.0)
	tween.tween_property(label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(layer.queue_free)


# --- checking on everyone ---------------------------------------------------

func _gather_family() -> void:
	var needed: Dictionary = MUST_TALK.get(scene_file_path.get_file().get_basename(), {})
	for node_name: String in needed:
		var found := find_child(node_name, true, false) as Interactable
		if found == null:
			push_warning("Flashback: nobody called '%s' to talk to." % node_name)
			continue
		_waiting[found] = needed[node_name]
		if node_name == FAVORS.get(_level(), ""):
			_receiver = found
			found.interacted.connect(_hand_over)
		found.interacted.connect(_checked_on.bind(found))


func _checked_on(_by: Node, who: Interactable) -> void:
	if not _waiting.erase(who):
		return
	# let their line finish before moving the objective on
	await DialogueManager.dialogue_ended
	_show_family_objective()


## What to go to next, for the guide arrow. Null once the activity is open.
func next_person() -> Interactable:
	if not _waiting.is_empty():
		return _waiting.keys()[0]
	if _favor == Favor.SEARCHING:
		return _item
	return _receiver if _favor == Favor.CARRYING else null


func _show_family_objective() -> void:
	if is_task_done or _activity_started:
		return
	var goals: Dictionary = GOALS.get(_level(), {})
	if not _waiting.is_empty():
		_objective("Spend a moment with %s" % ", ".join(PackedStringArray(_waiting.values())))
	elif _receiver and _favor == Favor.NOT_ASKED:
		_ask_favor()
	elif _favor == Favor.SEARCHING:
		_objective(goals.find)
	elif _favor == Favor.CARRYING:
		_objective(goals.bring)
	else:
		_objective(goals.get("help", "Lend a hand."))


func _level() -> String:
	return scene_file_path.get_file().get_basename()


# --- one small favor --------------------------------------------------------

func _ask_favor() -> void:
	_favor = Favor.SEARCHING
	_item = get_node("Favor")
	_item.interacted.connect(func(_by: Node) -> void:
		Audio.play_sfx("interact_look")
		Puff.over(_item)
		_item.queue_free()
		_favor = Favor.CARRYING
		_receiver_says("found")
		_show_family_objective())
	_item.set_present(true)
	SPARKLE.glitter.call_deferred(_item)
	_receiver_says("waiting")
	# they ask out loud, then the card says where to go
	if outro:
		var talk := DialogueTrigger.new()
		talk.dialogue = outro.dialogue
		talk.title = "ask"
		talk.balloon_scene = outro.balloon_scene
		add_child(talk)
		await talk.play()
		talk.queue_free()
	_show_family_objective()


## Changes what the person waiting for the favor says when you talk to them.
func _receiver_says(title: String) -> void:
	(_receiver as Examinable).set_title(title)


func _hand_over(_by: Node) -> void:
	if _favor != Favor.CARRYING:
		return
	_favor = Favor.DONE
	await DialogueManager.dialogue_ended   # the "found it" lines
	_receiver_says((_receiver as Examinable).title)
	Audio.play_sfx("light_up")
	_show_family_objective()


# --- Lolo's notes -----------------------------------------------------------

func _hide_note() -> void:
	var number := _level().get_slice("_", 1)
	var note := get_node_or_null("LoloNote") as PickupSpot
	if note:
		SPARKLE.glitter.call_deferred(note)
	if note == null or outro == null:
		return
	if GameState.has_flag("note_" + number):
		note.set_present(false)
		return
	note.interacted.connect(func(_by: Node) -> void:
		GameState.set_flag(StringName("note_" + number))
		if range(1, 5).all(func(i: int) -> bool: return GameState.has_flag("note_%d" % i)):
			GameState.set_flag(&"all_notes")
		Audio.play_sfx("paper_rustle")
		var talk := DialogueTrigger.new()
		talk.dialogue = outro.dialogue
		talk.title = "lolo_note"
		talk.balloon_scene = outro.balloon_scene
		add_child(talk)
		note.queue_free()
		await talk.play()
		talk.queue_free()
		_show_family_objective())


# --- the way home -----------------------------------------------------------

func _show_mistletoe() -> void:
	var mistletoe := Interactable.new()
	mistletoe.name = "WayHome"
	mistletoe.prompt_text = "Hold: The mistletoe"
	var model := get_node("WayHome") as Node3D   # placed in each level's scene
	mistletoe.position = model.position + Vector3.UP * 0.15
	model.show()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.55, 0.65, 0.55)
	mistletoe.add_child(shape)
	var light := OmniLight3D.new()
	light.light_color = Color(0.75, 1.0, 0.5)
	light.omni_range = 1.3
	mistletoe.add_child(light)
	add_child(mistletoe)
	mistletoe.interacted.connect(_use_mistletoe.bind(model))
	SPARKLE.glitter(mistletoe)
	var path := SPARKLE_PATH.new()
	path.goal = mistletoe
	add_child(path)
	var pulse := light.create_tween().set_loops()
	pulse.tween_property(light, "light_energy", 1.8, 0.9)
	pulse.tween_property(light, "light_energy", 0.4, 0.9)
	Audio.play_sfx("light_up")
	_objective("Go when you're ready.")
	await get_tree().create_timer(40.0).timeout
	if is_instance_valid(mistletoe) and not _has_left:
		light.omni_range = 2.6
		_objective("Something's glowing %s." % mistletoe_hint)


func _use_mistletoe(_by: Node, model: Node3D) -> void:
	if _holding_mistletoe or _has_left:
		return
	_holding_mistletoe = true
	# it rises into your hands while you decide
	var resting := model.transform
	SPARKLE.burst(self, model.global_position)
	Audio.play_sfx("pickup_mistletoe")
	FLOATING.present(model)
	var talk := DialogueTrigger.new()
	talk.dialogue = outro.dialogue
	talk.title = "leave"
	talk.balloon_scene = outro.balloon_scene
	add_child(talk)
	GameState.set_flag(&"go_back", false)
	await talk.play()
	talk.queue_free()
	if GameState.has_flag(&"go_back"):
		GameState.set_flag(&"go_back", false)
		leave()
	else:   # not yet: it floats back to where it was
		model.create_tween().tween_property(model, "transform", resting, 0.6).set_trans(Tween.TRANS_SINE)
		await get_tree().create_timer(0.6).timeout
		_holding_mistletoe = false


func _objective(words: String) -> void:
	get_tree().call_group(&"hud", "set_objective", words)


# --- the family -------------------------------------------------------------

## Gives everyone in the memory something to blurt out when you come near,
## and lets you talk to the ones who are not already an examinable.
func _add_people() -> void:
	var level := scene_file_path.get_file().get_basename()
	for person: Node3D in find_children("*", "Node3D", true, false):
		var lines: Array = BARKS.LINES.get(level, {}).get(String(person.name), [])
		if lines.is_empty():
			continue
		var bark := BARKS.new()
		bark.lines = lines
		person.add_child(bark)
		var title := "talk_" + String(person.name).to_lower()
		if person.get_parent() == self and outro and outro.dialogue and _has_title(outro.dialogue, title):
			var chat := Examinable.new()
			chat.name = title
			chat.prompt_text = "Talk: " + String(person.name)
			chat.dialogue = outro.dialogue
			chat.title = title
			chat.balloon_scene = outro.balloon_scene
			var shape := CollisionShape3D.new()
			shape.shape = CapsuleShape3D.new()
			shape.shape.radius = 0.35
			shape.shape.height = 1.7
			shape.position.y = 0.85
			chat.add_child(shape)
			chat.position = person.position
			chat.position.y = 0.0
			add_child(chat)


func _has_title(resource: DialogueResource, title: String) -> bool:
	var titles: Array = resource.get_cues() if resource.has_method(&"get_cues") else resource.get_titles()
	return title in titles
