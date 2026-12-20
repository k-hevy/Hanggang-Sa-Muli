class_name TaskTracker
extends Node
## Keeps score. When every Task in the scene is DONE, it raises ALL_TASKS_DONE.
## It counts the "tasks" group, so adding a fifth task needs no edit here.


func _ready() -> void:
	Events.task_completed.connect(_on_task_completed)
	_validate.call_deferred()   # wait one frame so every Task has joined the group


func _on_task_completed(task_id: StringName) -> void:
	GameState.set_flag(Flags.done(task_id))
	for task: Task in get_tree().get_nodes_in_group(&"tasks"):
		if task.state != Task.State.DONE:
			return
	GameState.set_flag(Flags.ALL_TASKS_DONE)


## Fail loudly at startup: a flag nobody ever sets would lock a task forever.
func _validate() -> void:
	var tasks := get_tree().get_nodes_in_group(&"tasks")
	var known: Array[StringName] = Flags.ALL.duplicate()
	for task: Task in tasks:
		known.append(Flags.done(task.task_id))
	for task: Task in tasks:
		if task.requires_flag != &"" and not known.has(task.requires_flag):
			push_error("Task '%s' needs flag '%s', but nothing ever sets it." % [task.task_id, task.requires_flag])
