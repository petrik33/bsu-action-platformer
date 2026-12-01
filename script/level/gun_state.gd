class_name GunState extends Resource

## Optional slice of `PlayerState` for characters that carry a gun.
##
## Kept as its own resource so the rest of the player state does not have to
## care about weapons: a character without a gun simply has no GunState.

@export var holstered: bool = true
@export var bullets: int = 0


## Push the captured values back into a live gun.
func apply_to(gun: Gun) -> void:
	gun.bullets_in_clip = clampi(bullets, 0, gun.clip_size)
	# Assign the flag instead of calling holster(): at spawn time nothing is
	# listening yet, and drawing a gun is not a gameplay event.
	gun.is_holstered = holstered
