class_name DamageNumber extends Node2D
## A damage popup that floats up, fades out and frees itself.
## Spawned by DamageNumberSpawner, one node per hit.

@export var label: Label
@export var rise_distance: float = 16.0
@export var duration: float = 0.6


func show_damage(amount: float) -> void:
	if label == null:
		return
	label.text = str(roundi(amount))

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", position.y - rise_distance, duration)
	tween.tween_property(label, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(queue_free)
