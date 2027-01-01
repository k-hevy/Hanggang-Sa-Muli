extends CanvasLayer
## The HUD: interaction prompt, crosshair and the current objective.

const PROMPT_BUTTON := preload("res://ui/prompt_button.gd")

var button := PROMPT_BUTTON.new()

@onready var label: Label = $Label
@onready var objective: Label = $Objective

var _in_memory := false
var _shown := ""   ## the goal currently on screen
var _pop: Tween


## The goal sits on a card of its own, to match the button.
func _style_objective() -> void:
	var card := StyleBoxFlat.new()
	card.bg_color = Color(0.13, 0.08, 0.06, 0.85)
	card.border_color = Color(1.0, 0.78, 0.4)
	card.border_width_left = 6
	card.set_corner_radius_all(12)
	card.set_content_margin_all(10.0)
	card.content_margin_left = 20.0
	card.content_margin_right = 20.0
	objective.add_theme_stylebox_override("normal", card)
	objective.add_theme_font_size_override("font_size", 24)
	objective.add_theme_color_override("font_color", Color(1.0, 0.95, 0.83))


## A new goal slides in and glows for a moment, so it isn't missed.
func _process(_delta: float) -> void:
	if objective.text == _shown:
		return
	_shown = objective.text
	objective.visible = _shown != ""
	objective.reset_size()
	if _pop:
		_pop.kill()
	objective.position.x = -30.0
	objective.modulate = Color(1.7, 1.5, 1.1, 0.0)
	_pop = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_pop.tween_property(objective, "position:x", 20.0, 0.35)
	_pop.tween_property(objective, "modulate:a", 1.0, 0.35)
	_pop.tween_property(objective, "modulate", Color.WHITE, 1.2).set_delay(0.8)


## Used by memories to say what to do next.
func set_objective(words: String) -> void:
	objective.text = words


func _ready() -> void:
	add_to_group(&"hud")
	label.hide()   # replaced by the pop-up button
	add_child(button)
	_style_objective()
	Events.prompt_changed.connect(_on_prompt_changed)
	Events.flashback_started.connect(func(_s):
		_in_memory = true
		objective.text = "Look around, talk to everyone, then use the object under the warm light.")
	Events.flashback_finished.connect(func(_s):
		_in_memory = false
		_refresh())
	Events.ending_triggered.connect(hide)
	GameState.flag_changed.connect(func(_f): _refresh.call_deferred())
	_refresh()


func _refresh() -> void:
	if _in_memory:
		return   # a dialogue choice must not bring back the present-day goal
	if GameState.has_flag(Flags.ALL_TASKS_DONE):
		objective.text = "Check your phone."
	elif GameState.has_flag(Flags.MISTLETOE):
		objective.text = "Follow the light."
	elif GameState.has_flag(&"chores_done"):
		objective.text = "Lolo left you something."
	else:
		objective.text = "Look at the note, the fridge and the clock."


func _on_prompt_changed(text: String) -> void:
	button.show_prompt(text)
