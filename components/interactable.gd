extends StaticBody3D
class_name Interactable

signal interacted(b : Node)

func interact(by : Node) -> void:
	interacted.emit(by)
	
