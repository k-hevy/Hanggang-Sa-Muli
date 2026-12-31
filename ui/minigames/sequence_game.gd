extends Minigame
class_name SequenceGame
## Click the buttons in the order the character calls them out. Used for Noche Buena:
## Nanay says "Sibuyas!", you click Sibuyas, and so on, ending with "Haluin!".
##
## The buttons are real nodes in the scene (children of %Buttons). Each button's text
## must match an item in `sequence`, so you add or rename ingredients in the editor.

signal step_succeeded(step: int, total: int)

@export var speaker: String = "Nanay"
@export var title: String = ""
@export var hit_sound: String = ""
## How many items are called at once, and how long you have to read them.
@export_range(1, 3) var call_size := 2
@export var show_time := 1.8
## The order the ingredients are called. Must match the button texts exactly.
@export var sequence: PackedStringArray = ["Sibuyas", "Bawang", "Manok", "Tubig", "Haluin"]
## New random order each play. The last item always stays last (the stir).
@export var shuffle_order: bool = true
## false = a wrong click only flashes red. true = it restarts the whole sequence.
@export var reset_on_mistake: bool = false

@onready var instruction: Label = %Instruction
@onready var progress_label: Label = %Progress
@onready var buttons_box: HBoxContainer = %Buttons

var _order: Array[String] = []
var _step := 0
var _call_id := 0


func _ready() -> void:
	super._ready()
	needs_cursor = true   # click-based, so the mouse cursor must show
	if buttons_box.get_child_count() == 0:
		_make_buttons()
	for child in buttons_box.get_children():
		if child is Button:
			child.pressed.connect(_on_button_pressed.bind(child))
	_validate()


## One button per item, in random places. Add your own under %Buttons to style them by hand.
func _make_buttons() -> void:
	var items := Array(sequence)
	items.shuffle()
	for item: String in items:
		var button := Button.new()
		button.text = item
		button.custom_minimum_size = Vector2(170, 110)
		button.add_theme_font_size_override("font_size", 30)
		buttons_box.add_child(button)


func _on_start() -> void:
	%Title.text = title
	_build_order()
	_reset_progress()


func _build_order() -> void:
	var order: Array[String] = []
	for item in sequence:
		order.append(item)
	if shuffle_order and order.size() > 2:
		var last: String = order.pop_back()
		order.shuffle()
		order.append(last)
	_order = order


func _reset_progress() -> void:
	_step = 0
	for child in buttons_box.get_children():
		if child is Button:
			child.disabled = false
	_show_step()


## Calls the next few items, then hides them so you have to remember.
func _show_step() -> void:
	_call_id += 1
	var id := _call_id
	var start := _step - _step % call_size
	var called := _order.slice(start, start + call_size)
	instruction.text = "%s: %s!" % [speaker, ", ".join(called)]
	_update_progress()
	await get_tree().create_timer(show_time).timeout
	if id == _call_id and active:
		instruction.text = "Ano nga ulit...?"


func _update_progress() -> void:
	progress_label.text = "%s%s" % ["● ".repeat(_step), "○ ".repeat(_order.size() - _step)]


func _on_button_pressed(button: Button) -> void:
	if not active:
		return
	if button.text == _order[_step]:
		_correct(button)
	else:
		_mistake(button)


func _correct(button: Button) -> void:
	button.disabled = true   # used up
	Audio.play_sfx("minigame_hit")
	if hit_sound != "":
		Audio.play_sfx(hit_sound)
	_step += 1
	say_step()
	button.pivot_offset = button.size / 2.0
	var bounce := create_tween()
	bounce.tween_property(button, "scale", Vector2.ONE * 1.15, 0.08)
	bounce.tween_property(button, "scale", Vector2.ONE, 0.12)
	step_succeeded.emit(_step, _order.size())
	if _step >= _order.size():
		_call_id += 1
		_update_progress()
		instruction.text = "Ayos!"
		finish()
	elif _step % call_size == 0:
		_show_step()
	else:
		_update_progress()


## A wrong pick undoes the current group and calls it again.
func _mistake(button: Button) -> void:
	Audio.play_sfx("minigame_miss")
	button.modulate = Color(1.0, 0.4, 0.4)
	create_tween().tween_property(button, "modulate", Color.WHITE, 0.4)
	while _step % call_size != 0:
		_step -= 1
		for child: Button in buttons_box.get_children():
			if child.text == _order[_step]:
				child.disabled = false
	failed.emit()
	_show_step()
	miss()


## Catch typos at startup instead of locking the player in a game that can't be won.
func _validate() -> void:
	var texts: Array[String] = []
	for child in buttons_box.get_children():
		if child is Button:
			texts.append(child.text)
	for item in sequence:
		if not texts.has(item):
			push_error("SequenceGame: '%s' is in the sequence but no button has that text." % item)
