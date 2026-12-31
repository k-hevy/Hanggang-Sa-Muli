extends CanvasLayer
## The HUD: interaction prompt, crosshair and the current objective.

@onready var label: Label = $Label
@onready var objective: Label = $Objective

var _in_memory := false


## Used by memories to say what to do next.
func set_objective(words: String) -> void:
	objective.text = words


func _ready() -> void:
	add_to_group(&"hud")
	label.hide()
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
	label.visible = text != ""
	label.text = "[E] " + text
