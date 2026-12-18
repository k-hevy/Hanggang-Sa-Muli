extends Node
## Autoload "Audio". Layered ambient + crossfades + one-shot SFX.
## Fill the three players' streams and the sfx dictionary in the inspector.

const SILENT := -80.0

@export var fade_time: float = 1.5
@export var sfx: Dictionary[String, AudioStream] = {}   ## "doorbell", "door_open", "phone_ring"...

@onready var present: AudioStreamPlayer = $AmbientPresent       ## clock + fan
@onready var flashback: AudioStreamPlayer = $AmbientFlashback   ## voices
@onready var music: AudioStreamPlayer = $Music


func _ready() -> void:
	present.volume_db = 0.0
	if present.stream:
		present.play()
	flashback.volume_db = SILENT
	music.volume_db = SILENT
	Events.flashback_started.connect(func(_s): _enter_flashback())
	Events.flashback_finished.connect(func(_s): _leave_flashback())


func _enter_flashback() -> void:
	_fade(present, SILENT)
	_fade(flashback, 0.0)
	_fade(music, -6.0)


func _leave_flashback() -> void:
	_fade(present, 0.0)
	_fade(flashback, SILENT)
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
