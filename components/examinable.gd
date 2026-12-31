extends Interactable
class_name Examinable
## An object in a memory the player can look at: interact -> a short line of dialogue.
## Everything is set on this one node in the Inspector.

@export_group("Dialogue")
@export var dialogue: DialogueResource
@export var title: String = "start"        ## the "~ title" in the .dialogue file
@export var balloon_scene: PackedScene     ## same balloon the Intro uses
@export var once: bool = false             ## true = can only be examined once

## Optional: also flip this switch, e.g. looking at the TV turns it on.
@export var also_toggles: NodePath

var _trigger := DialogueTrigger.new()


func _ready() -> void:
	_trigger.dialogue = dialogue
	_trigger.title = title
	_trigger.balloon_scene = balloon_scene
	add_child(_trigger)
	interacted.connect(_on_interacted)


func _on_interacted(_by: Node) -> void:
	Audio.play_sfx("paper_rustle" if title == "note" else "interact_look")
	var switch := get_node_or_null(also_toggles) as Switch
	if switch:
		switch._toggle()
	await _trigger.play()
	if once:
		enabled = false
