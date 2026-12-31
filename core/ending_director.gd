extends Node
class_name EndingDirector
## Runs when the player uses the phone after all tasks are done.
## Everything it touches is assigned in the inspector.

@export_group("Lines (all optional)")
@export var phone_line: DialogueTrigger
@export var no_answer_line: DialogueTrigger
@export var doorbell_line: DialogueTrigger
@export var guests_line: DialogueTrigger
@export var mistletoe_line: DialogueTrigger


@export var phone_prop: Interactable
@export var phone_ui: PhoneUI
@export var title_card: TitleCard
@export var ending_camera: Camera3D   ## aim this at the empty chair in the editor

@export var chat_lines: PackedStringArray = ["Nanay: Uuwi ka ba?"]
@export var reply_text: String = "Opo, nandito ako. Punta kayo."
@export var call_contact: String = "Nanay"
@export var doorbell_delay: float = 1.5
@export var hold_time: float = 4.0

var _running := false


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
	await phone_ui.ask_reply(reply_text)
	await get_tree().create_timer(1.0).timeout
	await phone_ui.offer_call(call_contact)
	phone_ui.close()
	Player.freeze(self)
	await _say(no_answer_line)

	await get_tree().create_timer(doorbell_delay).timeout
	Audio.play_sfx("doorbell")
	await _say(doorbell_line)
	await get_tree().create_timer(1.0).timeout

	GameState.set_flag(Flags.DOOR_OPEN)
	if ending_camera:   # the whole house turns warm as the family comes in
		var house := ending_camera.get_parent().get_node("House")
		house.get_node("Furniture/Armchair").hide()
		var warm := create_tween().set_parallel()
		warm.tween_property(house, "light_energy", 1.2, 2.0)
		warm.tween_property(house, "light_color", Color(1.0, 0.72, 0.38), 2.0)
	for warmth: Warmth in get_tree().get_nodes_in_group(&"warmth"):
		warmth.light_up()
	await get_tree().create_timer(2.0).timeout
	await _say(guests_line)
	await _say(mistletoe_line)

	if ending_camera:
		ending_camera.make_current()
	await get_tree().create_timer(hold_time).timeout
	await title_card.play()
	await get_tree().create_timer(6.0).timeout
	Audio.stop_music()
	GameState.reset()
	get_tree().change_scene_to_file("res://ui/menus/start_menu.tscn")


func _say(trigger: DialogueTrigger) -> void:
	if trigger:
		await trigger.play()
