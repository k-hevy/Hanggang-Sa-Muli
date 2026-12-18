extends Node

## Listens to Events.task_completed and keeps score. Tasks never talk to each other:
## when one finishes, this sets the flag "<task_id>_done" in GameState, and any task
## whose `requires_flag` is that flag unlocks by itself (e.g. the next task, or the phone call).

signal all_tasks_done

@export var tasks_total: int = 3   ## how many flashback tasks before the final call

var completed: Array[StringName] = []


func _ready() -> void:
	Events.task_completed.connect(_on_task_completed)


func is_done(task_id: StringName) -> bool:
	return task_id in completed


func _on_task_completed(task_id: StringName) -> void:
	if is_done(task_id):
		return
	completed.append(task_id)
	GameState.set_flag(StringName(str(task_id, "_done")))
	if completed.size() >= tasks_total:
		GameState.set_flag(&"all_tasks_done")
		all_tasks_done.emit()
