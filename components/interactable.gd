extends StaticBody3D
class_name Interactable

signal interacted(b: Node)

@export var prompt_text: String = "Interact"   ## shown on screen: "[E] Interact"
@export var enabled: bool = true

func can_interact() -> bool:
	return enabled

func interact(by: Node) -> void:
	if can_interact():
		interacted.emit(by)
