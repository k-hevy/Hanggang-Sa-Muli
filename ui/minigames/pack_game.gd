extends DrawnGame
## Packing Nanay's suitcase. Everything has to fit exactly, items can be turned,
## and the taxi is coming.

@export var seconds := 90.0

const CELL := 84.0
const GRID := Vector2i(5, 4)
const ORIGIN := Vector2(635, 220)
const ITEMS := [["Shirts", Vector2i(2, 2)], ["Jacket", Vector2i(2, 2)], ["Jeans", Vector2i(3, 1)],
		["Umbrella", Vector2i(3, 1)], ["Slippers", Vector2i(2, 1)], ["Gifts", Vector2i(2, 1)], ["Photo", Vector2i(2, 1)]]
const COLORS := [Color(0.27, 0.45, 0.7), Color(0.55, 0.3, 0.2), Color(0.3, 0.33, 0.42), Color(0.5, 0.22, 0.5),
		Color(0.2, 0.52, 0.45), Color(0.75, 0.24, 0.2), Color(0.72, 0.53, 0.2)]

var _placed := {}            # item index -> Rect2i in grid cells
var _turned: Array[bool] = []
var _picked := 0
var _left := 0.0
var _right_was_down := false


func _ready() -> void:
	super()
	helper = "nanay"
	how_to = ["Fit all seven things into the suitcase.", "Right click or R turns the item you're holding.", "Click a packed item to take it back out. Beat the taxi!"]
	cheers = ["Nanay: Good, that fits.", "Nanay: You're good at this.", "Me: One less thing... one step closer to goodbye."]
	max_misses = 0   # the clock is the pressure here, not mistakes


func _on_start() -> void:
	help = "Pick an item, click to place it. Right click or R turns it"
	_placed.clear()
	_turned.assign([false, false, false, false, false, false, false])
	_picked = 0
	_left = seconds + 30.0 * mini(fails, 3)


func _size_of(i: int) -> Vector2i:
	var s: Vector2i = ITEMS[i][1]
	return Vector2i(s.y, s.x) if _turned[i] else s


func _tray(i: int) -> Rect2:
	return Rect2(Vector2(160 + (i % 2) * 195, 230 + (i / 2) * 82), Vector2(180, 72))


## Where the picked item would go if clicked here (the cursor holds its middle).
func _target(at: Vector2) -> Rect2i:
	var s := _size_of(_picked)
	var cell := Vector2i(((at - ORIGIN) / CELL - Vector2(s) / 2.0).round())
	return Rect2i(cell, s)


func _fits(rect: Rect2i) -> bool:
	if _placed.has(_picked) or not Rect2i(Vector2i.ZERO, GRID).encloses(rect):
		return false
	for other: Rect2i in _placed.values():
		if rect.intersects(other):
			return false
	return true


func _turn() -> void:
	_turned[_picked] = not _turned[_picked]
	Audio.play_varied("item_rotate")


func _unhandled_key_input(event: InputEvent) -> void:
	if active and event.is_pressed() and not event.is_echo() and event is InputEventKey and event.keycode == KEY_R:
		_turn()


func press(at: Vector2) -> void:
	for i in ITEMS.size():
		if not _placed.has(i) and _tray(i).has_point(at):
			_picked = i
			Audio.play_varied("item_pick")
			return
	var cell := Vector2i(((at - ORIGIN) / CELL).floor())
	for i: int in _placed:
		if (_placed[i] as Rect2i).has_point(cell):
			_placed.erase(i)
			_picked = i
			Audio.play_varied("item_pick")
			return
	var rect := _target(at)
	if not _fits(rect):
		_shake = 0.6
		Audio.play_sfx("item_reject")
		return
	_placed[_picked] = rect
	Audio.play_varied("item_place", 0.0, 0.12)
	pop(at)
	cheer()
	if _placed.size() == ITEMS.size():
		Audio.play_sfx("zipper")
		get_tree().create_timer(0.4).timeout.connect(Audio.play_sfx.bind("suitcase_close"))
		help = ""
		finish()
		return
	for i in ITEMS.size():
		if not _placed.has(i):
			_picked = i
			break


func tick(delta: float) -> void:
	var right := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if right and not _right_was_down:
		_turn()
	_right_was_down = right
	var under := -1
	for i in ITEMS.size():
		if not _placed.has(i) and _tray(i).has_point(mouse()):
			under = i
	hover(under)
	if _left <= 10.0 and ceili(_left - delta) < ceili(_left):   # the last ten seconds tick
		Audio.play_sfx("clock_tick", 0.0, 1.0 if ceili(_left) % 2 == 0 else 0.85)
	_left -= delta
	if _left <= 0.0:
		Audio.play_sfx("taxi_horn")
		_shake = 1.0
		fail()
		_caption("Nanay: The taxi's here already. Let's repack.")


func paint() -> void:
	var inside := Rect2(ORIGIN, Vector2(GRID) * CELL)
	# suitcase: handle, shell, lining, latches
	draw_arc(Vector2(inside.get_center().x, inside.position.y - 20), 52.0, PI, TAU, 24, Color(0.22, 0.12, 0.07), 14.0, true)
	box(inside.grow(22), Color(0.48, 0.27, 0.13), 30, GOLD.darkened(0.35), 4)
	box(inside.grow(4), Color(0.55, 0.14, 0.14), 12)
	for x in GRID.x:
		for y in GRID.y:
			box(Rect2(ORIGIN + Vector2(x, y) * CELL, Vector2(CELL, CELL)).grow(-3), Color(0, 0, 0, 0.28), 10)
	for x: float in [inside.position.x + 50, inside.end.x - 80]:
		box(Rect2(x, inside.end.y + 8, 30, 22), GOLD, 5)
	for i: int in _placed:
		var r: Rect2i = _placed[i]
		_item(i, Rect2(ORIGIN + Vector2(r.position) * CELL, Vector2(r.size) * CELL).grow(-3), 1.0)
	for i in ITEMS.size():
		var t := _tray(i)
		if i == _picked and not _placed.has(i):
			box(t.grow(6), GOLD, 16)
		box(t, Color(0, 0, 0, 0.45), 12)
		if _placed.has(i):
			label("✓", t.get_center(), 36, GREEN.lightened(0.3))
			continue
		var s := _size_of(i)
		var unit := minf(150.0 / s.x, 46.0 / s.y)
		var mini_rect := Rect2(t.get_center() - Vector2(s) * unit / 2.0 + Vector2(0, -8), Vector2(s) * unit)
		box(mini_rect, COLORS[i], 6, CREAM, 1)
		label(ITEMS[i][0], Vector2(t.get_center().x, t.end.y - 12), 18)
	if active and not _placed.has(_picked) and inside.grow(60).has_point(mouse()):
		var rect := _target(mouse())
		var tint := GREEN.lightened(0.25) if _fits(rect) else RED
		box(Rect2(ORIGIN + Vector2(rect.position) * CELL, Vector2(rect.size) * CELL).grow(-3), Color(tint, 0.55), 12, CREAM, 3)
	label("Taxi leaves in %d" % ceili(maxf(_left, 0.0)), Vector2(345, 182), 28, RED.lightened(0.3) if _left < 20.0 else GOLD)
	meter(Rect2(170, 200, 350, 14), _left / (seconds + 30.0 * mini(fails, 3)))


func _item(i: int, r: Rect2, alpha: float) -> void:
	box(r, Color(COLORS[i], alpha), 14, Color(1, 1, 1, 0.3), 2)
	var c := r.get_center() + Vector2(0, -8)
	var s := minf(r.size.x, r.size.y) * 0.3
	var poly := func(points: Array, color: Color) -> void:
		var out := PackedVector2Array()
		for p: Vector2 in points:
			out.append(c + p * s)
		draw_colored_polygon(out, color)
	match i:
		0, 1:   # shirt and jacket
			poly.call([Vector2(-0.5, -0.8), Vector2(0.5, -0.8), Vector2(1.1, -0.3), Vector2(0.8, 0.1), Vector2(0.55, -0.1),
					Vector2(0.55, 0.9), Vector2(-0.55, 0.9), Vector2(-0.55, -0.1), Vector2(-0.8, 0.1), Vector2(-1.1, -0.3)], CREAM)
			if i == 1:
				draw_line(c + Vector2(0, -0.8) * s, c + Vector2(0, 0.9) * s, COLORS[i], 4.0)
		2:   # trousers
			poly.call([Vector2(-0.6, -0.9), Vector2(0.6, -0.9), Vector2(0.75, 0.95), Vector2(0.2, 0.95), Vector2(0, -0.2),
					Vector2(-0.2, 0.95), Vector2(-0.75, 0.95)], CREAM)
		3:   # umbrella
			poly.call([Vector2(-0.9, 0), Vector2(-0.6, -0.65), Vector2(0, -0.9), Vector2(0.6, -0.65), Vector2(0.9, 0)], CREAM)
			draw_line(c, c + Vector2(0, 0.85) * s, CREAM, 4.0)
			draw_arc(c + Vector2(-0.2, 0.85) * s, 0.2 * s, 0.0, PI, 10, CREAM, 4.0)
		4:   # slippers
			for x: float in [-0.5, 0.5]:
				ellipse(c + Vector2(x, 0) * s, Vector2(0.36, 0.85) * s, CREAM)
				draw_polyline(PackedVector2Array([c + Vector2(x - 0.3, -0.1) * s, c + Vector2(x, -0.5) * s, c + Vector2(x + 0.3, -0.1) * s]), GOLD.darkened(0.3), 4.0)
		5:   # gift
			box(Rect2(c + Vector2(-0.8, -0.55) * s, Vector2(1.6, 1.35) * s), CREAM, 4)
			draw_rect(Rect2(c + Vector2(-0.12, -0.55) * s, Vector2(0.24, 1.35) * s), GOLD)
			draw_rect(Rect2(c + Vector2(-0.8, -0.1) * s, Vector2(1.6, 0.22) * s), GOLD)
		6:   # family photo
			box(Rect2(c + Vector2(-0.95, -0.75) * s, Vector2(1.9, 1.5) * s), CREAM, 3)
			draw_rect(Rect2(c + Vector2(-0.78, -0.58) * s, Vector2(1.56, 1.16) * s), Color(0.5, 0.68, 0.82))
			for x: float in [-0.45, 0.0, 0.45]:
				draw_circle(c + Vector2(x, -0.08) * s, 0.18 * s, INK)
				draw_circle(c + Vector2(x, 0.4) * s, 0.24 * s, INK)
	label(ITEMS[i][0], Vector2(r.get_center().x, r.end.y - 14), 18, Color(CREAM, alpha))
