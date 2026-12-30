extends Minigame
class_name SequenceGame
## Click the buttons in the order the character calls them out. Used for Noche Buena:
## Nanay says "Sibuyas!", you click Sibuyas, and so on, ending with "Haluin!".
##
## The buttons are real nodes in the scene (children of %Buttons). Each button's text
## must match an item in `sequence`, so you add or rename ingredients in the editor.

signal step_succeeded(step: int, total: int)

@export var speaker: String = "Nanay"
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
		button.custom_minimum_size = Vector2(130, 56)
		buttons_box.add_child(button)


func _on_start() -> void:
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


func _show_step() -> void:
	instruction.text = "%s: %s!" % [speaker, _order[_step]]
	progress_label.text = "%d / %d" % [_step, _order.size()]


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
	_step += 1
	step_succeeded.emit(_step, _order.size())
	if _step >= _order.size():
		progress_label.text = "%d / %d" % [_step, _order.size()]
		finish()
	else:
		_show_step()


func _mistake(button: Button) -> void:
	button.modulate = Color(1.0, 0.4, 0.4)
	Audio.play_sfx("minigame_miss")
	create_tween().tween_property(button, "modulate", Color.WHITE, 0.4)
	if reset_on_mistake:
		failed.emit()
		_reset_progress()


## Catch typos at startup instead of locking the player in a game that can't be won.
func _validate() -> void:
	var texts: Array[String] = []
	for child in buttons_box.get_children():
		if child is Button:
			texts.append(child.text)
	for item in sequence:
		if not texts.has(item):
			push_error("SequenceGame: '%s' is in the sequence but no button has that text." % item)
