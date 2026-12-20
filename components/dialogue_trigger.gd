extends Node
class_name DialogueTrigger

signal finished()

@export var dialogue: DialogueResource
@export var title: String = "start"
@export var balloon_scene: PackedScene   ## cold or warm balloon
@export var auto_start: bool = false


func _ready() -> void:
	if auto_start:
		play()


func play() -> void:
	Player.freeze(self)
	if balloon_scene:
		DialogueManager.show_dialogue_balloon_scene(balloon_scene, dialogue, title)
	else:
		DialogueManager.show_dialogue_balloon(dialogue, title)
	await DialogueManager.dialogue_ended
	Player.unfreeze(self)
	finished.emit()
