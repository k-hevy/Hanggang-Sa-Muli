@tool
class_name Door
extends Node3D
## A hinged door built from a kit door model (frame + leaf).
## Put a kit door .glb in `model`, set the width of the opening it fills, and place it on the wall.
##   - the player opens and closes it with the interact key
##   - `locked` doors ignore the player; `open_when_flag` unlocks and opens the door when that GameState flag is set
##   - positive `open_angle` swings the door toward -Z, negative toward +Z (rotate the Door node to face other walls)
## This is a @tool script, so the door also shows up in the editor viewport (visual only).

signal opened
signal closed

# Measurements of the kit's door models (before any scaling). We squeeze them to fit our openings.
const KIT_PASSAGE := 1.635       # width of the opening inside the kit frame
const KIT_LEAF_HEIGHT := 2.587   # height of the door leaf
const KIT_FRAME_DEPTH := 0.266   # how thick the frame is
const KIT_FRAME_Z := 2.0         # the kit puts the door 2 m from the middle of its 4 m cell
const KIT_HINGE := Vector3(-0.818, 0.05, 2.0)   # where the leaf swings from

@export var model: PackedScene:
	set(value):
		model = value
		_rebuild_if_ready()
@export var passage_width := 0.9:   ## clear width of the doorway in metres (match the cut in the wall)
	set(value):
		passage_width = value
		_rebuild_if_ready()
@export var door_height := 2.1:
	set(value):
		door_height = value
		_rebuild_if_ready()
@export var wall_thickness := 0.12:   ## the frame is made exactly this thick so it sits flush in the wall
	set(value):
		wall_thickness = value
		_rebuild_if_ready()
@export_range(-120.0, 120.0) var open_angle := 90.0:
	set(value):
		open_angle = value
		_rebuild_if_ready()
@export var start_open := true:
	set(value):
		start_open = value
		_rebuild_if_ready()
@export var locked := false:
	set(value):
		locked = value
		_refresh_interaction()
@export var open_when_flag: StringName   ## e.g. door_open: when this GameState flag is set, unlock and swing open
@export var open_time := 0.6

var is_open := false

var _hinge: Node3D
var _body: Interactable        # the door leaf as an interactable body (game only)
var _built: Array[Node] = []   # everything this script added, so a rebuild can remove it cleanly
var _tween: Tween
var _swing := 0.0:             # current angle in degrees; tweened when opening and closing
	set(value):
		_swing = value
		if _hinge:
			_hinge.rotation.y = deg_to_rad(_swing)


func _ready() -> void:
	if not Engine.is_editor_hint() and open_when_flag != &"":
		GameState.flag_changed.connect(_on_flag_changed)
		if GameState.has_flag(open_when_flag):   # already happened (e.g. after a reload)
			locked = false
			start_open = true
	_rebuild()


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


func open() -> void:
	_set_open(true)


func close() -> void:
	_set_open(false)


func _set_open(value: bool) -> void:
	if value == is_open:
		return
	is_open = value
	_refresh_interaction()
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "_swing", open_angle if value else 0.0, open_time)
	if value:
		opened.emit()
	else:
		closed.emit()
	if not Engine.is_editor_hint():
		Audio.play_sfx("door_open" if value else "door_close")


func _on_flag_changed(flag: StringName) -> void:
	if flag == open_when_flag and GameState.has_flag(flag):
		locked = false
		open()


func _rebuild_if_ready() -> void:
	if is_inside_tree():
		_rebuild()


func _rebuild() -> void:
	if _tween:
		_tween.kill()
	for node in _built:
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	_built.clear()
	_hinge = null
	_body = null
	if model == null:
		return

	var scale3 := Vector3(passage_width / KIT_PASSAGE, door_height / KIT_LEAF_HEIGHT, wall_thickness / KIT_FRAME_DEPTH)

	var frame := model.instantiate() as Node3D
	var leaf := _find_leaf(frame)
	if leaf == null:
		push_error("Door '%s': could not find the door leaf in the model." % name)
		frame.free()
		return
	leaf.get_parent().remove_child(leaf)   # the leaf gets its own hinge, so it can swing
	_unown(leaf)
	frame.scale = scale3
	frame.position = Vector3(0, 0, -KIT_FRAME_Z * scale3.z)   # put the middle of the frame on this node
	add_child(frame)
	_built.append(frame)

	_hinge = Node3D.new()
	_hinge.name = "Hinge"
	_hinge.position = Vector3(KIT_HINGE.x * scale3.x, KIT_HINGE.y * scale3.y, 0)
	add_child(_hinge)
	_built.append(_hinge)

	leaf.position = Vector3.ZERO
	leaf.scale = scale3
	if Engine.is_editor_hint():
		_hinge.add_child(leaf)   # editor: look only
	else:
		_body = Interactable.new()
		_body.name = "Leaf"
		_hinge.add_child(_body)
		_body.add_child(leaf)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(passage_width, door_height, maxf(wall_thickness * 0.8, 0.08))
		shape.shape = box
		shape.position = Vector3(passage_width / 2.0, door_height / 2.0 - _hinge.position.y, 0)
		_body.add_child(shape)
		_body.interacted.connect(func(_by: Node) -> void: toggle())

	is_open = start_open
	_swing = open_angle if is_open else 0.0
	_refresh_interaction()


## Imported nodes remember the model they came from; the leaf is leaving that model, so forget it.
func _unown(node: Node) -> void:
	node.owner = null
	for child in node.get_children():
		_unown(child)


## The kit nests the leaf inside the frame; it is the one piece that sits away from the middle (at the hinge).
func _find_leaf(root: Node) -> Node3D:
	for node: Node3D in root.find_children("*", "Node3D", true, false):
		if node.position.x < -0.5 and node.position.z > 1.5:
			return node
	return null


func _refresh_interaction() -> void:
	if _body:
		_body.enabled = not locked
		_body.prompt_text = "Close: Door" if is_open else "Open: Door"
