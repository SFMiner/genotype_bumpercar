class_name LevelRules
extends RefCounted
## Pure level/spawn rules from GDD section 10. No scene or autoload access, so it is unit-testable.
## Levels 1-2 are hand-tuned clear-the-arena tutorials; level 3+ is endless with growing goals.

# === CONSTANTS ===
const FIRST_ENDLESS_LEVEL: int = 3
const ENDLESS_THRESHOLDS: Array[int] = [50, 75, 100, 150]
const ENDLESS_THRESHOLD_STEP: int = 50
const MAX_TARGETS_ON_SCREEN: int = 15
const ENDLESS_START_TARGETS: int = 10
const RESPAWN_DELAY: float = 1.2

## Only the GDD's four traits. T and X exist in TraitData but are not part of the GDD level plan.
const ENDLESS_TRAITS: Array[String] = ["E", "L", "D", "H"]

## Genotype weighting: 25% XX, 50% Xx, 25% xx.
const P_HOMOZYGOUS_DOMINANT: float = 0.25
const P_HETEROZYGOUS: float = 0.5

## Initial target speed is 0-100 px/s (GDD section 6). Edge spawns head inward at 40-100 px/s.
const INITIAL_MAX_SPEED: float = 100.0
const EDGE_SPAWN_MIN_SPEED: float = 40.0
const EDGE_SPAWN_MAX_SPEED: float = 100.0
const EDGE_SPAWN_RADIUS_FACTOR: float = 0.88
const EDGE_SPAWN_SPREAD: float = PI / 4.0

## Clear-the-arena levels guarantee the arena holds at least goal * this many coins.
const CLEAR_LEVEL_COIN_MARGIN: float = 1.1
## Share of clear-the-arena draws that are the Dollar trait (the rest split evenly). With an even
## mix the GDD goals (20/30) are out of reach, so Dollar targets are made more common instead of
## bending the 25/50/25 zygosity split.
const CLEAR_LEVEL_DOLLAR_SHARE: float = 0.5

## Bumper positions relative to the arena centre. The centre stays clear (player start).
const BUMPER_LAYOUT: Array[Vector2] = [
	Vector2(-170.0, -60.0),
	Vector2(150.0, 110.0),
	Vector2(-30.0, 215.0),
	Vector2(190.0, -140.0),
	Vector2(-150.0, 160.0),
]
const BUMPER_LAYOUT_LEVEL_2: Array[Vector2] = [
	Vector2(-160.0, -80.0),
	Vector2(120.0, 120.0),
	Vector2(0.0, 200.0),
]


# === LEVEL CONFIG ===
static func is_endless(level: int) -> bool:
	return level >= FIRST_ENDLESS_LEVEL

static func endless_goal(level: int) -> int:
	var idx: int = maxi(0, level - FIRST_ENDLESS_LEVEL)
	if idx < ENDLESS_THRESHOLDS.size():
		return ENDLESS_THRESHOLDS[idx]
	var extra: int = idx - ENDLESS_THRESHOLDS.size() + 1
	return ENDLESS_THRESHOLDS[ENDLESS_THRESHOLDS.size() - 1] + ENDLESS_THRESHOLD_STEP * extra

static func goal_for_level(level: int) -> int:
	return int(get_config(level)["goal_coins"])

static func get_config(level: int) -> Dictionary:
	var lv: int = maxi(1, level)
	var traits: Array[String] = []
	var positions: Array[Vector2] = []
	if lv == 1:
		traits = ["E", "D"]
		positions = [BUMPER_LAYOUT[0], BUMPER_LAYOUT[1]]
		return _make_config(lv, false, 20, traits, 8, 10, positions)
	if lv == 2:
		traits = ["E", "D", "L", "H"]
		positions = BUMPER_LAYOUT_LEVEL_2.duplicate()
		return _make_config(lv, false, 30, traits, 12, 15, positions)
	traits = ENDLESS_TRAITS.duplicate()
	var bumper_count: int = 4 if lv == FIRST_ENDLESS_LEVEL else 5
	for i: int in range(bumper_count):
		positions.append(BUMPER_LAYOUT[i])
	var start_targets: int = mini(MAX_TARGETS_ON_SCREEN, ENDLESS_START_TARGETS + (lv - FIRST_ENDLESS_LEVEL))
	return _make_config(lv, true, endless_goal(lv), traits, start_targets, start_targets, positions)

static func _make_config(level: int, endless: bool, goal: int, traits: Array[String],
		min_targets: int, max_targets: int, positions: Array[Vector2]) -> Dictionary:
	return {
		"level": level,
		"endless": endless,
		"goal_coins": goal,
		"traits": traits,
		"min_targets": min_targets,
		"max_targets": max_targets,
		"bumper_count": positions.size(),
		"bumper_positions": positions,
		"max_on_screen": MAX_TARGETS_ON_SCREEN,
		"respawn_delay": RESPAWN_DELAY if endless else 0.0,
	}

static func roll_target_count(config: Dictionary, rng: RandomNumberGenerator) -> int:
	return rng.randi_range(int(config["min_targets"]), int(config["max_targets"]))


# === GENOTYPES ===
## Trait uniform over `traits`; zygosity 25% XX / 50% Xx / 25% xx. Heterozygotes always show
## the dominant letter first (GDD shows "Ee", never "eE").
static func draw_genotype(traits: Array[String], rng: RandomNumberGenerator) -> String:
	var key: String = traits[rng.randi_range(0, traits.size() - 1)]
	return draw_genotype_for_trait(key, rng)


## One trait's genotype with the 25% XX / 50% Xx / 25% xx split, dominant letter first.
static func draw_genotype_for_trait(key: String, rng: RandomNumberGenerator) -> String:
	var upper: String = key.to_upper()
	var lower: String = key.to_lower()
	var roll: float = rng.randf()
	if roll < P_HOMOZYGOUS_DOMINANT:
		return upper + upper
	if roll < P_HOMOZYGOUS_DOMINANT + P_HETEROZYGOUS:
		return upper + lower
	return lower + lower

## Draws `count` genotypes. Endless levels use an even trait mix. Clear-the-arena levels give the
## Dollar trait CLEAR_LEVEL_DOLLAR_SHARE of the draws, then ADD extra Dollar targets until the
## arena holds goal * CLEAR_LEVEL_COIN_MARGIN coins. Every draw keeps the 25/50/25 zygosity split,
## so heterozygotes stay common and "just hit dd" is not a free win.
static func draw_level_genotypes(config: Dictionary, count: int, rng: RandomNumberGenerator) -> Array[String]:
	var traits: Array[String] = []
	traits.assign(config["traits"])
	var result: Array[String] = []
	if bool(config["endless"]) or not traits.has("D"):
		for i: int in range(count):
			result.append(draw_genotype(traits, rng))
		return result

	var others: Array[String] = []
	for key: String in traits:
		if key != "D":
			others.append(key)
	# Zygosity is dealt from a shuffled bag of 4 per trait (XX, Xx, Xx, xx), so the arena holds the
	# 25/50/25 split almost exactly and the coin total doesn't swing on lucky dd rolls.
	var bags: Dictionary = {}
	for i: int in range(count):
		var key: String = "D"
		if not others.is_empty() and rng.randf() >= CLEAR_LEVEL_DOLLAR_SHARE:
			key = others[rng.randi_range(0, others.size() - 1)]
		result.append(_deal_genotype(key, bags, rng))

	var needed: int = ceili(float(config["goal_coins"]) * CLEAR_LEVEL_COIN_MARGIN)
	var data: TraitDataClass = TraitDataClass.new()
	while _total_coins(result, data) < needed:
		result.append(_deal_genotype("D", bags, rng))
	data.free()
	return result


## Next genotype for `key` from its shuffled zygosity bag, refilled with XX, Xx, Xx, xx when empty.
static func _deal_genotype(key: String, bags: Dictionary, rng: RandomNumberGenerator) -> String:
	var upper: String = key.to_upper()
	var lower: String = key.to_lower()
	var bag: Array[String] = []
	if bags.has(key):
		bag = bags[key]
	if bag.is_empty():
		bag.append(upper + upper)
		bag.append(upper + lower)
		bag.append(upper + lower)
		bag.append(lower + lower)
		for i: int in range(bag.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var tmp: String = bag[i]
			bag[i] = bag[j]
			bag[j] = tmp
		bags[key] = bag
	return bag.pop_back()

static func _total_coins(genotypes: Array[String], data: TraitDataClass) -> int:
	var coins: int = 0
	for g: String in genotypes:
		coins += int(data.get_effects_for_genotype(g).get("coins", 0))
	return coins


# === SPAWNING ===
## Random point inside a circle of radius `radius * radius_factor` around `center`.
static func random_point_in_circle(center: Vector2, radius: float, radius_factor: float, rng: RandomNumberGenerator) -> Vector2:
	var r: float = radius * radius_factor * sqrt(rng.randf())
	var theta: float = rng.randf_range(0.0, TAU)
	return center + Vector2(cos(theta), sin(theta)) * r

static func random_velocity(max_speed: float, rng: RandomNumberGenerator) -> Vector2:
	return Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(0.0, max_speed)

static func edge_spawn_position(center: Vector2, radius: float, rng: RandomNumberGenerator) -> Vector2:
	return center + Vector2.from_angle(rng.randf_range(0.0, TAU)) * radius * EDGE_SPAWN_RADIUS_FACTOR

## Velocity pointing back toward the arena centre, spread within +/- 45 degrees.
static func inward_velocity(position: Vector2, center: Vector2, rng: RandomNumberGenerator) -> Vector2:
	var inward: Vector2 = (center - position).normalized()
	var angle: float = rng.randf_range(-EDGE_SPAWN_SPREAD, EDGE_SPAWN_SPREAD)
	return inward.rotated(angle) * rng.randf_range(EDGE_SPAWN_MIN_SPEED, EDGE_SPAWN_MAX_SPEED)

## True when another endless target may spawn right now.
static func can_spawn_more(alive: int, wanted: int) -> bool:
	return alive < mini(wanted, MAX_TARGETS_ON_SCREEN)
