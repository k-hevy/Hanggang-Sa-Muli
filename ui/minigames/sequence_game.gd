class_name SequenceGame
extends DrawnGame
## Noche Buena. Nanay calls ingredients one at a time; put them in the pot in the
## same order, from memory, before the pot boils over. Three rounds, each longer,
## and the cards move every time. Finish by stirring with the mouse.

signal step_succeeded(step: int, total: int)

@export var speaker := "Nanay"
@export var hit_sound := "spoon_stir"
@export var rounds: PackedInt32Array = [3, 4, 5]   ## ingredients per round
@export var call_seconds := 0.75                   ## how long each call is shown
@export var seconds_per_item := 1.8                ## time to answer
@export var stirs_needed := 4

const ITEMS := ["Onion", "Garlic", "Chicken", "Tomato", "Potato", "Chili", "Soy sauce", "Vinegar"]
const POT := Vector2(640, 300)

enum Phase { LISTEN, PICK, STIR }

var _phase := Phase.LISTEN
var _round := 0
var _order: Array[int] = []
var _cards: Array[int] = []
var _step := 0
var _timer := 0.0
var _limit := 1.0
var _stirred := 0.0
var _last_angle := 0.0
var _splash := 0.0
var _called := -1   # last ingredient Nanay has said out loud


func _ready() -> void:
	super()
	helper = "nanay"
	how_to = ["Nanay calls out ingredients. Remember the order.", "Click them in that order before the pot boils over.", "Three rounds, then stir by circling the mouse."]
	cheers = ["Nanay: Mmm, smells good!", "Nanay: Good memory!", "Nanay: Yes, that one!"]
	oops = ["Nanay: Not that one, anak!", "Nanay: Ay! Listen again.", "Me: Focus. Focus."]


func _on_start() -> void:
	help = "Listen to Nanay, then click the ingredients in the same order"
	_round = 0
	_stirred = 0.0
	_new_round()


func _new_round() -> void:
	var pool := range(ITEMS.size())
	pool.shuffle()
	_order.assign(pool.slice(0, rounds[_round]))
	_listen()


func _listen() -> void:
	_phase = Phase.LISTEN
	_step = 0
	_called = -1
	_timer = -0.6   # a short breath before the first call
	_cards.assign(range(ITEMS.size()))
	_cards.shuffle()


func _card(i: int) -> Rect2:
	return Rect2(160.0 + i * 121.0, 444, 112, 124)


func press(at: Vector2) -> void:
	if _phase != Phase.PICK:
		return
	for i in _cards.size():
		if not _card(i).has_point(at):
			continue
		if _cards[i] == _order[_step]:
			_step += 1
			_splash = 1.0
			pop(POT + Vector2(0, -40))
			Audio.play_sfx("minigame_hit", -6.0, 1.0 + _step * 0.08)   # climbs as you go
			Audio.play_varied("pot_plop", 0.0, 0.12)
			cheer()
			step_succeeded.emit(_step, _order.size())
			if _step == _order.size():
				_next_round()
		else:
			_slip()
		return


func _next_round() -> void:
	say_step()
	Audio.play_sfx("ornament_hang")
	_round += 1
	if _round < rounds.size():
		_new_round()
	else:
		_phase = Phase.STIR
		_last_angle = (mouse() - POT).angle()
		help = "Move the mouse in circles around the pot"


func _slip() -> void:
	miss()
	if _phase == Phase.PICK:   # still on this round: call it again, new order
		_new_round()


func tick(delta: float) -> void:
	_splash = maxf(_splash - delta * 2.0, 0.0)
	_timer += delta
	match _phase:
		Phase.LISTEN:
			var calling := floori(_timer / (call_seconds + 0.15 * mini(fails, 3))) if _timer >= 0.0 else -1
			if calling != _called and calling >= 0 and calling < _order.size():
				_called = calling
				Audio.play_sfx("ing_call", 0.0, 0.85 + _order[calling] * 0.06)   # one note per ingredient
				Audio.chatter("%s: %s" % [speaker, ITEMS[_order[calling]]])
			if _timer >= _order.size() * (call_seconds + 0.15 * mini(fails, 3)):
				_phase = Phase.PICK
				_limit = _order.size() * seconds_per_item + mini(fails, 3) * 2.0
				_timer = 0.0
		Phase.PICK:
			var under := -1
			for i in _cards.size():
				if _card(i).has_point(mouse()):
					under = i
			hover(under)
			if _timer >= _limit:
				Audio.play_sfx("boil_over")
				_caption("Nanay: It's boiling over!")
				_slip()
		Phase.STIR:
			help = "Move the mouse in circles around the pot"
			var from := mouse() - POT
			if from.length() > 60.0 and from.length() < 330.0:
				var turned := angle_difference(_last_angle, from.angle())
				if turned > 0.0 and turned < 1.2:   # one direction, no jumping across
					if int((_stirred + turned) / (PI / 2.0)) > int(_stirred / (PI / 2.0)):
						Audio.play_varied("stir_swirl", -3.0, 0.12)   # every quarter turn
					var before := int(_stirred / TAU)
					_stirred += turned
					if int(_stirred / TAU) > before:
						Audio.play_sfx("spoon_stir", -4.0)
						pop(POT + Vector2(0, -40))
				_last_angle = from.angle()
			if _stirred >= TAU * stirs_needed:
				help = ""
				finish()


func paint() -> void:
	_paint_stove()
	_paint_pot()
	if _phase == Phase.LISTEN:
		var i := int(maxf(_timer, 0.0) / (call_seconds + 0.15 * mini(fails, 3)))
		box(Rect2(170, 200, 250, 190), CREAM, 28, GOLD, 4)
		draw_colored_polygon(PackedVector2Array([Vector2(418, 300), Vector2(470, 330), Vector2(418, 340)]), CREAM)
		label(speaker + ":", Vector2(295, 228), 24, INK)
		if _timer >= 0.0 and i < _order.size():
			_icon(_order[i], Vector2(295, 298), 1.15)
			label(ITEMS[_order[i]] + "!", Vector2(295, 364), 28, INK)
		else:
			label("Listen...", Vector2(295, 300), 28, INK)
	elif _phase == Phase.PICK:
		label("Your turn!", Vector2(300, 250), 40, GOLD)
		for i in _order.size():
			var at := Vector2(300 + (i - (_order.size() - 1) / 2.0) * 52.0, 310)
			draw_circle(at, 21.0, Color(0, 0, 0, 0.55))
			if i < _step:
				_icon(_order[i], at, 0.42)
			else:
				label("?", at, 24, CREAM)
		meter(Rect2(440, 410, 400, 16), 1.0 - _timer / _limit)
	else:
		label("Stir!", Vector2(300, 260), 52, GOLD)
		label("%d / %d" % [int(_stirred / TAU), stirs_needed], Vector2(300, 320), 32)
		meter(Rect2(440, 410, 400, 16), _stirred / (TAU * stirs_needed))
	label("Round %d / %d" % [mini(_round + 1, rounds.size()), rounds.size()], Vector2(960, 260), 28, GOLD)
	for i in _cards.size():
		var r := _card(i)
		var open := _phase == Phase.PICK
		if open and r.has_point(mouse()):
			r.position.y -= 10
		box(Rect2(r.position + Vector2(0, 7), r.size), Color(0, 0, 0, 0.4), 16)
		box(r, CREAM if open else CREAM.darkened(0.5), 16, GOLD, 3)
		if _phase != Phase.STIR:
			_icon(_cards[i], r.get_center() + Vector2(0, -14), 0.85)
			label(ITEMS[_cards[i]], Vector2(r.get_center().x, r.end.y - 20), 20, INK)


func _paint_stove() -> void:
	box(Rect2(470, 372, 340, 30), Color(0.2, 0.2, 0.22), 8, Color(0.45, 0.45, 0.48), 2)
	for i in 9:
		var x := 545.0 + i * 24.0
		var h := 22.0 + sin(clock * 13.0 + i * 1.7) * 7.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 11, 374), Vector2(x, 374 - h), Vector2(x + 11, 374)]), Color(0.35, 0.6, 1.0, 0.85))


func _paint_pot() -> void:
	var pot := Color(0.55, 0.57, 0.62)
	for side: float in [-1.0, 1.0]:
		draw_arc(POT + Vector2(side * 132, 0), 26.0, 0.0, TAU, 24, pot.darkened(0.3), 10.0, true)
	draw_colored_polygon(PackedVector2Array([POT + Vector2(-132, -36), POT + Vector2(132, -36), POT + Vector2(112, 58),
			POT + Vector2(70, 72), POT + Vector2(-70, 72), POT + Vector2(-112, 58)]), pot)
	draw_colored_polygon(PackedVector2Array([POT + Vector2(-112, -30), POT + Vector2(-82, -30), POT + Vector2(-70, 66), POT + Vector2(-96, 56)]), Color(1, 1, 1, 0.2))
	ellipse(POT + Vector2(0, -36), Vector2(136, 30), pot.lightened(0.25))
	ellipse(POT + Vector2(0, -36), Vector2(122, 23), Color(0.62, 0.26, 0.08).lightened(0.15 * _splash))
	for i in 7:
		var t := fposmod(clock * 0.9 + i * 0.37, 1.0)
		var at := POT + Vector2(sin(i * 2.4) * 92.0, -36 + cos(i * 3.1) * 12.0)
		draw_arc(at, 3.0 + 7.0 * t, 0.0, TAU, 16, Color(GOLD, 1.0 - t), 2.0, true)
	for i in 3:
		var steam := PackedVector2Array()
		for j in 12:
			steam.append(POT + Vector2((i - 1) * 55.0 + sin(j * 0.7 + clock * 2.5 + i) * 11.0, -62 - j * 9.0))
		draw_polyline(steam, Color(1, 1, 1, 0.14), 9.0, true)
	if _phase == Phase.STIR:
		var tip := POT + Vector2(cos(_last_angle) * 90.0, -36 + sin(_last_angle) * 16.0)
		draw_line(tip, tip + Vector2(46, -105), Color(0.75, 0.52, 0.27), 15.0, true)
		ellipse(tip, Vector2(20, 11), Color(0.75, 0.52, 0.27))


func _icon(item: int, at: Vector2, s: float) -> void:
	var dot := func(x: float, y: float, r: float, c: Color) -> void: draw_circle(at + Vector2(x, y) * s, r * s, c)
	var oval := func(x: float, y: float, w: float, h: float, c: Color) -> void: ellipse(at + Vector2(x, y) * s, Vector2(w, h) * s, c)
	var line := func(x1: float, y1: float, x2: float, y2: float, c: Color, w: float) -> void:
		draw_line(at + Vector2(x1, y1) * s, at + Vector2(x2, y2) * s, c, w * s, true)
	match item:
		0:   # red onion
			dot.call(0, 6, 27, Color(0.6, 0.2, 0.45))
			line.call(0, -18, -8, -36, GREEN, 6)
			line.call(0, -18, 9, -34, GREEN, 6)
			draw_arc(at + Vector2(0, 6) * s, 17 * s, PI * 0.7, PI * 1.3, 12, Color(1, 1, 1, 0.5), 3 * s, true)
		1:   # garlic
			dot.call(-12, 10, 17, Color(0.93, 0.9, 0.84))
			dot.call(12, 10, 17, Color(0.93, 0.9, 0.84))
			dot.call(0, 6, 21, Color(0.98, 0.96, 0.9))
			line.call(0, -12, 2, -32, Color(0.75, 0.65, 0.45), 7)
		2:   # drumstick
			line.call(8, -6, 26, -26, Color(0.96, 0.92, 0.84), 11)
			dot.call(29, -23, 8, Color(0.96, 0.92, 0.84))
			dot.call(23, -30, 8, Color(0.96, 0.92, 0.84))
			oval.call(-9, 9, 27, 23, Color(0.75, 0.42, 0.16))
			oval.call(-16, 3, 9, 6, Color(0.92, 0.65, 0.32))
		3:   # tomato
			dot.call(0, 6, 27, RED)
			dot.call(-10, -3, 6, Color(1, 1, 1, 0.45))
			star(at + Vector2(0, -20) * s, 16 * s, GREEN)
		4:   # potato
			oval.call(0, 4, 32, 23, Color(0.78, 0.6, 0.32))
			dot.call(-12, -2, 3, Color(0.45, 0.3, 0.15))
			dot.call(10, 10, 3, Color(0.45, 0.3, 0.15))
			dot.call(14, -6, 2.5, Color(0.45, 0.3, 0.15))
		5:   # chili
			draw_polyline(PackedVector2Array([at + Vector2(-26, 24) * s, at + Vector2(-4, 16) * s, at + Vector2(14, 0) * s, at + Vector2(20, -18) * s]), Color(0.3, 0.65, 0.2), 15 * s, true)
			line.call(20, -18, 28, -32, Color(0.5, 0.35, 0.15), 6)
		6, 7:   # soy sauce and vinegar bottles
			var body := Color(0.2, 0.09, 0.05) if item == 6 else Color(0.85, 0.92, 0.9, 0.9)
			box(Rect2(at + Vector2(-17, -12) * s, Vector2(34, 46) * s), body, int(9 * s), INK, 2)
			box(Rect2(at + Vector2(-8, -28) * s, Vector2(16, 18) * s), body, int(3 * s), INK, 2)
			box(Rect2(at + Vector2(-9, -36) * s, Vector2(18, 9) * s), RED if item == 6 else GREEN, int(3 * s))
			box(Rect2(at + Vector2(-14, 2) * s, Vector2(28, 18) * s), GOLD if item == 6 else CREAM, int(3 * s))
