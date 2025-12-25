# Genotype Bumpers — Game Design Document
## Version 1.0

**Platform:** HTML5 (Chromebook-compatible)  
**Engine:** Godot 4.5  
**Target Audience:** Middle school students (grades 6-8)  
**Genre:** Educational action / resource management  
**Art Style:** Whimsical 2D top-down, circular bumper cars  
**Scope:** 2-3 hand-crafted tutorial levels + procedural endless mode; 10-20 minute sessions

---

## Table of Contents

1. [Core Concept & Educational Goals](#1-core-concept--educational-goals)
2. [Core Gameplay Loop](#2-core-gameplay-loop)
3. [Resources](#3-resources)
4. [Traits & Genotypes](#4-traits--genotypes)
5. [Player Car](#5-player-car)
6. [Target Behavior](#6-target-behavior)
7. [Arena Elements](#7-arena-elements)
8. [Controls & Camera](#8-controls--camera)
9. [Tutorial Flow](#9-tutorial-flow)
10. [Level Progression](#10-level-progression)
11. [UI Elements](#11-ui-elements)
12. [Art & Audio Direction](#12-art--audio-direction)
13. [Technical Architecture](#13-technical-architecture)
14. [Development Plan](#14-development-plan)
15. [Success Criteria](#15-success-criteria)
16. [Future Expansion Hooks](#16-future-expansion-hooks)

---

## 1. Core Concept & Educational Goals

### Executive Summary

Genotype Bumpers is a top-down bumper car action game where players navigate an arena, colliding with floating targets marked by two-letter genotypes (EE, Ee, ee, etc.). Each collision releases an effect — helpful, harmful, or neutral — based on the genotype displayed. The twist: **uppercase (dominant) does not mean "better."**

### Educational Goals

**Primary objective:** Build intuitive understanding of the genotype notation convention:
- Uppercase = dominant allele (expressed when present)
- Lowercase = recessive allele (expressed only when homozygous)
- Dominant ≠ desirable

**Pedagogical approach:** Stealth learning. By placing the notation in a game context completely divorced from biology, students internalize the *convention itself* without the conceptual baggage of thinking "dominant = stronger/better."

**NOT a goal:** This game does not teach genetics, Punnett squares, inheritance, or biology. It only drills the notation system so that when students encounter it in academic contexts, the convention is already second nature.

### Design Philosophy

"Notation boot camp in disguise." The game should be fun enough that students want to play it, fast-paced enough that they must internalize patterns rather than consciously decode each target, and balanced so that chasing uppercase letters is not a winning strategy.

---

## 2. Core Gameplay Loop

1. **Drive** — Player navigates a circular bumper car around the arena using momentum-based physics
2. **Collide** — Bumping into a target releases its genotype effect (energy, coins, damage, healing)
3. **Manage** — Balance three resources: Energy (time), Health (efficiency), Coins (goal + repairs)
4. **Survive** — Energy depletes over time and with movement; health affects energy efficiency
5. **Win** — Reach the coin goal before energy hits zero

**Loss condition:** Energy reaches 0 (unless a target happens to bump into you and restore energy).

**Tension sources:**
- Aggressive play burns energy faster
- Damage creates an efficiency death spiral (damaged car = more energy per movement)
- The "obvious" strategy of hitting uppercase targets backfires for some traits

---

## 3. Resources

| Resource | Range | Gain | Loss | UI Display |
|----------|-------|------|------|------------|
| **Coins** | 0–∞ | D/Dd: +1, dd: +10 | Repairs cost coins | Counter, top-left |
| **Energy** | 0–100 | EE/Ee: + amount | ee: − amount; passive drain; movement drain | Bar, top-center |
| **Health** | 0–100 | HH/Hh: + repair | LL/Ll: lightning damage | Bar, top-right |

### Energy Drain Formula

```
passive_drain_per_second = 0.5
movement_drain_per_second = base_movement_drain * damage_multiplier

damage_multiplier = 1.0 + (1.0 - health / 100) * 0.5
# At 100 HP: 1.0x drain
# At 50 HP: 1.25x drain
# At 0 HP: 1.5x drain (but you're probably dead anyway)
```

### Repair Costs

```
repair_cost = ceil((100 - health) * 0.15)
# 50 HP missing = 8 coins
# 80 HP missing = 12 coins
# Incentivizes waiting until damage is severe, but severe damage hurts efficiency
```

---

## 4. Traits & Genotypes

Four traits at launch, each with a distinct color. All nine genotype combinations per trait:

### Trait Table

| Trait | Color | Dominant (XX) | Heterozygote (Xx) | Recessive (xx) |
|-------|-------|---------------|-------------------|----------------|
| **E**nergy | Green | +15 energy | +15 energy | −10 energy |
| **L**ightning | Yellow | 20 damage | 20 damage | No effect |
| **D**ollar | Gold | +1 coin | +1 coin | +10 coins |
| **H**eal | Pink | +25 health | +25 health | No effect |

### Balance Notes

- **E** and **H**: Dominant = good (reinforces initial assumption)
- **L**: Dominant = bad (subverts assumption)
- **D**: Dominant = worse than recessive (strongly subverts assumption)

This mix ensures students cannot rely on "always hit uppercase" or "always avoid lowercase."

### Genotype Display

Each target displays exactly two letters (e.g., "Ee", "LL", "dd"). Letters are:
- Same font, same size
- Case is the only distinguishing feature
- Color matches the trait

---

## 5. Player Car

### Appearance

Circular bumper car, whimsical style. Top-down view showing:
- Colorful dome/shell
- Small directional indicator (arrow or eyes facing movement direction)
- Visual damage states (scratches, sparks at low health)

### Physics

| Property | Value | Notes |
|----------|-------|-------|
| Mass | 1.0 | Base unit |
| Max speed | 300 px/s | Soft cap via drag |
| Acceleration | 400 px/s² | Responsive feel |
| Drag coefficient | 0.98 | Per-frame multiplier; sliding feel |
| Bounce restitution | 0.8 | Bouncy collisions |
| Angular drag | 0.95 | Gentle rotation settling |

### Damage Effects

| Health Range | Visual | Mechanical |
|--------------|--------|------------|
| 100–76 | Clean | Normal efficiency |
| 75–51 | Light scratches | +10% energy drain |
| 50–26 | Heavy scratches, occasional sparks | +25% energy drain |
| 25–1 | Smoking, sparking | +50% energy drain |
| 0 | Totaled (game over) | — |

---

## 6. Target Behavior

### Appearance

Targets are floating circular objects displaying a two-letter genotype. Each trait has its own color. Targets are slightly smaller than the player car.

### Movement

Targets have independent momentum vectors. On spawn:
- Assign random initial velocity (magnitude 0–100 px/s, random direction)
- Targets bounce off arena walls and each other
- Momentum transfers on collision (elastic collision, equal mass)

This creates emergent chaos: some targets drift lazily, others ricochet rapidly, and clusters form/disperse organically.

### Collision with Player

When player bumps a target:
1. Apply genotype effect immediately
2. Trigger popup (if tutorial popups enabled)
3. Target disappears (clear-the-arena levels) or respawns elsewhere (endless mode)
4. Physics: momentum transfer as normal

### Collision with Other Targets

Targets bounce off each other with momentum transfer. No effect triggered — only player collisions activate effects.

---

## 7. Arena Elements

### Boundaries

Circular arena wall. Both player and targets bounce off it.

### Stationary Bumpers

Fixed circular obstacles scattered in the arena. They:
- Bounce player and targets on collision
- Do not move
- Add tactical complexity (hide behind them, use for trick shots)

Suggested count: 3–5 per arena, placed to create interesting geometry without cluttering.

### Future Elements (not MVP)

- Magnet zones: Pull or push player/targets
- Speed boost pads
- Slow zones

---

## 8. Controls & Camera

### Movement Controls

| Action | Primary | Alternate |
|--------|---------|-----------|
| Accelerate up | W | ↑ |
| Accelerate down | S | ↓ |
| Accelerate left | A | ← |
| Accelerate right | D | → |
| Pause | Escape | P |
| Cheat sheet | Tab | C |

Movement is acceleration-based (not instant velocity). Holding a direction adds force; releasing lets the car coast.

### Camera

- Camera follows player smoothly (lerp-based tracking)
- Zoom via mouse wheel OR keyboard:
  - Zoom in: Q or scroll up
  - Zoom out: E or scroll down
- Zoom range: 0.5x (zoomed out, see more arena) to 2.0x (zoomed in, detail)
- Default zoom: 1.0x

### Pause

Pause freezes all physics and timers. Displays pause menu with:
- Resume
- Restart level
- Repair shop (spend coins to restore health)
- Quit to menu

---

## 9. Tutorial Flow

### First-Time Popups

The first few collisions with each trait trigger an explanatory popup:

**Popup structure:**
```
┌─────────────────────────────────────┐
│  [TRAIT ICON]                       │
│                                     │
│  You hit an [Ee] target!            │
│                                     │
│  E = Energy boost                   │
│  e = Energy drain                   │
│                                     │
│  When E is present, you gain        │
│  energy. You got +15 energy!        │
│                                     │
│  [Press SPACE to continue]          │
│                                     │
│  Tip: Press TAB for the cheat sheet │
└─────────────────────────────────────┘
```

**Popup triggers:**
- First collision with each trait (E, L, D, H) triggers a popup
- Popup pauses the game until dismissed
- After all four traits seen once, popups disabled for that session

### Cheat Sheet Panel

Accessible via Tab/C hotkey. Shows:

```
┌─────────────────────────────────────────────┐
│            GENOTYPE EFFECTS                 │
├─────────────────────────────────────────────┤
│  E/e (Energy)     │  L/l (Lightning)        │
│  EE, Ee: +15      │  LL, Ll: 20 damage      │
│  ee: −10          │  ll: safe               │
├─────────────────────────────────────────────┤
│  D/d (Dollar)     │  H/h (Heal)             │
│  DD, Dd: +1 coin  │  HH, Hh: +25 health     │
│  dd: +10 coins    │  hh: nothing            │
└─────────────────────────────────────────────┘
```

- Overlay, does not pause game (player must manage time)
- Semi-transparent background so player can still see arena
- Dismiss with same hotkey or click

---

## 10. Level Progression

### Level 1: Energy & Dollars (Tutorial)

**Goal:** Collect 20 coins  
**Targets:** Only E and D traits (8–10 targets)  
**Bumpers:** 2 stationary  
**Mode:** Clear-the-arena (targets do not respawn)

**Teaching focus:** 
- Movement controls
- Energy management
- "Wait, dd gives MORE coins?"

### Level 2: Introducing Danger (Tutorial)

**Goal:** Collect 30 coins  
**Targets:** E, D, L, H traits (12–15 targets)  
**Bumpers:** 3 stationary  
**Mode:** Clear-the-arena

**Teaching focus:**
- Lightning hurts
- Healing exists
- All four traits in play

### Level 3+: Endless Mode (Procedural)

**Goal:** Reach coin threshold (scales per level: 50, 75, 100, 150...)  
**Targets:** Spawn continuously; when a target is collected, a new one spawns after brief delay  
**Bumpers:** 4–5 stationary  
**Spawn rules:**
- Max 15 targets on screen
- Spawn at arena edges with random inward velocity
- Trait distribution: roughly equal (25% each), genotype distribution weighted toward heterozygotes (50% Xx, 25% XX, 25% xx)

---

## 11. UI Elements

### HUD (Always Visible)

```
┌─────────────────────────────────────────────┐
│  🪙 42          [████████░░] ⚡          ❤️ 78  │
│  Goal: 100      Energy: 65                  │
└─────────────────────────────────────────────┘
```

- **Coins** (top-left): Current / Goal
- **Energy** (top-center): Bar + numeric
- **Health** (top-right): Bar + numeric, changes color as damage increases

### Pause Menu

- Resume
- Restart Level
- Repair Shop → sub-menu showing cost and health preview
- Settings → volume, controls reminder
- Quit to Main Menu

### Main Menu

- Play (level select or continue)
- How to Play (shows controls + concept)
- Settings
- Credits

### Repair Shop (Pause Sub-Menu)

```
┌─────────────────────────────────┐
│         REPAIR SHOP             │
│                                 │
│  Current Health: 45/100         │
│  Repair Cost: 8 coins           │
│  Your Coins: 42                 │
│                                 │
│  [REPAIR]      [CANCEL]         │
└─────────────────────────────────┘
```

Repair restores to 100 HP instantly.

---

## 12. Art & Audio Direction

### Visual Style

- **Perspective:** Top-down
- **Aesthetic:** Whimsical, colorful, arcade
- **Player car:** Circular bumper car with dome, eyes or arrow for direction
- **Targets:** Floating circles/bubbles with genotype text
- **Arena:** Circular floor with subtle pattern, solid boundary wall

### Color Palette

| Element | Color | Hex |
|---------|-------|-----|
| Energy (E) | Green | #4CAF50 |
| Lightning (L) | Yellow | #FFEB3B |
| Dollar (D) | Gold | #FFC107 |
| Heal (H) | Pink | #E91E63 |
| Player car | Blue | #2196F3 |
| Arena floor | Dark gray | #424242 |
| Bumpers | Orange | #FF5722 |
| Walls | Dark blue | #1A237E |

### Audio

| Sound | Trigger |
|-------|---------|
| Engine hum | Continuous, pitch scales with speed |
| Bump (soft) | Player hits target |
| Bump (hard) | Player hits wall or bumper |
| Coin collect | D/d trait collected |
| Energy up | E trait (gain) |
| Energy down | e trait (drain) |
| Zap | L trait (damage) |
| Heal chime | H trait (repair) |
| Warning beep | Energy or health below 25% |
| Level complete | Goal reached |
| Game over | Energy hits 0 |

**Music:** Upbeat, arcade-style loop. Tempo could increase as energy drops (stretch goal).

---

## 13. Technical Architecture

### Project Structure

```
res://
├── scenes/
│   ├── main/
│   │   ├── main_menu.tscn
│   │   ├── game.tscn
│   │   └── pause_menu.tscn
│   ├── player/
│   │   └── player_car.tscn
│   ├── targets/
│   │   └── target.tscn
│   ├── arena/
│   │   ├── arena.tscn
│   │   └── bumper.tscn
│   └── ui/
│       ├── hud.tscn
│       ├── popup.tscn
│       └── cheat_sheet.tscn
├── scripts/
│   ├── autoload/
│   │   ├── game_manager.gd
│   │   ├── trait_data.gd
│   │   └── audio_manager.gd
│   ├── player/
│   │   └── player_car.gd
│   ├── targets/
│   │   └── target.gd
│   └── ui/
│       ├── hud.gd
│       └── popup.gd
├── assets/
│   ├── sprites/
│   ├── audio/
│   └── fonts/
└── data/
    └── levels.json
```

### AutoLoad Singletons

| Singleton | Responsibility |
|-----------|---------------|
| `GameManager` | Game state, level tracking, pause, scoring |
| `TraitData` | Genotype definitions, effect values, colors |
| `AudioManager` | Sound playback, music control |

### Key Scenes

**game.tscn (Main gameplay scene)**
```
Game (Node2D)
├── Arena (StaticBody2D + CollisionShape2D)
│   └── Bumpers (StaticBody2D children)
├── PlayerCar (RigidBody2D)
├── Targets (Node2D container)
│   └── [Target instances spawned here]
├── Camera2D (follows player)
└── UILayer (CanvasLayer)
    ├── HUD
    ├── PauseMenu
    ├── Popup
    └── CheatSheet
```

### Export Settings

| Setting | Value |
|---------|-------|
| Target | HTML5 |
| Resolution | 1280x720 |
| Stretch mode | canvas_items |
| Stretch aspect | keep |
| Texture filter | Nearest (if pixel art) or Linear |
| Physics ticks | 60 |

---

## 14. Development Plan

| Phase | Goal | Deliverables | MVP? |
|-------|------|--------------|------|
| **1. Foundation** | Project setup, core physics | Player car with movement, arena with walls, basic camera | Pre-MVP |
| **2. Targets** | Target system complete | Target spawning, collision detection, genotype effects | Pre-MVP |
| **3. Resources** | All resources functional | Energy drain, health/damage, coins, repair shop | MVP |
| **4. Tutorial** | Learning scaffolding | Popups, cheat sheet, tutorial levels | MVP |
| **5. Endless Mode** | Procedural levels | Spawn system, scaling goals | MVP |
| **6. Polish** | Juice and feel | Audio, visual feedback, damage states | Post-MVP |
| **7. Balance** | Playtest and tune | Adjust values, pacing, difficulty curve | Post-MVP |

**Estimated timeline:** 3-4 weeks to MVP, 1-2 additional weeks for polish.

---

## 15. Success Criteria

### Technical

- [ ] Runs at 60 FPS on Chromebook
- [ ] Web export loads in <5 seconds
- [ ] No physics glitches (tunneling, stuck states)
- [ ] Pause works correctly (freezes all systems)

### Educational

- [ ] Students stop assuming uppercase = better within 5 minutes of play
- [ ] Students can predict effects from genotypes without cheat sheet after ~10 minutes
- [ ] The game is fun enough that students ask to play again

### Gameplay

- [ ] Controls feel responsive and satisfying
- [ ] Bumper car physics feel bouncy and fun
- [ ] Resource tension creates meaningful decisions
- [ ] Clear feedback on all collisions and effects

---

## 16. Future Expansion Hooks

### New Traits (Post-MVP)

| Trait | Dominant | Recessive | Notes |
|-------|----------|-----------|-------|
| **T**oxin / **t**herapy | T = 15 damage | t = 15 heal | Inverts H pattern |
| **S**low / **s**peed | S = slow player | s = speed boost | Temporary effect |
| **M**agnet | M = attract targets | m = repel targets | Area effect |

### Gameplay Additions

- Magnet/gravity zones in arena
- Power-ups (shield, temporary invincibility)
- Time attack mode
- Multiplayer arena (competitive or cooperative)
- Level editor for custom challenges

### Educational Extensions

- "Predict mode": Show genotype, player guesses effect before collision
- Score tracking with classroom leaderboard
- Post-game quiz integration

---

*End of GDD v1.0*
