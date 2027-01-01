extends Node
## Autoload "Audio". Layered ambient + crossfades + one-shot SFX.
## Fill the three players' streams and the sfx dictionary in the inspector.

const SILENT := -80.0

## What each part of the story sounds like. 0 = the present day, 1-4 = the memories.
##   music   its own track          bed     the background that never stops
##   room    one extra close sound  now_and_then  things heard at random moments
const SCENES: Array[Dictionary] = [
	{"music": "music_present", "music_db": -12.0, "bed": "amb_present", "bed_db": -6.0, "room": "night_crickets", "room_db": -24.0,
			"now_and_then": ["far_dog", "far_tricycle", "far_firecracker", "house_creak"]},
	{"music": "music_l1", "music_db": -12.0, "bed": "amb_l1", "bed_db": -8.0, "room": "pot_bubbling", "room_db": -18.0,
			"now_and_then": ["far_dishes", "far_firecracker", "far_tricycle"]},
	{"music": "music_l2", "music_db": -12.0, "bed": "amb_l2", "bed_db": -8.0, "room": "radio_tune", "room_db": -28.0,
			"now_and_then": ["far_dog", "far_dishes", "house_creak"]},
	{"music": "music_l3", "music_db": -10.0, "bed": "amb_l3", "bed_db": -8.0, "room": "",
			"now_and_then": ["house_creak", "far_tricycle"]},
	{"music": "music_l4", "music_db": -9.0, "bed": "amb_l4", "bed_db": -8.0, "room": "candle_flame", "room_db": -20.0,
			"now_and_then": ["house_creak", "far_dog"]},
]
## Seconds between two "now and then" sounds (picked at random in this range).
@export var detail_gap := Vector2(7.0, 18.0)

@export var fade_time: float = 1.5
@export var sfx: Dictionary[String, AudioStream] = {}   ## "doorbell", "door_open", "phone_ring"...

@onready var present: AudioStreamPlayer = $AmbientPresent       ## clock + fan
@onready var flashback: AudioStreamPlayer = $AmbientFlashback   ## voices
@onready var music: AudioStreamPlayer = $Music


const SFX_DIR := "res://assets/audio/sfx/"
const LOOPS := "res://assets/audio/loops/"



func _ready() -> void:
	# every file in the sfx folder is playable by its file name
	for file in ResourceLoader.list_directory(SFX_DIR):
		sfx[file.get_basename()] = load(SFX_DIR + file)
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_voice)
	_voice.volume_db = -6.0
	get_tree().node_added.connect(_wire_node)
	add_child(_room)
	add_child(_detail_timer)
	_detail_timer.one_shot = true
	_detail_timer.timeout.connect(_play_detail)
	_detail_timer.start(detail_gap.x)
	GameState.flag_changed.connect(_on_flag)
	present.volume_db = SILENT
	flashback.volume_db = SILENT
	music.volume_db = SILENT
	_present_day()
	Events.flashback_started.connect(_enter_flashback)
	Events.flashback_finished.connect(func(_s): _leave_flashback())


func _loop(file: String) -> AudioStream:
	var stream: AudioStreamOggVorbis = load(LOOPS + file + ".ogg")
	stream.loop = true
	return stream


func _on_flag(flag: StringName) -> void:
	if flag == Flags.MISTLETOE:
		play_sfx("pickup_mistletoe")
	elif flag == Flags.DOOR_OPEN:   # everyone is home
		_events = ["far_firecracker"]
		_play_music("music_ending", -7.0)


func stop_music() -> void:
	_fade(music, SILENT)
	_fade(flashback, SILENT)
	_fade(_room, SILENT)


var _room := AudioStreamPlayer.new()
var _events: Array = []               ## the "now and then" sounds for where we are
var _detail_timer := Timer.new()
var _fades := {}                      # player -> its running tween, so fades never fight
var _music_swap: Tween


func _enter_flashback(stage_id: int) -> void:
	var scene := SCENES[clampi(stage_id, 1, 4)]
	_events = scene.now_and_then
	flashback.stop()
	flashback.stream = _loop(scene.bed)
	_room.stop()
	if scene.room != "":
		_room.stream = _loop(scene.room)
		_fade(_room, scene.room_db)
	_fade(present, SILENT)
	_fade(flashback, scene.bed_db)
	_play_music(scene.music, scene.music_db)


func _leave_flashback() -> void:
	_fade(flashback, SILENT)
	_present_day()


func _present_day() -> void:
	var scene := SCENES[0]
	_events = scene.now_and_then
	present.stream = _loop(scene.bed)
	_fade(present, scene.bed_db)
	_room.stop()
	_room.stream = _loop(scene.room)   # crickets outside: it is Christmas Eve night
	_fade(_room, scene.room_db)
	_play_music(scene.music, scene.music_db)


## Fades the old track down, then the new one up.
func _play_music(file: String, to_db: float) -> void:
	var next := _loop(file)
	if _music_swap:
		_music_swap.kill()
	if _fades.has(music):
		(_fades[music] as Tween).kill()
	_music_swap = create_tween()
	if music.playing and music.stream != next:
		_music_swap.tween_property(music, "volume_db", -45.0, fade_time * 0.6)
	_music_swap.tween_callback(func() -> void:
		if music.stream != next or not music.playing:
			music.stream = next
			music.volume_db = -45.0
			music.play())
	_music_swap.tween_property(music, "volume_db", to_db, fade_time)


## A dog, a tricycle, a creak: small surprises so the background never feels like a loop.
func _play_detail() -> void:
	_detail_timer.start(randf_range(detail_gap.x, detail_gap.y))
	var in_game := Player.current != null and (present.playing or flashback.playing)
	if in_game and not get_tree().paused and not _events.is_empty():
		play_varied(_events.pick_random(), randf_range(-12.0, -6.0), 0.08)


func _fade(player: AudioStreamPlayer, to_db: float) -> void:
	if player.stream == null:
		return
	if player == music and _music_swap:
		_music_swap.kill()
	if _fades.has(player):
		(_fades[player] as Tween).kill()
	if to_db > SILENT and not player.playing:
		player.volume_db = SILENT
		player.play()
	var t := create_tween()
	_fades[player] = t
	t.tween_property(player, "volume_db", to_db, fade_time)
	if to_db <= SILENT:
		t.tween_callback(player.stop)


## Returns the player, so a long sound can be stopped early (or null if the name is wrong).
func play_sfx(sfx_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer:
	if not sfx.has(sfx_name):
		push_warning("Audio: no sfx called '%s'" % sfx_name)
		return null
	var p := AudioStreamPlayer.new()
	p.stream = sfx[sfx_name]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


## Plays a sound with a slightly different pitch each time, so repeats don't sound stamped.
func play_varied(sfx_name: String, volume_db: float = 0.0, spread: float = 0.06) -> void:
	play_sfx(sfx_name, volume_db, randf_range(1.0 - spread, 1.0 + spread))


# --- dialogue blips ---------------------------------------------------------

## A short voice while the text types: each speaker has their own (voice_<name>_0..2).
const BLIP_GAP_MS := 75   ## lower = chattier

var _voice := AudioStreamPlayer.new()   # one player, so blips never pile up
var _last_blip := 0


func _on_spoke(letter: String, _index: int, _speed: float, label: DialogueLabel) -> void:
	if not letter.to_lower() in "abcdefghijklmnopqrstuvwxyz":
		return
	var now := Time.get_ticks_msec()
	if now - _last_blip < BLIP_GAP_MS:
		return
	_last_blip = now
	var who := label.dialogue_line.character.get_slice(" ", 0).to_lower() as String  # "Lolo (note)" -> lolo
	if not sfx.has("voice_%s_0" % who):
		who = "me"
	# the letter picks the vowel, so a line always "sounds" the same way
	_blip(who, letter)
	_voice.pitch_scale = randf_range(0.96, 1.04)


func _blip(who: String, letter: String) -> void:
	_voice.stream = sfx["voice_%s_%d" % [who, letter.to_lower().unicode_at(0) % 3]]
	_voice.pitch_scale = randf_range(0.96, 1.04)
	_voice.play()


var _chat := 0   # the newest chatter() wins

## Blips for a line drawn by a minigame, written "Nanay: Good memory!".
func chatter(line: String) -> void:
	_chat += 1
	var mine := _chat
	var who := line.get_slice(":", 0).to_lower()
	if not sfx.has("voice_%s_0" % who):
		who = "me"
	var words := line.substr(line.find(":") + 1).strip_edges()
	for i in mini(words.length() / 3, 12):
		if mine != _chat:
			return
		_blip(who, words[i * 3])
		await get_tree().create_timer(BLIP_GAP_MS / 1000.0).timeout

## Every new node passes through here: buttons click, dialogue boxes talk.
func _wire_node(node: Node) -> void:
	if node.name == &"Main" and node.get_parent() == get_tree().root:
		_present_day.call_deferred()   # a new game: bring the house back to life
	if node is DialogueLabel:
		node.spoke.connect(_on_spoke.bind(node))
	if node is BaseButton:
		node.pressed.connect(play_sfx.bind("ui_click", -6.0))
		node.mouse_entered.connect(play_sfx.bind("ui_hover", 0.0))
		node.focus_entered.connect(play_sfx.bind("ui_hover", -4.0))   # keyboard
