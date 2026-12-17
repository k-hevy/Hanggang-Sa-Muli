extends Warmth

@onready var interactable: Interactable = $StaticBody3D

func _ready() -> void:
	super._ready()
	interactable.interacted.connect(_on_interacted)

func _on_interacted(_by: Node) -> void:
	print("LOL")
	light_up()
