extends SceneTree
## Run: ../Godot_v4.5-stable_win64.exe --headless --path . --script tests/test_level_rules.gd

const Rules: GDScript = preload("res://scripts/rules/level_rules.gd")

var passed: int = 0
var failed: int = 0

func check(cond: bool, name: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", name)

func _init() -> void:
	test_level_configs()
	test_endless_thresholds()
	test_genotype_distribution()
	test_heterozygote_order()
	test_clear_levels_winnable()
	test_spawn_helpers()
	print("Test Results: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func test_level_configs() -> void:
	var c1: Dictionary = Rules.get_config(1)
	check(c1["goal_coins"] == 20, "L1 goal 20")
	check(c1["traits"] == ["E", "D"], "L1 traits E,D only")
	check(c1["min_targets"] == 8 and c1["max_targets"] == 10, "L1 8-10 targets")
	check(c1["bumper_count"] == 2, "L1 2 bumpers")
	check(not c1["endless"], "L1 clear-the-arena")

	var c2: Dictionary = Rules.get_config(2)
	check(c2["goal_coins"] == 30, "L2 goal 30")
	check(c2["traits"] == ["E", "D", "L", "H"], "L2 traits")
	check(c2["min_targets"] == 12 and c2["max_targets"] == 15, "L2 12-15 targets")
	check(c2["bumper_count"] == 3, "L2 3 bumpers")
	check(not c2["endless"], "L2 clear-the-arena")

	var c3: Dictionary = Rules.get_config(3)
	check(c3["endless"], "L3 endless")
	check(c3["goal_coins"] == 50, "L3 goal 50")
	check(c3["bumper_count"] == 4, "L3 4 bumpers")
	check(c3["traits"].size() == 4, "L3 four traits")
	check(c3["max_on_screen"] == 15, "L3 max 15 on screen")
	check(c3["respawn_delay"] > 0.0, "L3 respawn delay")
	var c4: Dictionary = Rules.get_config(4)
	check(c4["endless"] and c4["bumper_count"] == 5, "L4 endless with 5 bumpers")
	for lv: int in range(1, 12):
		var cfg: Dictionary = Rules.get_config(lv)
		check(cfg["max_targets"] <= 15, "L%d never above 15 targets" % lv)
		check(cfg["bumper_positions"].size() == cfg["bumper_count"], "L%d bumper positions match count" % lv)
	check(Rules.get_config(0)["level"] == 1, "level 0 clamps to 1")

func test_endless_thresholds() -> void:
	var expected: Array[int] = [50, 75, 100, 150, 200, 250, 300]
	for i: int in range(expected.size()):
		check(Rules.endless_goal(3 + i) == expected[i], "endless goal level %d" % (3 + i))
		check(Rules.goal_for_level(3 + i) == expected[i], "goal_for_level %d" % (3 + i))
	check(Rules.goal_for_level(1) == 20 and Rules.goal_for_level(2) == 30, "tutorial goals")
	check(Rules.is_endless(3) and not Rules.is_endless(2), "is_endless boundary")

func test_genotype_distribution() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 12345
	var traits: Array[String] = ["E", "L", "D", "H"]
	var n: int = 10000
	var homo_dom: int = 0
	var hetero: int = 0
	var homo_rec: int = 0
	var by_trait: Dictionary = {"E": 0, "L": 0, "D": 0, "H": 0}
	for i: int in range(n):
		var g: String = Rules.draw_genotype(traits, rng)
		check(g.length() == 2, "genotype has two letters")
		by_trait[g[0].to_upper()] += 1
		if g[0] == g[1] and g[0] == g[0].to_upper():
			homo_dom += 1
		elif g[0] == g[1]:
			homo_rec += 1
		else:
			hetero += 1
	check(absf(float(homo_dom) / n - 0.25) < 0.03, "XX about 25%% (%d)" % homo_dom)
	check(absf(float(hetero) / n - 0.50) < 0.03, "Xx about 50%% (%d)" % hetero)
	check(absf(float(homo_rec) / n - 0.25) < 0.03, "xx about 25%% (%d)" % homo_rec)
	for k: String in by_trait:
		check(absf(float(by_trait[k]) / n - 0.25) < 0.03, "trait %s about 25%%" % k)
	# Same seed gives the same sequence.
	var a: RandomNumberGenerator = RandomNumberGenerator.new()
	var b: RandomNumberGenerator = RandomNumberGenerator.new()
	a.seed = 7
	b.seed = 7
	check(Rules.draw_genotype(traits, a) == Rules.draw_genotype(traits, b), "seeded draw repeatable")

func test_heterozygote_order() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 99
	var traits: Array[String] = ["E", "D"]
	var bad: int = 0
	for i: int in range(2000):
		var g: String = Rules.draw_genotype(traits, rng)
		if g[0] != g[1] and g[0] == g[0].to_lower():
			bad += 1
	check(bad == 0, "heterozygotes always dominant first (eE never drawn)")

func test_clear_levels_winnable() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2024
	var data: TraitDataClass = TraitDataClass.new()
	for lv: int in [1, 2]:
		var cfg: Dictionary = Rules.get_config(lv)
		var short: int = 0
		for i: int in range(200):
			var count: int = Rules.roll_target_count(cfg, rng)
			check(count >= cfg["min_targets"] and count <= cfg["max_targets"], "L%d count in range" % lv)
			var gs: Array[String] = Rules.draw_level_genotypes(cfg, count, rng)
			var coins: int = 0
			for g: String in gs:
				coins += int(data.get_effects_for_genotype(g).get("coins", 0))
				check(cfg["traits"].has(g[0].to_upper()), "L%d genotype %s uses allowed trait" % [lv, g])
			if coins < cfg["goal_coins"]:
				short += 1
		check(short == 0, "L%d arena always holds enough coins for the goal" % lv)
	data.free()

	# The coin top-up must not bend the 25/50/25 zygosity split (the notation drill relies on
	# heterozygotes being common), and must not flood the arena.
	for lv: int in [1, 2]:
		var cfg: Dictionary = Rules.get_config(lv)
		var hom_dom: int = 0
		var het: int = 0
		var total: int = 0
		var biggest: int = 0
		var sizes: int = 0
		for i: int in range(2000):
			var gs: Array[String] = Rules.draw_level_genotypes(cfg, Rules.roll_target_count(cfg, rng), rng)
			biggest = maxi(biggest, gs.size())
			sizes += gs.size()
			for g: String in gs:
				total += 1
				if g[0] != g[1]:
					het += 1
				elif g[0] == g[0].to_upper():
					hom_dom += 1
		var p_het: float = float(het) / float(total)
		var p_dom: float = float(hom_dom) / float(total)
		print("  L%d: avg %.1f targets (max %d), XX %.3f, Xx %.3f" % [lv, float(sizes) / 2000.0, biggest, p_dom, p_het])
		check(absf(p_het - 0.5) < 0.03, "L%d clear-level draws keep ~50%% heterozygotes (%.3f)" % [lv, p_het])
		check(absf(p_dom - 0.25) < 0.03, "L%d clear-level draws keep ~25%% XX (%.3f)" % [lv, p_dom])
		check(biggest <= 24, "L%d arena never exceeds 24 targets (max %d)" % [lv, biggest])

func test_spawn_helpers() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var center: Vector2 = Vector2(640.0, 400.0)
	var ok_edge: bool = true
	var ok_inward: bool = true
	for i: int in range(500):
		var p: Vector2 = Rules.edge_spawn_position(center, 360.0, rng)
		var r: float = p.distance_to(center)
		if absf(r - 360.0 * Rules.EDGE_SPAWN_RADIUS_FACTOR) > 0.01:
			ok_edge = false
		var v: Vector2 = Rules.inward_velocity(p, center, rng)
		if v.dot(center - p) <= 0.0 or v.length() < Rules.EDGE_SPAWN_MIN_SPEED - 0.01 or v.length() > Rules.EDGE_SPAWN_MAX_SPEED + 0.01:
			ok_inward = false
		var q: Vector2 = Rules.random_point_in_circle(center, 360.0, 0.8, rng)
		check(q.distance_to(center) <= 360.0 * 0.8 + 0.01, "random point inside circle")
		check(Rules.random_velocity(100.0, rng).length() <= 100.0 + 0.01, "initial speed within 0-100")
	check(ok_edge, "edge spawns sit on the rim")
	check(ok_inward, "edge spawn velocity points inward at 40-100 px/s")
	check(Rules.can_spawn_more(14, 20), "can spawn below cap")
	check(not Rules.can_spawn_more(15, 20), "cannot exceed 15 on screen")
	check(not Rules.can_spawn_more(10, 10), "does not exceed wanted count")
