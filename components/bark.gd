extends Label3D
## A short line floating over someone's head when the player walks up.
## Added by flashback.gd; edit LINES to change what people say.

const LINES := {
	"level_1": {
		"Tatay": ["Anak! Taste-tester reporting?", "Who moved my microphone?", "Big boy now, ha?"],
		"Nanay": ["There you are!", "Wash those hands first.", "Don't touch the ham yet!", "Stay close, the pot's hot."],
		"Lolo": ["Apo! Come sing with me!", "Did I hit that note? I did.", "Your Lolo was famous once. In this sala."],
		"Ate": ["You can't catch me!", "Stop copying me!", "Nanay, look at your favourite."],
		"Bunso": ["Wait for me!", "Up! Carry me!", "I want the star one."],
	},
	"level_2": {
		"Lolo": ["*cough* I'm fine. Stop staring.", "You've grown again.", "Sit. Keep an old man company."],
		"Tatay": ["Don't peek at yours.", "Tape, anak? Where's the tape?", "You're quiet today."],
		"Nanay": ["We'll make do this year.", "Have you eaten?", "Where did I put that paper..."],
		"Ate": ["Don't ask Nanay for toys.", "I can share mine."],
		"Bunso": ["Is that one for me?", "Just one gift?"],
	},
	"level_3": {
		"Nanay": ["Did we pack the vitamins?", "Don't look at me like that.", "I'll call every Sunday.", "Come here a second."],
		"Tatay": ["I'm fine. Just dust in my eye.", "Go to your Nanay."],
		"Lolo": ["My apo...", "Is she gone already?"],
		"Bunso": ["I'm fine.", "Two years isn't that long... right?"],
	},
	"level_4": {
		"Ate": ["You okay?", "I keep expecting him to start singing.", "My bus is on the second."],
		"Bunso": ["Dorm rules say no rice cooker.", "He never finished teaching me that song.", "You'll call, right?"],
	},
}

const NEAR := 2.6
const WAIT := 9.0   # seconds before the same person speaks again

var lines: Array = []
var _next := 0
var _quiet := 1.5
var _shown := 0.0


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = false
	pixel_size = 0.0022
	font_size = 56
	outline_size = 16
	modulate = Color(1.0, 0.93, 0.78)
	width = 620.0
	autowrap_mode = TextServer.AUTOWRAP_WORD
	visible = false
	top_level = true   # keeps its size even if the character is scaled


func _process(delta: float) -> void:
	_quiet -= delta
	_shown -= delta
	var player := Player.current
	var person := get_parent() as Node3D
	if player == null or person == null:
		return
	var height := 1.95 * person.global_basis.get_scale().y
	global_position = person.global_position + Vector3.UP * height
	var away := player.global_position - person.global_position
	away.y = 0.0
	if _shown <= 0.0:
		visible = false
	if not player.can_move:   # never talk over a dialogue or a minigame
		visible = false
		return
	if _quiet <= 0.0 and away.length() < NEAR and person.is_visible_in_tree():
		text = lines[_next % lines.size()]
		_next += 1
		visible = true
		_shown = 3.0
		_quiet = WAIT
