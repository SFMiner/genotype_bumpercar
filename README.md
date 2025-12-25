# Genotype Bumpers (Godot 4.5)

This is a playable project implementing the core loop described in your GDD.

## What's included
- Top-down bumper-car-ish movement (RigidBody2D impulse steering)
- Circular arena wall + 3 fixed bumpers
- Floating targets labeled with **two-letter genotypes** (Ee / dd / LL / etc.)
- 3 resources: **Coins**, **Energy**, **Health**
- Energy drains over time + extra drain while moving (worse when damaged)
- Genotype effects per trait: **E**nergy, **L**ightning, **D**ollars, **H**eal, **T**oxin/Therapy, **X**plosive
- Tutorial popups (first time you hit each trait, pauses the game)
- End-of-round popup with star rating
- Cheat sheet overlay (TAB or C, does *not* pause)
- Pause menu (ESC) with repair-to-full shop (coins-based)

## Controls
- Move: WASD / Arrow keys
- Pause: ESC (or P)
- Cheat sheet: TAB (or C)
- Zoom: Q / E
- End round: set `end_round` in the Input Map

## Quick start
1. Unzip.
2. Open the folder in Godot 4.5.
3. Press Play.

## Scoring
Final score = (coins collected in the round + time left - damage taken) / max score  
Max score = (total possible coins from Dollar targets) + starting timer.

## Notes / next obvious upgrades
- Add SFX and juice (AudioManager is stubbed).
- Give targets "bubble" motion variety (wander forces, not just initial velocity).
- Add proper level progression (Level complete -> next).
