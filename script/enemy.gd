class_name Enemy extends Actor


@export var state_machine: CharacterStateMachine
@export var perception: EnemyPerception
@export var navigation: NavigationBase
@export var hurt_box: HurtBox
@export var alert_vfx: VfxBase
@export var steering: Steering
@export var gravity: Gravity
@export var resistance: Resistance
@export var patroling: Patroling
@export var kinematic: KinematicBase
@export var attack: EnemyAttack
@export var passive: bool = true

var rng := RandomNumberGenerator.new()
var last_hurt: AttackData


func _ready() -> void:
	super._ready()
	rng.seed = int(floorf(global_position.x - global_position.y))
	hurt_box.hit_received.connect(_on_hit_received)
	state_machine.initialize(self)

func _process(delta: float) -> void:
	state_machine.process(delta)

func _physics_process(delta: float) -> void:
	move_and_slide()
		
	if perception:
		perception.update(delta)
		
	if gravity:
		gravity.apply(delta)
		
	if resistance:
		resistance.apply(delta)
		
	state_machine.update(delta)
		
	if steering:
		steering.update(delta)

func _exit_tree() -> void:
	state_machine.terminate()

func can_attack(to_target: Vector2) -> bool:
	return attack.is_ready() and attack.in_distance(to_target)

func play_alert_vfx(time: float):
	alert_vfx.play(time)

func stop_alert_vfx():
	alert_vfx.stop()

func set_resistance(value: bool) -> void:
	if resistance:
		resistance.enabled = value

func hurt(payload: AttackData):
	last_hurt = payload
	if health:
		if not health.take_damage(payload.damage):
			return
		if health.is_dead():
			return
	state_machine.request_transition(&"Hurt")


func on_death() -> void:
	if hurt_box:
		hurt_box.is_invulnerable = true
	# Pitch varies per enemy so a room full of the same creature still reads as
	# several creatures. The seed comes from the spawn position (see `_ready`).
	Sfx.play_at(&"enemy_death", global_position, {"pitch_jitter": 0.12, "volume_db": -2.0})
	if state_machine:
		state_machine.request_transition(&"Death")


func _on_hit_received(payload: AttackData):
	call_deferred(&"hurt", payload)
