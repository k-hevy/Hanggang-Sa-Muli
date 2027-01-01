extends Node
class_name Pickup

@export var interactable: Interactable
@export var visual: Node3D
@export var flag: StringName        
@export var dialogue: DialogueTrigger

const FLOATING := preload("res://components/floating.gd")
const SPARKLE := preload("res://components/sparkle.gd")

func _ready() -> void:
	interactable.interacted.connect(_on_interacted)

func _on_interacted(_by: Node) -> void:
	GameState.set_flag(flag)
	(interactable as CollisionObject3D).collision_layer = 0
	var model := visual.get_node_or_null("Model") as Node3D
	if model:
		SPARKLE.burst(get_tree().current_scene, model.global_position)
		FLOATING.present(model, 1.1)
	else:
		visual.hide()
	if dialogue:
		await dialogue.play()
	visual.hide()
