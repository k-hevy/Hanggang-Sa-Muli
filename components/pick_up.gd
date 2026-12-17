extends Node
class_name Pickup

@export var interactable: Interactable
@export var visual: Node3D
@export var flag: StringName        
@export var dialogue: DialogueTrigger

func _ready() -> void:
	interactable.interacted.connect(_on_interacted)

func _on_interacted(_by: Node) -> void:
	GameState.set_flag(flag)
	(interactable as CollisionObject3D).collision_layer = 0
	visual.hide()
	if dialogue:
		dialogue.play()
