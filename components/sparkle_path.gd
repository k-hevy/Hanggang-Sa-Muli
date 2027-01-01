extends MultiMeshInstance3D
## A trail of sparkles along the floor from the player to `goal`, going round walls.
## Made by flashback.gd while you look for the mistletoe.

const SPARKLE := preload("res://components/sparkle.gd")
const CELL := 0.25                            ## size of one square of the floor grid (metres)
const AREA := Rect2(-8.0, -7.0, 16.0, 14.0)   ## the part of the house the grid covers (x, z)
const MAX_DOTS := 90
const GAP := 0.28                             ## metres between two sparkles
const CHIME_EVERY := 2.6                      ## seconds between shimmer sounds

var goal: Node3D

var _grid: AStarGrid2D
var _floor := 0.0
var _points := PackedVector3Array()
var _wait := 0.0
var _chime := 0.0


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = SPARKLE.quad(0.16, BaseMaterial3D.BILLBOARD_ENABLED)
	mm.instance_count = MAX_DOTS
	mm.visible_instance_count = 0
	multimesh = mm


func _process(delta: float) -> void:
	var player := Player.current
	if player == null or not is_instance_valid(goal) or not player.can_move:
		multimesh.visible_instance_count = 0
		_wait = 0.0
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.4
		_find_path(player)
	_chime -= delta
	if _chime <= 0.0:
		_chime = CHIME_EVERY
		Audio.play_sfx("mistletoe_spark", -9.0)
	_draw_dots()


func _draw_dots() -> void:
	var now := Time.get_ticks_msec() * 0.001
	var count := mini(_points.size(), MAX_DOTS)
	multimesh.visible_instance_count = count
	for i in count:
		# a wave of brightness that runs toward the mistletoe
		var wave := 0.5 + 0.5 * sin(i * 0.7 - now * 6.0)
		var size := 0.45 + 0.75 * wave
		var at := _points[i] + Vector3.UP * sin(now * 2.0 + i) * 0.03
		multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * size), at))
		var colour: Color = SPARKLE.COLOURS[0].lerp(SPARKLE.COLOURS[1], wave)
		colour.a = 0.4 + 0.6 * wave
		multimesh.set_instance_color(i, colour)


func _find_path(player: Player) -> void:
	var space := get_world_3d().direct_space_state
	var down := PhysicsRayQueryParameters3D.create(player.global_position, player.global_position + Vector3.DOWN * 3.0)
	down.exclude = [player.get_rid()]
	var ground := space.intersect_ray(down)
	if not ground.is_empty():
		_floor = ground.position.y
	if _grid == null:
		_build_grid(space, player)
	var from := _free_cell(_cell(player.global_position))
	var to := _free_cell(_cell(goal.global_position))
	var flat := _grid.get_point_path(from, to, true)

	var route := PackedVector3Array()
	for p in flat:
		route.append(Vector3(p.x, _floor + 0.12, p.y))
	if route.size() < 2:   # nothing found: point straight at it
		route = PackedVector3Array([Vector3(player.global_position.x, _floor + 0.12, player.global_position.z),
				Vector3(goal.global_position.x, _floor + 0.12, goal.global_position.z)])

	# evenly spaced dots, starting a little way in front of your feet
	_points.clear()
	var next := 0.6
	var walked := 0.0
	for i in route.size() - 1:
		var length := route[i].distance_to(route[i + 1])
		while next <= walked + length and length > 0.0:
			_points.append(route[i].lerp(route[i + 1], (next - walked) / length))
			next += GAP
		walked += length
	# then climb up to the mistletoe itself
	var foot := route[route.size() - 1]
	var height := goal.global_position.y - foot.y
	for i in range(1, int(height / GAP) + 1):
		_points.append(foot.lerp(goal.global_position, i * GAP / height))


## Walls are solid, furniture is just "expensive" (its boxes are bigger than it looks), doors are free.
func _build_grid(space: PhysicsDirectSpaceState3D, player: Player) -> void:
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(0, 0, int(AREA.size.x / CELL), int(AREA.size.y / CELL))
	_grid.cell_size = Vector2.ONE * CELL
	_grid.offset = AREA.position
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var ball := SphereShape3D.new()
	ball.radius = 0.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.exclude = [player.get_rid()]
	for x in _grid.region.size.x:
		for y in _grid.region.size.y:
			var id := Vector2i(x, y)
			var at := _grid.get_point_position(id)
			query.transform = Transform3D(Basis(), Vector3(at.x, _floor + 0.6, at.y))
			for hit in space.intersect_shape(query, 8):
				var body := hit.collider as Node
				if body is CSGShape3D:
					_grid.set_point_solid(id, true)
					break
				if body.name != &"Leaf":
					_grid.set_point_weight_scale(id, 10.0)


func _cell(at: Vector3) -> Vector2i:
	var id := Vector2i(((Vector2(at.x, at.z) - AREA.position) / CELL).round())
	return id.clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)


## The nearest square that is not inside a wall.
func _free_cell(id: Vector2i) -> Vector2i:
	for ring in 8:
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var other := id + Vector2i(x, y)
				if _grid.is_in_boundsv(other) and not _grid.is_point_solid(other):
					return other
	return id
