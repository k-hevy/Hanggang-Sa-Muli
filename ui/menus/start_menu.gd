extends Control

const GAME_SCENE := "res://main.tscn"

@onready var start_button: Button = %StartButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	start_button.pressed.connect(func(): get_tree().change_scene_to_file(GAME_SCENE))
	quit_button.pressed.connect(get_tree().quit)
	start_button.grab_focus()
	quit_button.visible = not OS.has_feature("web")
	var drift := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	drift.tween_property($Camera3D, "rotation_degrees:y", 70.0, 9.0)
	drift.tween_property($Camera3D, "rotation_degrees:y", 50.0, 9.0)
