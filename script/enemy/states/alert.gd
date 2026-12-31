extends EnemyStateBase

@export var stop_behavior: SteeringBehaviorBase
@export var alert_time: float = 0.6


func enter() -> void:
	steering.use(stop_behavior)
	enemy.face_vector(perception.to_target())
	enemy.play_alert_vfx(alert_time)
	Sfx.play_at(&"enemy_alert", enemy.global_position, {"volume_db": -4.0, "pitch_jitter": 0.15})
	_state_timer(alert_time, _on_finished)

func _on_finished() -> void:
	if perception.has_target():
		_transition(&"Chase")
	else:
		_transition(&"Investigate")
