extends Node
class_name Pickup

@export var interactable: Interactable
@export var visual: Node3D
@export var flag: StringName        
@export var dialogue: DialogueTrigger

const FLOATING := preload("res://components/floating.gd")
const SPARKLE := preload("res://components/sparkle.gd")

var _hover: Node

func _ready() -> void:
	interactable.interacted.connect(_on_interacted)
	var model := visual.get_node_or_null("Model") as Node3D
	if model:   # it floats, so you notice it
		_hover = FLOATING.new()
		_hover.lift = 0.3
		_hover.sway = PI
		model.add_child.call_deferred(_hover)

func _on_interacted(_by: Node) -> void:
	GameState.set_flag(flag)
	(interactable as CollisionObject3D).collision_layer = 0
	var model := visual.get_node_or_null("Model") as Node3D
	if model:
		_hover.process_mode = Node.PROCESS_MODE_DISABLED
		SPARKLE.burst(get_tree().current_scene, model.global_position)
		FLOATING.present(model, 1.1)
	else:
		visual.hide()
	if dialogue:
		await dialogue.play()
	visual.hide()
