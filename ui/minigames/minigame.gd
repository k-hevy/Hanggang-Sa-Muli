extends Control
class_name Minigame
## Base for every flashback activity. Flashback only needs a `solved` signal and a `start()` method.
## To make a new minigame: extend this, override _on_start(), and call finish() when the player wins.

signal solved
signal failed
signal cancelled   ## the player backed out; start() begins it again from the top

@export var lock_player: bool = true
## Click-based games turn this on so the mouse cursor appears.
@export var needs_cursor: bool = false

var active := false

## Said one per successful step, without stopping the game.
@export var step_lines: PackedStringArray
var _said := 0
@export var max_misses := 3
@export var fail_line := "Nanay: Oops, not quite. Let's try again, anak."
var _misses := 0
var _subtitle: Label


func _ready() -> void:
	hide()


func start() -> void:
	active = true
	show()
	if lock_player:
		Player.freeze(self, needs_cursor)
	get_tree().call_group(&"hud", "hide")
	_misses = 0
	_on_start()
	Audio.play_sfx("minigame_start")


## Back out without winning (Esc, or the button on screen).
func leave() -> void:
	if not active:
		return
	active = false
	_said = 0
	_misses = 0
	_on_leave()
	Audio.play_sfx("ui_click")
	if lock_player:
		Player.unfreeze(self)
	hide()
	get_tree().call_group(&"hud", "show")
	cancelled.emit()


## Override to stop anything still running (a looping sound, say).
func _on_leave() -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if active and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()


## Override in the minigame to build its UI or reset its state.
func _on_start() -> void:
	pass


## Call this when the player wins.
func finish() -> void:
	active = false
	Audio.play_sfx("minigame_solved")
	if lock_player:
		Player.unfreeze(self)
	await get_tree().create_timer(0.4).timeout
	hide()
	get_tree().call_group(&"hud", "show")
	solved.emit()

func say_step() -> void:
	if _said >= step_lines.size():
		return
	_said += 1
	_caption(step_lines[_said - 1])


func _caption(words: String) -> void:
	if _subtitle == null:
		_subtitle = Label.new()
		_subtitle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_subtitle.offset_top = -110.0
		_subtitle.offset_bottom = -75.0
		_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_subtitle.add_theme_font_size_override("font_size", 28)
		_subtitle.add_theme_constant_override("outline_size", 8)
		add_child(_subtitle)
	_subtitle.text = words
	_subtitle.modulate.a = 0.0
	create_tween().tween_property(_subtitle, "modulate:a", 1.0, 0.25)

## A slip. Too many and you start over.
func miss() -> void:
	_misses += 1
	if _misses >= max_misses:
		fail()


func fail() -> void:
	_misses = 0
	_said = 0
	_on_start()
	_caption(fail_line)
