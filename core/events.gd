extends Node

@warning_ignore_start("unused_signal")
signal task_failed(task_id: StringName)
signal task_completed(task_id: StringName)
signal flashback_started(stage_id: int)
signal flashback_finished(stage_id: int)
signal dialogue_requested(line_id: StringName)
signal prompt_changed(text: String)
signal ending_triggered
signal task_requested(task: Task)
@warning_ignore_restore("unused_signal")
