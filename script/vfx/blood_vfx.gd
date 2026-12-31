class_name BloodVfx extends CPUParticles2D

func spray(hit_direction: Vector2) -> void:
	if hit_direction.is_zero_approx():
		hit_direction = Vector2.UP
	direction = hit_direction.normalized()
	restart()
