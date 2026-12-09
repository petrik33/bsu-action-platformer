class_name HealthBar extends Control

@export var progress_bar: ProgressBar


func set_health(current: float, max_value: float) -> void:
	progress_bar.min_value = 0.0
	progress_bar.max_value = max_value
	progress_bar.value = current
	progress_bar.queue_redraw()
