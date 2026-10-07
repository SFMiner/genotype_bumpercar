extends RigidBody2D
class_name TargetBubble

signal collected(genotype: String)

@export var genotype: String = "Ee"

# === CONSTANTS ===
const EXPLOSIVE_KNOCKBACK_SPEED: float = 900.0
## Wander: a slowly turning heading pushes the bubble with a gentle force (px/s^2 per unit mass).
const WANDER_FORCE: float = 28.0
## Heading random-walk strength in rad/sqrt(s); scaled by sqrt(delta) so it is frame-rate independent.
const WANDER_TURN: float = 1.6
## Wander stops pushing once the bubble is faster than this, so it never runs away.
const WANDER_SPEED_LIMIT: float = 110.0

@onready var label: Label = $Label

var _collected: bool = false
var _wander_angle: float = 0.0
var _wander_rng: RandomNumberGenerator = RandomNumberGenerator.new()

# === LIFECYCLE ===
func _ready() -> void:
	gravity_scale = 0.0
	linear_damp = 0.1
	angular_damp = 1.0
	contact_monitor = true
	max_contacts_reported = 8
	body_entered.connect(_on_area_body_entered)
	_wander_rng.randomize()
	_wander_angle = _wander_rng.randf_range(0.0, TAU)

	_refresh_visuals()

## Runs only while the tree is unpaused (default process mode), so pause/popups freeze wander too.
func _physics_process(delta: float) -> void:
	if _collected or not GameManager.round_active:
		return
	_wander_angle += _wander_rng.randf_range(-1.0, 1.0) * WANDER_TURN * sqrt(delta)
	if linear_velocity.length() < WANDER_SPEED_LIMIT:
		apply_central_force(Vector2.from_angle(_wander_angle) * WANDER_FORCE * mass)

# === VISUALS ===
func _refresh_visuals() -> void:
	$Label.text = genotype
	var trait_key: String = TraitData.get_trait_key_from_genotype(genotype)
	var c: Color = TraitData.get_color_for_trait(trait_key)
	$BubbleSprite.modulate = c

func set_genotype(new_genotype: String) -> void:
	genotype = new_genotype
	_refresh_visuals()

# === COLLISION ===
func _on_area_body_entered(body: Node) -> void:
	if _collected or not body is PlayerCar:
		return
	_collected = true
	# Only uppercase X targets (XX / Xx) knock the player back.
	if TraitData.get_trait_key_from_genotype(genotype) == "X" and genotype != "xx":
		var dir: Vector2 = (body.global_position - global_position).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.RIGHT
		if body.has_method("apply_knockback"):
			body.call_deferred("apply_knockback", dir, EXPLOSIVE_KNOCKBACK_SPEED)
		else:
			body.apply_central_impulse(dir * body.mass * EXPLOSIVE_KNOCKBACK_SPEED)
	emit_signal("collected", genotype)
