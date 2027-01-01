extends DrawnGame
## Lolo's parol. Ten bulbs around the star; each click also flips both neighbours.
## Light them all within the move limit, then plug it in. A retry keeps the same
## puzzle so you can learn it. After two failures the right bulbs start to twinkle.

@export var scrambled := 4     ## how many clicks the puzzle needs
@export var spare_moves := 4

const BULBS := 10
const CENTER := Vector2(640, 355)
const PLUG := Vector2(960, 490)

var _on: Array[bool] = []
var _solution: Array[int] = []   # bulbs still needed to solve it
var _puzzle: Array[int] = []
var _moves := 0
var _wired := false              # all lit, waiting for the plug


func _ready() -> void:
	super()
	helper = "ate"
	how_to = ["Click a bulb: it flips, and so do its two neighbours.", "Light all ten before your moves run out.", "Then plug the parol in."]
	cheers = ["Ate: Ooh, that helped.", "Ate: He'd be proud.", "Me: Like this, Lo?"]
	max_misses = 0


func start() -> void:
	if _puzzle.is_empty():   # leaving and coming back keeps the same puzzle
		var pool := range(BULBS)
		pool.shuffle()
		_puzzle.assign(pool.slice(0, scrambled))
	super()


func _on_start() -> void:
	help = "A bulb also flips its two neighbours. Light all ten"
	_on.resize(BULBS)
	_on.fill(true)
	_solution.clear()
	_moves = 0
	_wired = false
	for i in _puzzle:
		_flip(i)


func _flip(i: int) -> void:
	for j in [i - 1, i, i + 1]:
		var k := posmod(j, BULBS)
		_on[k] = not _on[k]
	if _solution.has(i):
		_solution.erase(i)
	else:
		_solution.append(i)


## Even numbers are the star's tips, odd numbers the inner corners.
func _spot(i: int) -> Vector2:
	return CENTER + Vector2.from_angle(TAU * i / BULBS - PI / 2.0) * (190.0 if i % 2 == 0 else 96.0)


func press(at: Vector2) -> void:
	if _wired:
		if at.distance_to(PLUG) < 70.0:
			Audio.play_sfx("plug_in")
			_wired = false
			help = ""
			for i in BULBS:
				pop(_spot(i))
			finish()
		return
	for i in BULBS:
		if at.distance_to(_spot(i)) > 32.0:
			continue
		_flip(i)
		# brighter when more bulbs are lit, so you can hear yourself getting closer
		Audio.play_sfx("bulb_on" if _on[i] else "bulb_off", 0.0, 0.85 + 0.035 * _on.count(true))
		_moves += 1
		pop(_spot(i))
		if not _on.has(false):
			_wired = true
			Audio.play_sfx("parol_lit")
			help = "Now plug it in"
			say_step()
		elif _moves >= scrambled + spare_moves:
			_shake = 1.0
			_flash = 1.0
			Audio.play_sfx("minigame_miss")
			fail()
		elif _moves % 2 == 0:
			say_step()
		return


func tick(_delta: float) -> void:
	var under := -1
	for i in BULBS:
		if not _wired and mouse().distance_to(_spot(i)) <= 32.0:
			under = i
	hover(under)


func paint() -> void:
	var lit := _on.count(true)
	var glow := float(lit) / BULBS
	draw_circle(CENTER, 215.0, Color(GOLD, 0.04 + 0.06 * glow))
	draw_circle(CENTER, 140.0, Color(GOLD, 0.05 + 0.08 * glow))
	# paper panels, bamboo frame and tassels
	for i in BULBS:
		var paper: Color = RED if i % 2 == 0 else GOLD
		draw_colored_polygon(PackedVector2Array([CENTER, _spot(i), _spot((i + 1) % BULBS)]), paper.darkened(0.55 - 0.35 * glow))
	for i in BULBS:
		draw_line(_spot(i), _spot((i + 1) % BULBS), Color(0.85, 0.65, 0.35), 9.0, true)
		draw_line(CENTER, _spot(i), Color(0.85, 0.65, 0.35, 0.5), 3.0, true)
	draw_circle(CENTER, 46.0, Color(0.85, 0.65, 0.35))
	star(CENTER, 40.0, CREAM.lerp(GOLD, 0.5 + 0.5 * sin(clock * 2.0)))
	for i: int in [4, 6]:
		var top := _spot(i) + Vector2(0, 30)
		var sway := sin(clock * 1.6 + i) * 9.0
		for j in 7:
			draw_line(top, top + Vector2((j - 3) * 6.0 + sway, 62), [RED, GOLD, GREEN][j % 3], 4.0, true)
	for i in BULBS:
		var at := _spot(i)
		var hovering := active and not _wired and at.distance_to(mouse()) < 32.0
		if _on[i]:
			draw_circle(at, 40.0 + sin(clock * 4.0 + i) * 3.0, Color(GOLD, 0.28))
		draw_circle(at, 27.0 if hovering else 24.0, INK)
		draw_circle(at, 21.0 if hovering else 18.0, Color(1.0, 0.92, 0.6) if _on[i] else Color(0.27, 0.23, 0.24))
		draw_circle(at + Vector2(-6, -6), 5.0, Color(1, 1, 1, 0.7 if _on[i] else 0.15))
		if fails >= 2 and _solution.has(i) and not _wired:
			star(at, 14.0, Color(1, 1, 1, 0.5 + 0.5 * sin(clock * 6.0)), clock * 2.0)
	# the cord and plug
	var cord := PackedVector2Array([_spot(2), Vector2(880, 430), Vector2(900, 505), PLUG + Vector2(-20, 0)])
	draw_polyline(cord, Color(0.08, 0.08, 0.08), 7.0, true)
	if _wired:
		draw_circle(PLUG, 62.0 + sin(clock * 5.0) * 8.0, Color(GOLD, 0.3))
	box(Rect2(PLUG - Vector2(24, 26), Vector2(50, 52)), CREAM.darkened(0.15), 10, INK, 3)
	for y: float in [-14.0, 8.0]:
		draw_rect(Rect2(PLUG + Vector2(26, y), Vector2(24, 7)), GOLD)
	label("Moves left: %d" % maxi(scrambled + spare_moves - _moves, 0), Vector2(270, 250), 34, GOLD)
	label("Lit: %d / %d" % [lit, BULBS], Vector2(270, 300), 28)
