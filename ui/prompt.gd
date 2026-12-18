extends CanvasLayer

@onready var label: Label = $Label

func _ready() -> void:
	label.hide()
	Events.prompt_changed.connect(_on_prompt_changed)

func _on_prompt_changed(text: String) -> void:
	label.visible = text != ""
	label.text = "[E] " + text
