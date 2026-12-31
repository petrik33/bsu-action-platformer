extends HeroStateBase


func enter():
	gun.aim()

func exit():
	gun.stop_aim()

func update(_delta: float) -> StringName:
	if not Input.is_action_pressed("aim"):
		return &"HolsterGun"
	if Input.is_action_just_pressed("click"):
		if gun.can_shoot():
			return &"Shoot"
		# Pulling the trigger on an empty clip is what tells the player to
		# reload — the state change alone is silent.
		Sfx.play(&"gun_empty", {"volume_db": -4.0, "pitch_jitter": 0.05})
	if Input.is_action_just_pressed("reload") and gun.can_reload():
		return &"StartReload"
	return &""
