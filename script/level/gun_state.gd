class_name GunState extends Resource

@export var bullets: int = 0

func apply_to(gun: Gun) -> void:
	gun.bullets_in_clip = clampi(bullets, 0, gun.clip_size)
