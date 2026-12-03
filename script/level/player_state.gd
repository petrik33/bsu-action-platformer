class_name PlayerState extends Resource

@export var health: float = -1.0
@export var max_health: float = -1.0
@export var gun: GunState


static func capture(player: Hero) -> PlayerState:
	var state := PlayerState.new()

	if player.health != null:
		state.health = player.health.current_hp
		state.max_health = player.health.max_hp

	if player.gun != null:
		state.gun = GunState.new()
		state.gun.holstered = player.gun.is_holstered
		state.gun.bullets = player.gun.bullets_in_clip

	return state

func apply_to(player: Hero) -> void:
	if player.health != null and (health >= 0.0 or max_health > 0.0):
		player.health.restore(health, max_health)

	if player.gun != null and gun != null:
		gun.apply_to(player.gun)
