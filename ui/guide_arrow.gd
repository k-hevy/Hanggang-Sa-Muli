extends CanvasLayer
## A gold arrow that points at whatever the player should do next.
## On screen it bobs above the object; otherwise it sits at the edge and points the way.

@export var world: Node3D    ## the present-day house
@export var host: Node3D     ## where memories are instanced
@export var chores: Chores
@export var margin := 60.0

var _arrow := Polygon2D.new()
var _talking := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # so it can hide itself on pause
	add_to_group(&"hud")   # hidden together with the rest of the HUD
	_arrow.polygon = PackedVector2Array([Vector2(0, 22), Vector2(-18, -6), Vector2(-7, -6),
			Vector2(-7, -24), Vector2(7, -24), Vector2(7, -6), Vector2(18, -6)])
	_arrow.color = Color(1.0, 0.8, 0.3)
	add_child(_arrow)
	DialogueManager.dialogue_started.connect(func(_r): _talking = true)
	DialogueManager.dialogue_ended.connect(func(_r): _talking = false)
	Events.ending_triggered.connect(queue_free)


func _process(_delta: float) -> void:
	var target := _find_target()
	var camera := get_viewport().get_camera_3d()
	_arrow.visible = target != null and camera != null and not _talking and not get_tree().paused
	if not _arrow.visible:
		return
	var at := target.global_position + Vector3.UP * 0.35
	var size := get_viewport().get_visible_rect().size
	var inner := Rect2(Vector2.ONE * margin, size - Vector2.ONE * margin * 2.0)
	var point := camera.unproject_position(at)
	var bob := sin(Time.get_ticks_msec() * 0.006) * 6.0
	if not camera.is_position_behind(at) and inner.has_point(point):
		_arrow.position = point + Vector2(0, -30 + bob)
		_arrow.rotation = 0.0
		return
	# off screen: use the direction as seen by the camera (works behind us too)
	var local := camera.global_transform.affine_inverse() * at
	var direction := Vector2(local.x, -local.y)
	if local.z > 0.0:
		direction.y = 0.0   # behind: turn left or right
	if direction.length() < 0.01:
		direction = Vector2.RIGHT
	direction = direction.normalized()
	var half := inner.size / 2.0
	var reach := minf(half.x / maxf(absf(direction.x), 0.001), half.y / maxf(absf(direction.y), 0.001))
	_arrow.position = size / 2.0 + direction * (reach + bob)
	_arrow.rotation = direction.angle() - PI / 2


func _find_target() -> Node3D:
	# in a memory: the activity, then the way out
	if host.get_child_count() > 0:
		var memory := host.get_child(0) as Flashback
		if memory == null:
			return null
		if not memory.is_task_done:
			if memory.next_person():
				return memory.next_person()
			var trigger := memory.activity_trigger
			return trigger if trigger and trigger.enabled else null
		return memory.exit_cube if memory.can_leave() and not memory.auto_leave else null
	if not world.is_inside_tree():
		return null
	if GameState.has_flag(Flags.ALL_TASKS_DONE):
		return world.get_node_or_null("TaskProps/Phone") as Node3D
	if not GameState.has_flag(&"chores_done"):
		return chores.next_thing()
	for task: Task in get_tree().get_nodes_in_group(&"tasks"):
		if task.state == Task.State.READY:
			return task.interactable
	if not GameState.has_flag(Flags.MISTLETOE):
		return chores.reward as Node3D
	return null
