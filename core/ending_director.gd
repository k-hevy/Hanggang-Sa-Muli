extends Node
class_name EndingDirector
## Runs when the player uses the phone after all tasks are done.
## Everything it touches is assigned in the inspector.

@export_group("Lines (all optional)")
@export var phone_line: DialogueTrigger
@export var no_answer_line: DialogueTrigger
@export var reply_line: DialogueTrigger   ## the player chooses what to send
@export var doorbell_line: DialogueTrigger
@export var guests_line: DialogueTrigger
@export var mistletoe_line: DialogueTrigger


@export var phone_prop: Interactable
@export var phone_ui: PhoneUI
@export var title_card: TitleCard
@export var ending_camera: Camera3D   ## aim this at the empty chair in the editor

@export var chat_lines: PackedStringArray = ["Nanay: Merry Christmas, son!", "Nanay: Are you okay there by yourself?"]
@export var reply_text: String = "I miss you all."
@export var call_contact: String = "Nanay"
@export var doorbell_delay: float = 1.5
@export var hold_time: float = 4.0

var _running := false
var _home_view: Transform3D   ## where the ending camera was placed in the editor
var _look: Tween


func _ready() -> void:
	phone_prop.interacted.connect(_on_phone_used)


func _on_phone_used(_by: Node) -> void:
	if _running or not GameState.has_flag(Flags.ALL_TASKS_DONE):
		return
	_running = true
	Events.ending_triggered.emit()
	await _run()


func _run() -> void:
	await _say(phone_line)
	phone_ui.open()
	await phone_ui.play_chat(chat_lines)
	if reply_line:
		phone_ui.close()
		await reply_line.play()
		phone_ui.open()
		for choice: Array in [["reply_sorry", "I'm sorry I stopped answering."], ["reply_come", "Come home. Please."]]:
			if GameState.has_flag(choice[0]):
				reply_text = choice[1]
	await phone_ui.ask_reply(reply_text)
	await get_tree().create_timer(1.0).timeout
	await phone_ui.offer_call(call_contact)
	phone_ui.close()
	Player.freeze(self)
	await _say(no_answer_line)

	await get_tree().create_timer(doorbell_delay).timeout
	Audio.play_sfx("doorbell")
	await _say(doorbell_line)
	await get_tree().create_timer(0.6).timeout
	Audio.play_sfx("knock")
	await get_tree().create_timer(1.4).timeout

	# watch the door from where the family can look right at you
	if ending_camera:
		_home_view = ending_camera.global_transform
		ending_camera.make_current()
		DialogueManager.got_dialogue.connect(_look_at_speaker)
	GameState.set_flag(Flags.DOOR_OPEN)
	_firecrackers()
	if ending_camera:   # the whole house turns warm as the family comes in
		var house := ending_camera.get_parent().get_node("House")
		for lamp: Light3D in house.get_node("Lights").get_children():
			lamp.visible = true
		var warm := create_tween().set_parallel()
		warm.tween_property(house, "light_energy", 1.2, 2.0)
		warm.tween_property(house, "light_color", Color(1.0, 0.72, 0.38), 2.0)
	for warmth: Warmth in get_tree().get_nodes_in_group(&"warmth"):
		warmth.light_up()
	await get_tree().create_timer(4.1).timeout   # let all of them get inside
	await _say(guests_line)
	await _say(mistletoe_line)

	if ending_camera:
		await _final_shot()
	await title_card.play()
	await get_tree().create_timer(4.0).timeout
	var credits := CreditsRoll.new()
	add_child(credits)
	await credits.play()
	Audio.stop_music()
	GameState.reset()
	get_tree().change_scene_to_file("res://ui/menus/start_menu.tscn")


## Turns the camera part of the way toward whoever in the family is talking.
func _look_at_speaker(line: DialogueLine) -> void:
	var view := _home_view
	var who: Node3D = null
	if line.character != "":
		who = ending_camera.get_parent().get_node("Guests").get_node_or_null(line.character) as Node3D
	if who:
		var face := who.global_position + Vector3.UP * 1.35
		view = view.interpolate_with(view.looking_at(face), 0.65)
	if _look:
		_look.kill()
	var start := ending_camera.global_transform
	_look = create_tween().set_trans(Tween.TRANS_SINE)
	_look.tween_method(func(t: float) -> void:
		ending_camera.global_transform = start.interpolate_with(view, t), 0.0, 1.0, 0.5)


## Everyone faces you, Bunso waves, and we drift over to Lolo's chair.
func _final_shot() -> void:
	DialogueManager.got_dialogue.disconnect(_look_at_speaker)
	if _look:
		_look.kill()
	for person in ending_camera.get_parent().get_node("Guests").get_children():
		if not person is Node3D:
			continue
		var towards: Vector3 = ending_camera.global_position - person.global_position
		var yaw: float = person.rotation.y + angle_difference(person.rotation.y, atan2(towards.x, towards.z))
		create_tween().tween_property(person, "rotation:y", yaw, 0.8)
		for life: IdleLife in person.find_children("*", "IdleLife", true, false):
			if person.name == &"Bunso":
				life.wave()
	await get_tree().create_timer(3.0).timeout

	var start := ending_camera.global_transform
	var close := Transform3D(Basis(), Vector3(-0.35, 1.45, -2.25)).looking_at(Vector3(-0.8, 0.55, -3.85))
	var drift := create_tween().set_trans(Tween.TRANS_SINE)
	drift.tween_method(func(t: float) -> void:
		ending_camera.global_transform = start.interpolate_with(close, t), 0.0, 1.0, 4.0)
	await drift.finished
	await get_tree().create_timer(hold_time).timeout


## It's midnight: firecrackers outside, and their light flickering in the room.
func _firecrackers() -> void:
	Audio.play_sfx("firecrackers", -6.0)
	if ending_camera == null:
		return
	var flash := OmniLight3D.new()
	flash.omni_range = 6.0
	flash.light_energy = 0.0
	flash.position = Vector3(-1.0, 2.2, -3.6)
	ending_camera.get_parent().add_child(flash)
	var colours := [Color(1.0, 0.45, 0.3), Color(0.45, 0.9, 0.5), Color(0.5, 0.65, 1.0), Color(1.0, 0.85, 0.4)]
	var tween := flash.create_tween()
	for i in 12:
		tween.tween_callback(flash.set_color.bind(colours[i % colours.size()]))
		tween.tween_property(flash, "light_energy", randf_range(0.8, 1.6), 0.05)
		tween.tween_property(flash, "light_energy", 0.0, randf_range(0.2, 0.45))
	tween.tween_callback(flash.queue_free)


func _say(trigger: DialogueTrigger) -> void:
	if trigger:
		await trigger.play()
