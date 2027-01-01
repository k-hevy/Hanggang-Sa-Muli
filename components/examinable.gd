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

## What each thing sounds like when you look at it. Anything not listed just "ticks".
const LOOK_SOUNDS := {
	"note": "paper_rustle", "passport": "paper_rustle", "bills": "paper_rustle",
	"calendar": "paper_rustle", "handmade": "paper_rustle", "photos": "paper_rustle",
	"photo": "paper_rustle", "box": "paper_rustle", "box_now": "paper_rustle",
	"piggybank": "coin_drop", "medicine": "pill_bottle", "drawer": "drawer_rattle",
	"table": "plate_clink", "spaghetti": "plate_clink", "food": "plate_clink",
	"cookies": "plate_clink", "keso": "plate_clink", "bibingka": "plate_clink",
	"chair": "chair_creak", "sala": "chair_creak",
	"lolo_blanket": "cloth_fold", "teddy": "cloth_fold", "luggage": "cloth_fold",
	"tree": "ornament_hang", "parol": "ornament_hang",
}


func _ready() -> void:
	_trigger.dialogue = dialogue
	_trigger.title = title
	_trigger.balloon_scene = balloon_scene
	add_child(_trigger)
	interacted.connect(_on_interacted)


## Swaps which "~ title" plays next, without changing the sound or the setting above.
func set_title(next: String) -> void:
	_trigger.title = next


func _on_interacted(_by: Node) -> void:
	Audio.play_varied(LOOK_SOUNDS.get(title, "interact_look"))
	var switch := get_node_or_null(also_toggles) as Switch
	if switch:
		switch._toggle()
	await _trigger.play()
	if once:
		enabled = false
