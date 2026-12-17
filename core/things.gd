extends Interactable

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	interacted.connect(_on_interacted)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _on_interacted(_by: Node) -> void:
	print("hello")
