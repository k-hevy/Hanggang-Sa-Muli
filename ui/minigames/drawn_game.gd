class_name DrawnGame
extends Minigame
## Base for the illustrated minigames. Everything is laid out on a 1280x720 canvas
## that is scaled to fit the window. A child game only needs to override:
##   _on_start()   reset the round
##   paint()       draw the game
##   press(at)     left click
## and may use `tick(delta)` for timers.

const CANVAS := Vector2(1280, 720)
const BOARD := Rect2(110, 112, 1060, 520)
const GOLD := Color(1.0, 0.76, 0.34)
const CREAM := Color(1.0, 0.95, 0.83)
const INK := Color(0.24, 0.13, 0.07)
const RED := Color(0.76, 0.18, 0.15)
const GREEN := Color(0.22, 0.5, 0.27)
const WOOD := Color(0.36, 0.19, 0.09)
const LEAVE := Rect2(22, 22, 190, 54)   ## the "leave" button, top left

@export var title := ""
@export var help := ""
@export var helper := ""                      ## whose photo cheers you on (assets/portraits)
@export var how_to: PackedStringArray = []    ## shown before the clock starts
@export var cheers: PackedStringArray = ["Nice!", "That's it!", "Keep going!"]
@export var oops: PackedStringArray = ["Careful!", "Oh no, not that.", "Breathe. Try again."]

var clock := 0.0        ## seconds since the game appeared
var fails := 0          ## full restarts; games get a little kinder after two

var _sparks: Array[Dictionary] = []
var _shake := 0.0
var _flash := 0.0
var _fade := 0.0
var _say := ""
var _say_left := 0.0
var _boxes := {}
var _begun := false     # false while the how-to card or the countdown is up
var _count := -1.0      # countdown seconds left
var _done_for := -1.0   # seconds since winning
var _face: Texture2D


func _ready() -> void:
	super()
	needs_cursor = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func start() -> void:
	clock = 0.0
	_fade = 0.0
	_say = ""
	_sparks.clear()
	_begun = how_to.is_empty()
	_count = -1.0
	_done_for = -1.0
	_face = load("res://assets/portraits/%s.jpg" % helper) if helper != "" else null
	super()


## Winning gets a moment of its own before the screen closes.
func finish() -> void:
	active = false
	_done_for = 0.0
	Audio.play_sfx("minigame_solved")
	for i in 7:
		pop(Vector2(randf_range(250, 1030), randf_range(180, 450)), [GOLD, RED, GREEN, CREAM][i % 4])
	var stars := create_tween()   # one chime per star on the win screen, climbing
	for i in 3 - mini(_misses + fails, 2):
		stars.tween_interval(0.18)
		stars.tween_callback(Audio.play_sfx.bind("win_star", -3.0, 1.0 + i * 0.19))
	await get_tree().create_timer(1.8).timeout
	super()


# --- feedback ---------------------------------------------------------------

func pop(at: Vector2, color := GOLD) -> void:
	for i in 18:
		var speed := randf_range(120.0, 360.0)
		_sparks.append({"at": at, "v": Vector2.from_angle(randf() * TAU) * speed, "life": 1.0, "color": color})


func miss() -> void:
	_shake = 1.0
	_flash = 1.0
	Audio.play_sfx("minigame_miss")
	_react(oops)
	super()


func _react(pool: PackedStringArray) -> void:
	if not pool.is_empty():
		_caption(pool[randi() % pool.size()])


## A child game calls this on a good move that has no scripted line.
func cheer() -> void:
	if _say_left <= 0.0:
		_react(cheers)


func fail() -> void:
	fails += 1
	super()


## Minigame calls this for spoken lines; we draw them ourselves.
func _caption(words: String) -> void:
	_say = words
	_say_left = 3.0
	Audio.chatter(words)


# --- loop and input ----------------------------------------------------------

func _process(delta: float) -> void:
	if not visible:
		return
	clock += delta
	_fade = minf(_fade + delta * 4.0, 1.0)
	_shake = maxf(_shake - delta * 4.0, 0.0)
	_flash = maxf(_flash - delta * 2.5, 0.0)
	_say_left -= delta
	for s in _sparks:
		s.life -= delta * 1.6
		s.v.y += 420.0 * delta
		s.at += s.v * delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s.life > 0.0)
	if _done_for >= 0.0:
		_done_for += delta
	if _count > 0.0:
		var before := ceili(_count / 0.8)   # the number on screen
		_count -= delta
		if _count <= 0.0:
			_begun = true
			Audio.play_sfx("count_go")
		elif ceili(_count / 0.8) != before:
			Audio.play_sfx("count_tick")
	if active and _begun:
		tick(delta)
	queue_redraw()


func tick(_delta: float) -> void:
	pass


var _hovered := -1

## Call every frame with the thing under the mouse (-1 = nothing). Brushes once per new thing.
func hover(id: int) -> void:
	if id != _hovered and id >= 0:
		Audio.play_varied("card_hover", 0.0, 0.15)
	_hovered = id


func press(_at: Vector2) -> void:
	pass


func paint() -> void:
	pass


func _fit() -> Transform2D:
	var s := minf(size.x / CANVAS.x, size.y / CANVAS.y)
	return Transform2D(0.0, Vector2(s, s), 0.0, (size - CANVAS * s) / 2.0)


func mouse() -> Vector2:
	return _fit().affine_inverse() * get_local_mouse_position()


func _gui_input(event: InputEvent) -> void:
	if active and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if LEAVE.has_point(_fit().affine_inverse() * event.position):
			leave()
		elif _begun:
			press(_fit().affine_inverse() * event.position)
		elif _count < 0.0:
			_count = 2.4
			Audio.play_sfx("count_tick")


# --- drawing -----------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.05, 0.88 * _fade))
	var shake := Vector2(sin(clock * 70.0), cos(clock * 55.0)) * 10.0 * _shake
	var view := _fit()
	view.origin += shake
	draw_set_transform_matrix(view)
	_paint_bokeh()
	box(Rect2(BOARD.position + Vector2(0, 14), BOARD.size), Color(0, 0, 0, 0.45), 30)
	box(BOARD, WOOD, 30, GOLD.darkened(0.25), 5)
	for i in 9:
		var y := BOARD.position.y + 40.0 + i * 55.0
		draw_line(Vector2(BOARD.position.x + 18, y), Vector2(BOARD.end.x - 18, y + 6), Color(0, 0, 0, 0.13), 3.0)
	box(BOARD.grow(-16), Color(0.14, 0.08, 0.07, 0.72), 20)
	paint()
	_paint_header()
	_paint_footer()
	if not _begun:
		_paint_intro()
	if active:
		_paint_leave()
	if _done_for >= 0.0:
		_paint_win()
	for s in _sparks:
		star(s.at, 4.0 + 7.0 * s.life, Color(s.color, s.life), s.life * 6.0)
	if _flash > 0.0:
		draw_rect(Rect2(-CANVAS, CANVAS * 3.0), Color(RED, 0.22 * _flash))


func _paint_leave() -> void:
	var over := LEAVE.has_point(mouse())
	var r := LEAVE.grow(3.0 if over else 0.0)
	box(r, RED if over else Color(0.13, 0.08, 0.06, 0.92), 18, GOLD, 3)
	var key := Rect2(r.position + Vector2(10, 10), Vector2(52, r.size.y - 20))
	box(key, CREAM, 8)
	label("Esc", key.get_center(), 20, INK)
	label("Leave", Vector2(r.position.x + 124, r.get_center().y), 26, CREAM)


func _paint_bokeh() -> void:
	for i in 26:
		var x := fposmod(i * 197.0 + sin(clock * 0.3 + i) * 30.0, CANVAS.x)
		var y := fposmod(i * 131.0 - clock * (8.0 + i % 5 * 4.0), CANVAS.y)
		var tint: Color = [GOLD, RED, GREEN][i % 3]
		draw_circle(Vector2(x, y), 8.0 + i % 4 * 7.0, Color(tint, 0.09))


func _paint_header() -> void:
	# a string of Christmas bulbs along the top of the board
	var wire := PackedVector2Array()
	for i in 49:
		var t := i / 48.0
		wire.append(Vector2(lerpf(BOARD.position.x, BOARD.end.x, t), BOARD.position.y + 6.0 + absf(sin(t * PI * 6.0)) * 16.0))
	draw_polyline(wire, Color(0.1, 0.2, 0.1), 3.0, true)
	for i in range(2, 47, 4):
		var tint: Color = [GOLD, RED, Color(0.35, 0.75, 0.45), Color(0.4, 0.6, 0.95)][(i / 4) % 4]
		var glow := 0.5 + 0.5 * sin(clock * 3.0 + i)
		draw_circle(wire[i] + Vector2(0, 8), 14.0, Color(tint, 0.12 + 0.18 * glow))
		draw_circle(wire[i] + Vector2(0, 8), 6.0, tint.lerp(Color.WHITE, glow * 0.4))
	# title ribbon
	var ribbon := Rect2(330, 62, 620, 66)
	for side: float in [-1.0, 1.0]:
		var x := 640.0 + side * 300.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 78), Vector2(x + side * 70, 78), Vector2(x + side * 48, 108),
				Vector2(x + side * 70, 140), Vector2(x, 140)]), RED.darkened(0.35))
	box(ribbon, RED, 12, GOLD, 4)
	label(title, ribbon.get_center(), 36, CREAM)
	# mistakes left, shown as candles
	if max_misses > 0:
		for i in max_misses:
			var at := Vector2(1035.0 + i * 36.0, 190.0)
			box(Rect2(at.x - 7, at.y, 14, 34), CREAM.darkened(0.1), 4)
			if i < max_misses - _misses:
				var flick := sin(clock * 11.0 + i * 2.0) * 2.0
				draw_circle(at + Vector2(0, -10), 13.0, Color(GOLD, 0.25))
				draw_colored_polygon(PackedVector2Array([at + Vector2(-6, -6), at + Vector2(flick, -24), at + Vector2(6, -6), at + Vector2(0, -1)]), GOLD)


func _paint_footer() -> void:
	var chip := Rect2(240, 644, 800, 44)
	box(chip, Color(0, 0, 0, 0.55), 22, Color(GOLD, 0.35), 2)
	label(help, chip.get_center(), 22, CREAM)
	var talking := _say_left > 0.0 and _say != ""
	if _face:
		var bob := absf(sin(clock * 9.0)) * 6.0 if talking else 0.0
		var frame := Rect2(22, 560 - bob, 112, 140)
		box(frame.grow(7), WOOD, 10, GOLD, 3)
		draw_texture_rect(_face, frame, false)
	if talking:
		var alpha := clampf(_say_left, 0.0, 1.0)
		box(Rect2(160, 586, 960, 46), Color(CREAM, 0.96 * alpha), 23)
		if _face:
			draw_colored_polygon(PackedVector2Array([Vector2(166, 596), Vector2(143, 612), Vector2(166, 622)]), Color(CREAM, 0.96 * alpha))
		label(_say, Vector2(640, 609), 24, Color(INK, alpha))


func _paint_intro() -> void:
	draw_rect(Rect2(126, 140, 1028, 476), Color(0.05, 0.03, 0.03, 0.88 if _count < 0.0 else 0.45))
	if _count >= 0.0:
		var n := ceili(_count / 0.8)
		var beat := fposmod(_count, 0.8) / 0.8
		draw_circle(Vector2(640, 370), 90.0 + 30.0 * beat, Color(GOLD, 0.25))
		label(str(maxi(n, 1)), Vector2(640, 370), int(90 + 50 * beat), CREAM)
		return
	label("How to play", Vector2(640, 215), 44, GOLD)
	for k in how_to.size():
		var y := 300.0 + k * 62.0
		star(Vector2(300, y), 14.0, GOLD, clock)
		label(how_to[k], Vector2(660, y), 28, CREAM)
	var button := Rect2(490, 510, 300, 66)
	box(button.grow(sin(clock * 4.0) * 3.0), RED, 30, GOLD, 4)
	label("Click to start", button.get_center(), 32)


func _paint_win() -> void:
	var t := clampf(_done_for * 3.0, 0.0, 1.0)
	draw_rect(Rect2(126, 140, 1028, 476), Color(0.05, 0.03, 0.03, 0.6 * t))
	var grow := 1.0 + sin(t * PI) * 0.25
	for k in 3:
		var earned := k < 3 - mini(_misses + fails, 2)
		star(Vector2(500 + k * 140, 300 - (30 if k == 1 else 0)), 62.0 * t * grow, GOLD if earned else Color(0.3, 0.24, 0.2), sin(clock * 2.0 + k) * 0.15)
	label("Perfect!" if _misses + fails == 0 else "Well done!", Vector2(640, 430), int(maxf(70.0 * t * grow, 1.0)), CREAM)


## Rounded rectangle with an optional border. StyleBoxes are cached.
func box(r: Rect2, color: Color, radius := 12, border := Color(0, 0, 0, 0), width := 0) -> void:
	var key := [color, radius, border, width]
	if not _boxes.has(key):
		if _boxes.size() > 300:   # fading colours make new keys; don't let the cache grow
			_boxes.clear()
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(radius)
		style.border_color = border
		style.set_border_width_all(width)
		_boxes[key] = style
	draw_style_box(_boxes[key], r)


func label(words: String, center: Vector2, font_size: int, color := CREAM) -> void:
	var font := get_theme_default_font()
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := center + Vector2(-width / 2.0, (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0)
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func star(at: Vector2, r: float, color: Color, turn := 0.0) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(turn + TAU * i / 10.0 - PI / 2.0) * (r if i % 2 == 0 else r * 0.45))
	if r > 1.0:
		draw_colored_polygon(points, color)


func ellipse(at: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 32:
		points.append(at + Vector2.from_angle(TAU * i / 32.0) * radii)
	draw_colored_polygon(points, color)


func meter(r: Rect2, fraction: float) -> void:
	box(r, Color(0, 0, 0, 0.6), int(r.size.y / 2.0))
	if fraction > 0.02:
		var color := RED.lerp(GOLD, clampf(fraction * 2.0, 0.0, 1.0))
		box(Rect2(r.position, Vector2(maxf(r.size.x * fraction, r.size.y), r.size.y)), color, int(r.size.y / 2.0))
