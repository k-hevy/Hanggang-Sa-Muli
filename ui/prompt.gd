extends CanvasLayer
## The HUD: interaction prompt, crosshair and the current objective.

@onready var label: Label = $Label
@onready var objective: Label = $Objective


func _ready() -> void:
	add_to_group(&"hud")
	label.hide()
	Events.prompt_changed.connect(_on_prompt_changed)
	Events.flashback_started.connect(func(_s): objective.text = "Look around. Use the object under the warm light.")
	Events.flashback_finished.connect(func(_s): _refresh())
	Events.ending_triggered.connect(hide)
	GameState.flag_changed.connect(func(_f): _refresh.call_deferred())
	_refresh()


func _refresh() -> void:
	if GameState.has_flag(Flags.ALL_TASKS_DONE):
		objective.text = "Tingnan ang telepono."
	elif GameState.has_flag(Flags.MISTLETOE):
		objective.text = "Sundan ang ilaw."
	elif GameState.has_flag(&"chores_done"):
		objective.text = "May iniwan si Lolo."
	else:
		objective.text = "Tingnan ang sulat, ref, at orasan."


func _on_prompt_changed(text: String) -> void:
	label.visible = text != ""
	label.text = "[E] " + text
