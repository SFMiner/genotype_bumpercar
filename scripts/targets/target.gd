extends RigidBody2D
class_name TargetBubble

signal collected(genotype: String)

@export var genotype: String = "Ee"
const EXPLOSIVE_KNOCKBACK_SPEED := 900.0

@onready var label: Label = $Label

func _ready() -> void:
	gravity_scale = 0.0
	linear_damp = 0.1
	angular_damp = 1.0
	contact_monitor = true
	
	max_contacts_reported = 8
	body_entered.connect(_on_area_body_entered)

	_refresh_visuals()

func _refresh_visuals() -> void:
	$Label.text = genotype
	var trait_key := TraitData.get_trait_key_from_genotype(genotype)
	var c := TraitData.get_color_for_trait(trait_key)
	$BubbleSprite.modulate = c

func set_genotype(new_genotype: String) -> void:
	genotype = new_genotype
	_refresh_visuals()

func _on_area_body_entered(body: Node) -> void:
	if body is PlayerCar:
		print("PlayerCar entered target.")
		print(genotype.to_lower())
		if genotype.to_lower() == "xx" and TraitData.get_trait_key_from_genotype(genotype) == "X":
			var dir : Vector2 = (body.global_position - global_position).normalized()
			print("genotype.to_lower() != 'xx'")
			if dir == Vector2.ZERO:
				dir = Vector2.RIGHT
				print("explosive encountered")
			if body.has_method("apply_knockback"):
				body.call_deferred("apply_knockback", dir, EXPLOSIVE_KNOCKBACK_SPEED)
			else:
				body.apply_central_impulse(dir * body.mass * EXPLOSIVE_KNOCKBACK_SPEED)
		emit_signal("collected", genotype)
