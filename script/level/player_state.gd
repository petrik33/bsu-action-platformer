class_name PlayerState extends Resource

## Everything about the player that has to outlive a level.
##
## A state is captured from the live player right before the level is freed and
## applied to the player spawned by the next level. The same object is what
## save/load will serialize later, so keep it plain data: no node references,
## only values.
##
## Every field is optional. `-1` means "not recorded" and `null` means "this
## character has no such part", so one state works for both characters: the
## hero carries a gun, the water priestess does not, and applying a state never
## has to know which one it is talking to.

@export var health: float = -1.0
@export var max_health: float = -1.0
@export var gun: GunState


## Read the current values off a live player. Used when leaving a level.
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


## Write this state into a freshly spawned player. Used when entering a level.
func apply_to(player: Hero) -> void:
	if player.health != null and (health >= 0.0 or max_health > 0.0):
		player.health.restore(health, max_health)

	# A character without a gun is not an error: the gun part is simply ignored.
	if player.gun != null and gun != null:
		gun.apply_to(player.gun)
