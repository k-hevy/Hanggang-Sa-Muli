extends Control
class_name PauseMenu

@onready var volume_slider: HSlider = %VolumeSlider
@onready var resume_button: Button = %ResumeButton
@onready var quit_button: Button = %QuitButton

var _hidden_hud: Array[Node] = []   ## HUD layers hidden while paused


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # keep working while the game is paused
	hide()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	volume_slider.value_changed.connect(_on_volume_changed)
	resume_button.pressed.connect(close)
	var album := Button.new()
	album.text = "Memory album"
	album.pressed.connect(func() -> void: add_child(MemoryAlbum.new()))
	resume_button.add_sibling(album)
	for child in resume_button.get_parent().get_children():
		if child is Label:
			child.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		child.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		child.custom_minimum_size.x = 260
	quit_button.visible = not OS.has_feature("web")
	%Sensitivity.set_value_no_signal(Player.saved_sensitivity(%Sensitivity.value))
	%Sensitivity.value_changed.connect(func(v: float):
		Player.current.mouse_sensitivity = v
		Player.save_sensitivity(v))
	%MenuButton.pressed.connect(_to_menu)
	quit_button.pressed.connect(get_tree().quit)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		close()
	elif Player.current and Player.current.can_move:   # not during dialogue or minigames
		open()
	else:
		return
	get_viewport().set_input_as_handled()


func open() -> void:
	show()
	# so the interact button and objective do not show through the dimmed screen
	_hidden_hud = get_tree().get_nodes_in_group(&"hud").filter(func(n: Node) -> bool: return n.visible)
	for layer in _hidden_hud:
		layer.hide()
	Audio.play_sfx("ui_pause")
	get_tree().paused = true
	Player.freeze(self, true)
	resume_button.grab_focus()


func close() -> void:
	for child in get_children():
		if child is MemoryAlbum:
			child.queue_free()
	hide()
	for layer in _hidden_hud:
		if is_instance_valid(layer):
			layer.show()
	_hidden_hud.clear()
	get_tree().paused = false
	Player.unfreeze(self)


func _on_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(value))
	AudioServer.set_bus_mute(0, value <= 0.001)

func _to_menu() -> void:
	close()
	Audio.stop_music()
	GameState.reset()
	get_tree().change_scene_to_file("res://ui/menus/start_menu.tscn")
