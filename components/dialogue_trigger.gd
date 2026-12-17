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
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.can_move = false
	if balloon_scene:
		DialogueManager.show_dialogue_balloon_scene(balloon_scene, dialogue, title)
	else:
		DialogueManager.show_dialogue_balloon(dialogue, title)
	await DialogueManager.dialogue_ended
	if player:
		player.can_move = true
	finished.emit()
