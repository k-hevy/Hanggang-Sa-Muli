extends Control

const GAME_SCENE := "res://main.tscn"

@onready var start_button: Button = %StartButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	start_button.pressed.connect(func():
		Audio.play_sfx("game_start")
		get_tree().change_scene_to_file(GAME_SCENE))
	quit_button.pressed.connect(get_tree().quit)
	start_button.grab_focus()
	quit_button.visible = not OS.has_feature("web")
	_show_controls()
	var drift := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	drift.tween_property($Camera3D, "rotation_degrees:y", 70.0, 9.0)
	drift.tween_property($Camera3D, "rotation_degrees:y", 50.0, 9.0)


## One line along the bottom so nobody has to guess the keys.
func _show_controls() -> void:
	var keys := Label.new()
	keys.text = "WASD  move      Mouse  look      E or click  interact      Esc  pause / leave a minigame"
	keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	keys.offset_top = -48.0
	keys.offset_bottom = -16.0
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.add_theme_font_size_override("font_size", 20)
	keys.add_theme_constant_override("outline_size", 8)
	add_child(keys)
