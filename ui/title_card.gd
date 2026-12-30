extends CanvasLayer
class_name TitleCard

@export var fade_time: float = 3.0
@export var text: String = "Hanggang sa muli."

@onready var background: ColorRect = $Background
@onready var label: Label = $Background/Label


func _ready() -> void:
	label.text = text
	hide()


func play() -> void:
	background.modulate.a = 0.0
	show()
	Audio.play_sfx("title_card")
	var t := create_tween()
	t.tween_property(background, "modulate:a", 1.0, fade_time)
	await t.finished
