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
@export var mistletoe_position := Vector3(-2.0, 1.5, -4.35)   ## where it hides after the task
@export var mistletoe_hint := "by a door"                      ## shown if the player takes a while

const BARKS := preload("res://components/bark.gd")

## Who you have to check on in each memory before the activity will start:
## the node to interact with -> the name shown in the objective.
const MUST_TALK := {
	"level_1": {"talk_nanay": "Nanay", "lolo_song": "Lolo", "kids": "Ate and Bunso"},
	"level_2": {"talk_nanay": "Nanay", "talk_tatay": "Tatay", "lolo_blanket": "Lolo"},
	"level_3": {"talk_nanay": "Nanay", "tatay_door": "Tatay", "lolo_room": "Lolo", "bunso": "Bunso"},
	"level_4": {"siblings": "Ate and Bunso", "photo": "Lolo's photo", "chair": "Lolo's chair"},
}

var _waiting := {}   # Interactable -> name, for those not checked on yet

## After everyone: one small favor before the activity.
const FAVORS := {
	"level_1": {"who": "talk_nanay", "item": "plate", "size": 0.35, "at": Vector2(-2.4, 3.9),
			"ask": "Nanay: Anak, get me a plate from the kitchen.", "thanks": "Nanay: That's my helper."},
	"level_2": {"who": "talk_tatay", "item": "scotch", "size": 0.2, "at": Vector2(3.4, -2.0),
			"ask": "Tatay: Where did the tape go? Check the bedroom by the sala.", "thanks": "Tatay: Ha. Found it. Don't peek."},
	"level_3": {"who": "talk_nanay", "item": "phone", "size": 0.22, "at": Vector2(3.4, 2.4),
			"ask": "Nanay: My phone, anak. I left it in the back bedroom.", "thanks": "Nanay: I'll call you on this. Promise."},
	"level_4": {"who": "siblings", "item": "teddybear", "size": 0.4, "at": Vector2(3.2, -2.6),
			"ask": "Bunso: I want my bear. It's in the room by the sala.", "thanks": "Bunso: Lolo gave me this one."},
}

## Where Lolo hid a note in each memory (optional to find).
const NOTES := {"level_1": Vector2(-4.6, -1.5), "level_2": Vector2(-3.0, 4.6),
		"level_3": Vector2(3.0, -1.6), "level_4": Vector2(-4.7, 1.8)}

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
	if activity:
		if activity.has_signal(&"solved") and activity.has_method(&"start"):
			activity.connect(&"solved", complete_task)
		else:
			push_error("%s: the activity needs a `solved` signal and a `start()` method." % name)
	_gather_family()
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
	_show_mistletoe()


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
		if node_name == FAVORS.get(_level(), {}).get("who", ""):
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
	var favor: Dictionary = FAVORS.get(_level(), {})
	if not _waiting.is_empty():
		_objective("First, check on: %s" % ", ".join(PackedStringArray(_waiting.values())))
	elif _receiver and _favor == Favor.NOT_ASKED:
		_ask_favor(favor)
	elif _favor == Favor.SEARCHING:
		_objective(favor.ask)
	elif _favor == Favor.CARRYING:
		_objective("Bring it back.")
	else:
		_objective("Now help out.")


func _level() -> String:
	return scene_file_path.get_file().get_basename()


# --- one small favor --------------------------------------------------------

func _ask_favor(favor: Dictionary) -> void:
	_favor = Favor.SEARCHING
	_item = PickupSpot.make("Favor", "Pick up", "res://assets/kit/props/%s.glb" % favor.item, favor.at)
	_item.size = favor.size
	_item.interacted.connect(func(_by: Node) -> void:
		Audio.play_sfx("interact_look")
		Puff.over(_item)
		_item.queue_free()
		_favor = Favor.CARRYING
		_show_family_objective())
	add_child(_item)
	_objective(favor.ask)


func _hand_over(_by: Node) -> void:
	if _favor != Favor.CARRYING:
		return
	_favor = Favor.DONE
	await DialogueManager.dialogue_ended
	_objective(FAVORS[_level()].thanks)
	Audio.play_sfx("light_up")


# --- Lolo's notes -----------------------------------------------------------

func _hide_note() -> void:
	var number := _level().get_slice("_", 1)
	if not NOTES.has(_level()) or GameState.has_flag("note_" + number) or outro == null:
		return
	var note := PickupSpot.make("LoloNote", "Read the note", "", NOTES[_level()])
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
	add_child(note)


# --- the way home -----------------------------------------------------------

func _show_mistletoe() -> void:
	var mistletoe := Interactable.new()
	mistletoe.name = "WayHome"
	mistletoe.prompt_text = "Hold the mistletoe"
	mistletoe.position = mistletoe_position
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.55, 0.65, 0.55)
	mistletoe.add_child(shape)
	var model: Node3D = load("res://assets/kit/props/mistletoeBundle.glb").instantiate()
	model.scale = Vector3.ONE * 0.9
	model.position.y = -0.15
	mistletoe.add_child(model)
	var light := OmniLight3D.new()
	light.light_color = Color(0.75, 1.0, 0.5)
	light.omni_range = 1.3
	mistletoe.add_child(light)
	add_child(mistletoe)
	mistletoe.interacted.connect(_use_mistletoe)
	var pulse := light.create_tween().set_loops()
	pulse.tween_property(light, "light_energy", 1.8, 0.9)
	pulse.tween_property(light, "light_energy", 0.4, 0.9)
	Audio.play_sfx("light_up")
	_objective("Find Lolo's mistletoe to go back. (Take your time.)")
	await get_tree().create_timer(40.0).timeout
	if is_instance_valid(mistletoe) and not _has_left:
		light.omni_range = 2.6
		_objective("The mistletoe is %s." % mistletoe_hint)


func _use_mistletoe(_by: Node) -> void:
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
			chat.prompt_text = "Talk to " + String(person.name)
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
