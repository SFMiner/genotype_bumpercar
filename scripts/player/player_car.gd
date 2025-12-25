extends RigidBody2D
class_name PlayerCar

@export var acceleration: float = 400.0
@export var max_speed: float = 300.0
const KNOCKBACK_DURATION := 0.25
const KNOCKBACK_SPEED_MULTIPLIER := 1.0
var _knockback_time_left := 0.0

func _ready() -> void:
	gravity_scale = 0.0
	linear_damp = 1.0
	angular_damp = 5.0
	lock_rotation = true

func _physics_process(delta: float) -> void:
	if not GameManager.round_active:
		return
	if _knockback_time_left > 0.0:
		_knockback_time_left -= delta
		# Let knockback play out without player input fighting it.
		var max_allowed := max_speed * KNOCKBACK_SPEED_MULTIPLIER
		if linear_velocity.length() > max_allowed:
			linear_velocity = linear_velocity.normalized() * max_allowed
		return
	var input_vec := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()

	if input_vec != Vector2.ZERO and GameManager.energy > 0.0:
#		print("input_vec = " + str(input_vec))
		var desired := input_vec * max_speed
		# Apply impulse toward desired velocity
		var dv : = desired - linear_velocity
		var impulse := dv.clamp(Vector2(-acceleration, -acceleration), Vector2(acceleration, acceleration)) * mass * delta
		apply_central_impulse(impulse)

	# Soft clamp speed
	var max_allowed := max_speed
	if linear_velocity.length() > max_allowed:
		linear_velocity = linear_velocity.normalized() * max_allowed

func apply_knockback(direction: Vector2, speed: float) -> void:
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	linear_velocity = direction.normalized() * speed
	_knockback_time_left = KNOCKBACK_DURATION
