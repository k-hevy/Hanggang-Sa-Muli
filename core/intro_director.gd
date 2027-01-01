extends Node
## The opening: black screen, the phone buzzes, you wake looking at the ceiling and sit up.

@export var wake_line: DialogueTrigger
@export var player: Player

var _waking: Tween


func _ready() -> void:
	if not player.is_node_ready():
		await player.ready
	Player.freeze(self)
	var layer := CanvasLayer.new()
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	add_child(layer)
	await get_tree().process_frame
	get_tree().call_group(&"hud", "hide")   # no objective or crosshair over the black screen
	var stand := player.global_position
	player.set_physics_process(false)
	player.global_position = Vector3(2.3, 0.9, -2.6)   # on the bed
	var height := player.head.position.y
	player.head.position.y = height - 0.7
	player.head.rotation.x = 1.3
	# one tween for the whole waking up, so that a click or E can jump to the end
	var hint := Label.new()
	hint.text = "E or click to skip"
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_right -= 24.0
	hint.offset_bottom -= 18.0
	hint.modulate.a = 0.6
	layer.add_child(hint)
	_waking = create_tween().set_trans(Tween.TRANS_SINE)
	_waking.tween_interval(0.8)
	_waking.tween_callback(func(): Audio.play_sfx("phone_vibrate"))
	_waking.tween_interval(1.6)
	_waking.tween_property(black, "color:a", 0.0, 2.0)
	_waking.tween_interval(0.2)
	_waking.tween_property(player.head, "position:y", height, 2.2)
	_waking.parallel().tween_property(player.head, "rotation:x", 0.0, 2.2)
	_waking.tween_property(player, "global_position", Vector3(3.9, stand.y, -1.9), 1.2)
	await _waking.finished
	_waking = null
	player.set_physics_process(true)
	layer.queue_free()
	get_tree().call_group(&"hud", "show")
	await wake_line.play()
	Player.unfreeze(self)


func _unhandled_input(event: InputEvent) -> void:
	if _waking == null:
		return
	if event.is_action_pressed("interact") or (event is InputEventMouseButton and event.pressed):
		get_viewport().set_input_as_handled()
		_waking.custom_step(60.0)
