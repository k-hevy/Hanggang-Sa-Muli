extends Node3D
class_name Flashback

signal finished


func complete(_by : Node) -> void:
	finished.emit()
