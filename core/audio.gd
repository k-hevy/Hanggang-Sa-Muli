extends Node
## Autoload "Audio". Layered ambient + crossfades + one-shot SFX.
## Fill the three players' streams and the sfx dictionary in the inspector.

const SILENT := -80.0

@export var fade_time: float = 1.5
@export var sfx: Dictionary[String, AudioStream] = {}   ## "doorbell", "door_open", "phone_ring"...

@onready var present: AudioStreamPlayer = $AmbientPresent       ## clock + fan
@onready var flashback: AudioStreamPlayer = $AmbientFlashback   ## voices
@onready var music: AudioStreamPlayer = $Music


const SFX_DIR := "res://assets/audio/sfx/"
const LOOPS := "res://assets/audio/loops/"

var _blip := AudioStreamPlayer.new()


func _ready() -> void:
	# every file in the sfx folder is playable by its file name
	for file in ResourceLoader.list_directory(SFX_DIR):
		sfx[file.get_basename()] = load(SFX_DIR + file)
	_blip.volume_db = 0.0
	add_child(_blip)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_wire_button)
	present.stream = _loop("night_crickets")
	flashback.stream = _loop("ambient_memory")
	GameState.flag_changed.connect(_on_flag)
	present.volume_db = -10.0
	if present.stream:
		present.play()
	flashback.volume_db = SILENT
	music.volume_db = SILENT
	_present_music()
	Events.flashback_started.connect(_enter_flashback)
	Events.flashback_finished.connect(func(_s): _leave_flashback())


func _loop(file: String) -> AudioStream:
	var stream: AudioStreamOggVorbis = load(LOOPS + file + ".ogg")
	stream.loop = true
	return stream


func _on_flag(flag: StringName) -> void:
	if flag == Flags.MISTLETOE:
		play_sfx("pickup_mistletoe")
	elif flag == Flags.DOOR_OPEN:
		music.stream = _loop("music_ending")
		_fade(music, -6.0)


func stop_music() -> void:
	_fade(music, SILENT)


func blip(sfx_name: String) -> void:
	_blip.stream = sfx.get(sfx_name)
	_blip.pitch_scale = randf_range(0.94, 1.06)
	_blip.play()


const ROOM_TONES := ["pot_bubbling", "radio_tune", "night_crickets", "candle_flame"]
var _room := AudioStreamPlayer.new()


func _enter_flashback(stage_id: int) -> void:
	if not _room.is_inside_tree():
		add_child(_room)
	_room.stream = _loop(ROOM_TONES[clampi(stage_id - 1, 0, 3)])
	_room.volume_db = -14.0
	_room.play()
	music.stream = _loop("music_memory" if stage_id < 3 else "music_sad")
	music.stop()
	_fade(present, SILENT)
	_fade(flashback, 0.0)
	_fade(music, -6.0)


func _leave_flashback() -> void:
	_room.stop()
	_fade(present, -10.0)
	_fade(flashback, SILENT)
	_present_music()
	_fade(music, SILENT)


func _fade(player: AudioStreamPlayer, to_db: float) -> void:
	if player.stream == null:
		return
	if to_db > SILENT and not player.playing:
		player.volume_db = SILENT
		player.play()
	var t := create_tween()
	t.tween_property(player, "volume_db", to_db, fade_time)
	if to_db <= SILENT:
		t.tween_callback(player.stop)


func play_sfx(sfx_name: String, volume_db: float = 0.0) -> void:
	if not sfx.has(sfx_name):
		push_warning("Audio: no sfx called '%s'" % sfx_name)
		return
	var p := AudioStreamPlayer.new()
	p.stream = sfx[sfx_name]
	p.volume_db = volume_db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func _wire_button(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(play_sfx.bind("ui_click", -6.0))
		node.mouse_entered.connect(play_sfx.bind("ui_hover", -10.0))

func _present_music() -> void:
	music.stream = _loop("music_sad")
	music.play()
	_fade(music, -16.0)
