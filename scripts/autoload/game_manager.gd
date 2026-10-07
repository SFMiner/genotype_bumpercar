extends Node
class_name GameManagerClass

signal request_popup(title: String, body: String)
signal resources_changed(coins: int, energy: float, health: float, goal: int)
signal level_completed
signal game_over
signal round_ended(score: float)

var AudMan : AudioManager = AudioManagerClass.new() 

var level: int = 1
var coins: int = 0
var goal_coins: int = 20

var energy: float = 100.0
var health: float = 100.0
var round_start_energy: float = 100.0
var round_max_score: float = 1.0
var round_start_coins: int = 0
var round_damage_taken: float = 0.0
var round_active: bool = true

# Energy drain params (from GDD)
const PASSIVE_DRAIN_PER_SEC := 0.5
const BASE_MOVEMENT_DRAIN_PER_SEC := 0.8
const HEALTH_BONUS_ON_ADVANCE := 10.0

var seen_traits: Dictionary = {} # trait_key -> bool
var popups_enabled: bool = true

# === LEVEL FLOW ===
## Fresh run starting at `new_level` (menu / debug gate). Also resets tutorial popups.
func reset_for_level(new_level: int) -> void:
	level = maxi(1, new_level)
	seen_traits.clear()
	popups_enabled = true
	health = 100.0
	_reset_level_state()

## Level cleared: next level, coins restart at 0, energy refilled, small health bonus.
func advance_level() -> void:
	level += 1
	health = min(100.0, health + HEALTH_BONUS_ON_ADVANCE)
	_reset_level_state()

## Lost (or manual restart): replay the current level from a clean slate.
func restart_level() -> void:
	health = 100.0
	_reset_level_state()

func _reset_level_state() -> void:
	goal_coins = LevelRules.goal_for_level(level)
	coins = 0
	energy = 100.0
	round_start_energy = energy
	round_max_score = max(1.0, round_start_energy)
	round_start_coins = coins
	round_damage_taken = 0.0
	round_active = true
	emit_signal("resources_changed", coins, energy, health, goal_coins)

func damage_multiplier() -> float:
	# 1.0 + (1 - health/100)*0.5
	return 1.0 + (1.0 - clamp(health, 0.0, 100.0) / 100.0) * 0.5

func apply_energy_drain(is_moving: bool, delta: float) -> void:
	if not round_active:
		return
	var drain := PASSIVE_DRAIN_PER_SEC
	if is_moving:
		drain += BASE_MOVEMENT_DRAIN_PER_SEC * damage_multiplier()
	energy = max(0.0, energy - drain * delta)
	emit_signal("resources_changed", coins, energy, health, goal_coins)
	if energy <= 0.0:
		round_active = false
		emit_signal("game_over")

func begin_round(max_coin_value: int) -> void:
	round_start_coins = coins
	round_start_energy = energy
	round_max_score = max(1.0, float(max_coin_value) + round_start_energy)
	round_damage_taken = 0.0
	round_active = true

func end_round() -> float:
	if not round_active:
		return 0.0
	round_active = false
	var score := 0.0
	if round_max_score > 0.0:
		var round_coins : int = max(0, coins - round_start_coins)
		var numerator := float(round_coins) + energy - round_damage_taken
		score = max(0.0, numerator) / round_max_score
	emit_signal("round_ended", score)
	return score

func apply_effect_from_genotype(genotype: String) -> void:
	var prev_health := health
	var tdate : TraitData = TraitDataClass.new() 
	var effects := tdate.get_effects_for_genotype(genotype)
	if effects.is_empty():
		return

	if effects.has("coins"):
		coins += int(effects["coins"])
		AudMan.play_sfx("coin")
	if effects.has("energy"):
		energy = clamp(energy + float(effects["energy"]), 0.0, 100.0)
		AudMan.play_sfx("energy")
	if effects.has("health"):
		health = clamp(health + float(effects["health"]), 0.0, 100.0)
		AudMan.play_sfx("health")

	if round_active and health < prev_health:
		round_damage_taken += prev_health - health

	emit_signal("resources_changed", coins, energy, health, goal_coins)

	_maybe_popup_for_genotype(genotype)

	if coins >= goal_coins and round_active:
		emit_signal("level_completed")

func _maybe_popup_for_genotype(genotype: String) -> void:
	if not popups_enabled:
		return
	var t_key : TraitData = TraitDataClass.new() 
	var trait_key := t_key.get_trait_key_from_genotype(genotype)
	if seen_traits.get(trait_key, false):
		return

	seen_traits[trait_key] = true
	
	var title := "%s (%s)" % [t_key.get_name_for_trait(trait_key), genotype]
	var body := t_key.get_tutorial_text_for_trait(trait_key)

	emit_signal("request_popup", title, body)

	# If we've seen all 4 traits once, disable popups for this session.
	if seen_traits.size() >= 4:
		popups_enabled = false

func get_repair_cost() -> int:
	# ceil((100 - health) * 0.15)
	return int(ceil((100.0 - clamp(health, 0.0, 100.0)) * 0.15))

func can_afford_repair() -> bool:
	return coins >= get_repair_cost() and health < 100.0

func repair_to_full() -> void:
	var cost := get_repair_cost()
	if cost <= 0:
		return
	if coins < cost:
		return
	coins -= cost
	health = 100.0
	emit_signal("resources_changed", coins, energy, health, goal_coins)
