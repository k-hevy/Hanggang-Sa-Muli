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
	await show_line(dialogue, title, balloon_scene)
	Player.unfreeze(self)
	finished.emit()


static var _open: Node   ## the balloon on screen, if any


## Every dialogue goes through here. A second one waits its turn instead of
## opening on top of the first, which used to leave a box nobody could close.
static func show_line(resource: DialogueResource, from: String, scene: PackedScene = null) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	while is_instance_valid(_open):
		await tree.process_frame
	var balloon: Node
	if scene:
		balloon = DialogueManager.show_dialogue_balloon_scene(scene, resource, from)
	else:
		balloon = DialogueManager.show_dialogue_balloon(resource, from)
	_open = balloon
	await balloon.tree_exited
