class_name Keepsakes
extends Node
## One thing from each memory turns up in the present-day house once that memory is done.
## Look at it to hear what it means now.

const THINGS := [
	# flag, model, size, where (x, z), title in ending.dialogue
	["level_1_done", "res://assets/kit/props/plate.glb", 0.35, Vector2(-3.3, 1.0), "keep_1", "Nanay's plate"],
	["level_2_done", "res://assets/kit/props/scotch.glb", 0.2, Vector2(-0.95, -2.15), "keep_2", "Tatay's tape"],
	["level_3_done", "res://assets/kit/props/phone.glb", 0.22, Vector2(0.62, -2.9), "keep_3", "Nanay's old phone"],
	["level_4_done", "res://assets/kit/props/teddybear.glb", 0.4, Vector2(-2.1, -2.35), "keep_4", "Bunso's bear"],
]

@export var world: Node3D
@export var dialogue: DialogueResource
@export var balloon_scene: PackedScene


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag)


func _on_flag(flag: StringName) -> void:
	for thing: Array in THINGS:
		if flag != StringName(thing[0]):
			continue
		var keepsake := PickupSpot.make("Keepsake_" + thing[4], thing[5], thing[1], thing[3])
		keepsake.size = thing[2]
		var talk := DialogueTrigger.new()
		talk.dialogue = dialogue
		talk.title = thing[4]
		talk.balloon_scene = balloon_scene
		keepsake.add_child(talk)
		keepsake.interacted.connect(func(_by: Node) -> void: talk.play())
		world.add_child(keepsake)
