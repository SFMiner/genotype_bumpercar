# Genotype Bumpers (Godot 4.5)

Top-down bumper-car game that drills two-letter genotype notation (Ee / dd / LL ...).
Design source of truth: `docs/genotype_bumpers_gdd.md`. It does not teach inheritance or Punnett squares.

## Feature checklist
- [x] Bumper-car movement (RigidBody2D impulse steering), circular arena wall, stationary bumpers
- [x] Floating targets labeled with two-letter genotypes (heterozygotes always dominant-first: "Ee")
- [x] Resources: Coins, Energy, Health; passive + movement drain scaled by damage
- [x] Trait effects: Energy, Lightning, Dollar, Heal (GDD); Toxin/Therapy and Explosive exist in `TraitData` but are not spawned
- [x] Tutorial popups (first hit of each trait, pauses the game); cheat sheet overlay (TAB / C)
- [x] Pause menu (ESC / P) with repair-to-full shop; Restart resets the current level
- [x] Level 1: E + D only, 8-10 targets, goal 20, 2 bumpers, clear-the-arena
- [x] Level 2: E, D, L, H, 12-15 targets, goal 30, 3 bumpers, clear-the-arena
- [x] Level 3+ endless: goals 50, 75, 100, 150, then +50; max 15 targets; edge spawns with inward velocity after a short delay; 4-5 bumpers; 25% XX / 50% Xx / 25% xx
- [x] Level complete popup (stars) advances to the next level; running out of energy restarts the current level
- [x] HUD shows level number, coins and coin goal
- [x] Target wander forces (bubble-like drift, frame-rate independent, frozen by pause)
- [x] Pure rules script `scripts/rules/level_rules.gd` + tests
- [ ] Sound effects and juice (AudioManager is stubbed)
- [ ] Player damage visuals, health 0 = game over (GDD section 5)
- [ ] Camera follows the player, mouse-wheel zoom (GDD section 8)
- [ ] Main menu level select / How to Play / Settings / Credits
- [ ] Trait colors per GDD palette (Energy green, Lightning yellow, Dollar gold, Heal pink)
- [ ] Energy/Health bar textures (the bars are currently invisible; numbers show)
- [ ] Web export

## Controls
- Move: WASD / Arrow keys
- Pause: ESC (or P)
- Cheat sheet: TAB (or C)
- Zoom: Q / E
- Debug: `end_round` input action ends the round immediately

## Quick start
1. Open the folder in Godot 4.5 and press Play.
2. Tests: `./tests/run_all_tests.sh` (set `GODOT=../Godot_v4.5-stable_win64.exe`).

## Scoring (end-of-level stars)
Score = (coins gained this level + energy left - damage taken) / (coins available + 100).
Coins reset to 0 each level; energy refills; health carries over (+10 on advancing).

## Notes
- Clear-the-arena levels top up the arena with `dd` targets so the goal is always reachable (an even trait mix almost never holds 30 coins).
