# Genotype Bumpers (Godot 4.5)

Top-down bumper-car game that drills **genotype notation only** (Ee / dd / LL). It deliberately
does NOT teach inheritance, Punnett squares or biology: never add breeding or a genetics engine.
Source of truth: `docs/genotype_bumpers_gdd.md`; feature checklist: `README.md`.

## Commands (run from this folder)
- Tests: `../Godot_v4.5-stable_win64.exe --headless --path . --script tests/test_level_rules.gd` or `./tests/run_all_tests.sh`
- Editor scan (registers new `class_name`s; run after adding scripts): `../Godot_v4.5-stable_win64.exe --headless --path . --editor --quit-after 250`
- Screenshot gate (NOT headless): `GB_SHOT=<png> GB_LEVEL=<n>` starts that level, runs ~2 s, saves a viewport PNG and quits.

## Architecture
- Level/spawn rules live in `scripts/rules/level_rules.gd` (`LevelRules`, pure, unit-tested). `game.gd` reads them and builds bumpers/targets in code (no bumpers in `game.tscn`).
- `GameManager` (autoload) owns `level`, resources and `reset_for_level` / `advance_level` / `restart_level`.
- Pause is `get_tree().paused`; new moving things must be normal (pausable) nodes, and timers use `create_timer(t, false)`.
- Only E, L, D, H spawn (GDD). T and X exist in `TraitData` but are unused; add them via `LevelRules.ENDLESS_TRAITS`.

## Conventions
- Tabs, full type hints, no `:=` on untyped RHS, `x if c else y`, `# === SECTION ===` headers.
- Code-built UI over hand-edited .tscn; .tscn can't hold comments; Control children of containers need `layout_mode = 2`.
- `.godot/` is gitignored (editor cache); `.gitattributes` forces LF.
- Clear levels weight Dollar targets and add extras to make goals reachable, but zygosity is dealt from a 25/50/25 bag. Never convert targets to `dd`: heterozygotes are the core of the drill.
