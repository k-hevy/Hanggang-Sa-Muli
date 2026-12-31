class_name Keepsakes
extends Node3D
## One thing from each memory turns up in the present-day house once that memory is done.
## The children are the things: keep_1 belongs to level_1, and so on. Move them freely.

@export var dialogue: DialogueResource   ## has a title per child name
@export var balloon_scene: PackedScene


func _ready() -> void:
	for thing: PickupSpot in get_children():
		var done := StringName("level_%s_done" % thing.name.get_slice("_", 1))
		thing.set_present(GameState.has_flag(done))
		var talk := DialogueTrigger.new()
		talk.dialogue = dialogue
		talk.title = thing.name
		talk.balloon_scene = balloon_scene
		thing.add_child(talk)
		thing.interacted.connect(func(_by: Node) -> void: talk.play())
		GameState.flag_changed.connect(func(flag: StringName) -> void:
			if flag == done:
				thing.set_present(true)
				Puff.over(thing))
