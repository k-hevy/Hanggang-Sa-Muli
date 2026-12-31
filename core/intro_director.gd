extends Node
## The opening: black screen, the phone buzzes, you wake looking at the ceiling and sit up.

@export var wake_line: DialogueTrigger
@export var player: Player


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
	await get_tree().create_timer(0.8).timeout
	Audio.play_sfx("phone_vibrate")
	await get_tree().create_timer(1.6).timeout
	create_tween().tween_property(black, "color:a", 0.0, 2.0)
	await get_tree().create_timer(2.2).timeout
	var sit := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	sit.tween_property(player.head, "position:y", height, 2.2)
	sit.tween_property(player.head, "rotation:x", 0.0, 2.2)
	await sit.finished
	var up := create_tween().set_trans(Tween.TRANS_SINE)
	up.tween_property(player, "global_position", Vector3(3.9, stand.y, -1.9), 1.2)
	await up.finished
	player.set_physics_process(true)
	layer.queue_free()
	get_tree().call_group(&"hud", "show")
	await wake_line.play()
	Player.unfreeze(self)
