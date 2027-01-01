@tool
extends Node3D
## A fresh face and working hands for the wall clock. The night starts at 11:00
## and every finished memory brings it closer to midnight.
## Lives under House/Furniture/Clock. The face looks along the clock's +X.

## Minutes past 11 after 0, 1, 2, 3 and 4 memories, then 60 = midnight at the ending.
@export var minutes: PackedInt32Array = [0, 15, 30, 45, 55]
@export var radius := 0.235

var _hour: Node3D
var _minute: Node3D


func _ready() -> void:
	rotation.y = PI / 2.0   # from here on, +Z points out of the face
	var face := CylinderMesh.new()
	face.top_radius = radius
	face.bottom_radius = radius
	face.height = 0.004
	_part(self, face, Color(0.93, 0.9, 0.82), Vector3(0, 0, 0.032)).rotation.x = PI / 2.0
	var paper := face.material as StandardMaterial3D
	paper.emission_enabled = true   # readable in the dark house
	paper.emission = Color(0.22, 0.21, 0.18)
	for i in 12:
		var angle := i * TAU / 12.0
		var tick := _box(Vector3(0.012, 0.045 if i % 3 == 0 else 0.022, 0.002))
		var mark := _part(self, tick, Color.BLACK, Vector3(sin(angle), cos(angle), 0) * radius * 0.83 + Vector3(0, 0, 0.035))
		mark.rotation.z = -angle
	_hour = _hand(radius * 0.5, 0.022, 0.038)
	_minute = _hand(radius * 0.75, 0.013, 0.041)
	_show(0.0)
	if Engine.is_editor_hint():
		return
	# inside a memory it is a different night, so leave the old clock alone
	var node := get_parent()
	while node:
		if node is Flashback:
			hide()
			return
		node = node.get_parent()
	GameState.flag_changed.connect(func(_f): _update(true))
	_update(false)


func _enter_tree() -> void:
	if _hour and not Engine.is_editor_hint():
		_update.call_deferred(true)   # back from a memory: let the player see it move


func _update(animate: bool) -> void:
	var done := 0
	for i in range(1, 5):
		if GameState.has_flag(StringName("level_%d_done" % i)):
			done += 1
	var target := 60.0 if GameState.has_flag(Flags.DOOR_OPEN) else float(minutes[done])
	if not animate:
		_show(target)
		return
	var from := fposmod(-_minute.rotation.z, TAU) / TAU * 60.0
	if is_equal_approx(target, 60.0) and from < 0.5:
		from = 60.0
	create_tween().tween_method(_show, from, target, 2.5).set_delay(0.5)


## `past` = minutes after 11 o'clock.
func _show(past: float) -> void:
	_minute.rotation.z = -past / 60.0 * TAU
	_hour.rotation.z = -(11.0 + past / 60.0) / 12.0 * TAU


func _hand(length: float, width: float, depth: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position.z = depth
	add_child(pivot)
	_part(pivot, _box(Vector3(width, length, 0.003)), Color(0.08, 0.06, 0.05), Vector3(0, length * 0.42, 0))
	return pivot


func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _part(parent: Node, mesh: PrimitiveMesh, colour: Color, at: Vector3) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	mesh.material = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	parent.add_child(part)
	return part
