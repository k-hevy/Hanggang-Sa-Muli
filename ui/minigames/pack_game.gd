extends DrawnGame
## Suitcase packing: pick an item, click where its top-left corner goes.
## Click a packed item to take it out. Solved when everything is in.

const CELL := 80.0
const GRID := Vector2i(4, 3)
const ITEMS := [["Damit", Vector2i(2, 2)], ["Tsinelas", Vector2i(2, 1)], ["Pasalubong", Vector2i(1, 2)],
		["Litrato", Vector2i(1, 1)], ["Pasaporte", Vector2i(1, 1)]]
const COLORS := [Color(0.3, 0.45, 0.65), Color(0.35, 0.55, 0.35), Color(0.65, 0.3, 0.25), Color(0.6, 0.45, 0.2), Color(0.45, 0.3, 0.55)]

var _placed := {}   # item index -> Rect2i in grid cells
var _picked := 0


func _on_start() -> void:
	_placed.clear()
	_picked = 0


func _origin() -> Vector2:
	return Vector2(size.x / 2.0 - 60.0, size.y / 2.0 - CELL * GRID.y / 2.0)


func _tray(i: int) -> Rect2:
	return Rect2(_origin() + Vector2(-240, i * 58.0 - 20.0), Vector2(180, 50))


func _gui_input(event: InputEvent) -> void:
	if not clicked(event):
		return
	for i in ITEMS.size():
		if not _placed.has(i) and _tray(i).has_point(event.position):
			_picked = i
			Audio.play_sfx("ui_click")
			return
	var cell := Vector2i(((event.position - _origin()) / CELL).floor())
	for i in _placed:
		if _placed[i].has_point(cell):
			_placed.erase(i)
			_picked = i
			return
	var rect := Rect2i(cell, ITEMS[_picked][1])
	var fits: bool = not _placed.has(_picked) and Rect2i(Vector2i.ZERO, GRID).encloses(rect)
	for other in _placed.values():
		fits = fits and not rect.intersects(other)
	if not fits:
		Audio.play_sfx("minigame_miss")
		miss()
		return
	_placed[_picked] = rect
	Audio.play_sfx("cloth_fold")
	pop(event.position)
	if _placed.size() == ITEMS.size():
		Audio.play_sfx("zipper")
		finish()
	else:
		for i in ITEMS.size():
			if not _placed.has(i):
				_picked = i
				break


func _draw() -> void:
	super()
	var o := _origin()
	draw_rect(Rect2(o - Vector2(12, 12), Vector2(GRID) * CELL + Vector2(24, 24)), Color(0.4, 0.25, 0.12))
	for x in GRID.x:
		for y in GRID.y:
			draw_rect(Rect2(o + Vector2(x, y) * CELL, Vector2(CELL - 3, CELL - 3)), Color(0.2, 0.13, 0.08))
	for i in ITEMS.size():
		if _placed.has(i):
			var r: Rect2i = _placed[i]
			var shown := Rect2(o + Vector2(r.position) * CELL, Vector2(r.size) * CELL - Vector2(3, 3))
			draw_rect(shown, COLORS[i])
			_icon(i, shown.grow(-12))
			text(ITEMS[i][0], shown.end.y - 6, 16, CREAM, shown.position.x, shown.size.x)
		else:
			var t := _tray(i)
			draw_rect(t, COLORS[i])
			if i == _picked:
				draw_rect(t, CREAM, false, 4.0)
			var s: Vector2i = ITEMS[i][1]
			text("%s %dx%d" % [ITEMS[i][0], s.x, s.y], t.position.y + 32, 20, CREAM, t.position.x, t.size.x)

	draw_pop()

## A simple picture of each item, drawn inside its block.
func _icon(i: int, r: Rect2) -> void:
	var at := func(x: float, y: float) -> Vector2: return r.position + r.size * Vector2(x, y)
	var part := func(x: float, y: float, w: float, h: float, color: Color) -> void:
		draw_rect(Rect2(at.call(x, y), r.size * Vector2(w, h)), color)
	match i:
		0:   # shirt
			part.call(0.3, 0.1, 0.4, 0.75, CREAM)
			part.call(0.08, 0.1, 0.84, 0.25, CREAM)
			draw_circle(at.call(0.5, 0.1), r.size.x * 0.09, COLORS[i])
		1:   # slippers
			for x: float in [0.3, 0.7]:
				draw_circle(at.call(x, 0.25), r.size.y * 0.22, CREAM)
				part.call(x - 0.11, 0.25, 0.22, 0.45, CREAM)
				draw_line(at.call(x - 0.1, 0.45), at.call(x, 0.2), GOLD.darkened(0.4), 4.0)
				draw_line(at.call(x + 0.1, 0.45), at.call(x, 0.2), GOLD.darkened(0.4), 4.0)
		2:   # gift
			part.call(0.1, 0.25, 0.8, 0.55, CREAM)
			part.call(0.43, 0.15, 0.14, 0.65, GOLD)
			part.call(0.1, 0.45, 0.8, 0.08, GOLD)
		3:   # photo
			part.call(0.05, 0.0, 0.9, 0.7, CREAM)
			part.call(0.15, 0.08, 0.7, 0.54, Color(0.45, 0.65, 0.8))
			draw_circle(at.call(0.5, 0.35), r.size.y * 0.14, COLORS[i])
		4:   # passport
			part.call(0.2, 0.0, 0.6, 0.72, Color(0.35, 0.1, 0.12))
			draw_circle(at.call(0.5, 0.32), r.size.y * 0.16, GOLD)
