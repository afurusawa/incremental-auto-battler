# Lane battle, inspection, and hero attack orders

Blue allies and red enemies advance and fight automatically. The cyan hero attacks through its chosen WASD target, a direct right-click order, or attack-move. A gold ring marks the attack target; a blue ring marks inspection. The inspector includes name, type, team, current/max health, and defined combat stats.

## Sub-features

- `combat-wasd-target`: left-click a visible enemy at any distance; attack within 7.5m while moving, retain through range loss, and never chase or acquire another target automatically.
- `combat-inspect`: left-click inspects independently of the attack order. Ally or empty-ground inspection preserves the WASD target; Right-click mode left-click only inspects.
- `combat-picking`: body and circular 0.9m footprint accept inspection and enemy commands. Body hits beat footprints; overlapping bodies choose the frontmost, overlapping footprints the nearest center. Hidden units do not intercept clicks.
- `combat-direct-order`: right-click an enemy to pursue and attack in range. Death or a gameplay visibility break clears pursuit; off-screen alone does not.
- `combat-ground-move`: ordinary right-click ground moves without attacking encountered enemies.
- `combat-attack-move`: A then ground click follows a route, pauses for the first enemy entering range (nearest if several), and resumes after death or range loss. A then enemy click gives a direct order. Escape cancels armed A; right-click replaces it with the contextual command.
- `combat-timing`: both modes use 25 damage, a 1.2s attack-start interval, and a default 0.15s wind-up. Movement and orders cannot shorten the interval; WASD movement preserves wind-up. A gold flash and projectile show release.
- `combat-windup-tuning`: Wind-up accepts 0.00-1.20s in 0.01s steps. Edits affect new attacks, preserve pending preparation, and survive restart/mode changes. Reset or reopening restores 0.15s. Enter exits editing without restarting.
- `combat-waves`: three troops per team arrive after 2s, then every 10s. They advance, fight, spread apart, and damage the opposing base. The hero passes through troops.
- `combat-ranged-threat`: the opening wave adds a pink Bombardier. Its red circle marks where standing at impact deals damage. Basic attacks can kill it, and a later wave replaces it. Restart clears pending warnings.
- `combat-bases-outcome`: bases begin at 2200 health. Enemy-base destruction wins; home-base destruction loses. The result and simulation freeze until restart.
- `combat-hero-respawn`: hero starts at 150 health. Defeat clears actions and hides the body for 4s; army and clock continue. Full-health respawn returns the hero to the home starting ring.
- `combat-battle-hud`: base/hero health, clock, wave number, next wave, troop count, respawn countdown, and outcome remain visible. Restart resets the battle while retaining wind-up tuning.

## Native Windows journey

Run `python3 .agents/skills/verify-game/scripts/verify_game.py` on an unlocked desktop with its owned 1152x720 window foreground. It uses OS input and observes pixels; inspect HUD text separately.

- `18-combat-*-idle.png`: no hero attack target after restart. Army damage later does not establish a hero attack.
- Enemy base body is at `(576,192)`. WASD click targets at any range; W enters range. In Right-click mode left-click only inspects, then right-click pursues. The `*-active`, `*-ally-inspection`, and `*-damage` frames show movement, targeting, Home-base inspection, and combat feedback.
- `18-combat-click-*`: ordinary ground movement, A-ground, A-enemy, Escape, and right-click replacement exercise separate orders.
- `18-lane-first-wave.png`: the helper locates moving red and blue bodies. It clicks an enemy troop then an ally for inspection. `18-lane-later-wave.png` shows another wave. Inspect health and troop fighting.
- `18-lane-hero-defeated`, `18-lane-respawn-wait`, and `18-lane-respawned`: stand at the enemy wave entry, disappear on defeat, and return home while the army continues. Match images to zero health, countdown, and continuing clock; temporary white damage flashes and crowd occlusion can also hide cyan pixels.
- `19-windup-*`: edit at `(1000,312)`, confirm 0.40s, restart, change modes, reset at `(990,362)`. Inspect field and header.
- `20-picking-*`: `(597,208)` is inside the enemy base footprint and outside its body. Exercise WASD, inspection, direct right-click, and A-click. `(610,208)` is outside and remains ground.

## Controlled scene fixtures and shared rules

Run `python3 .agents/skills/verify-game/scripts/verify_game.py --scene-fixtures` separately after the native journey. It runs `game/tests/test_lane_scene.gd` with rendering and engine-injected input. Explicit fixtures set a nearly destroyed enemy base, put a spawned attacker at a vulnerable hero, and put a spawned enemy near a nearly destroyed home base. These reach victory, respawn, defeat, and restart reliably; they do not prove natural battle duration or balance. PNGs go under `.scratch/lane-scene/`; the wrapper preserves its log and result.

`python3 scripts/test_game.py` exercises shared rules, crowded picking, scene/HUD integration, layout, and fresh launch. Quiet checkpoint-two fixtures preserve inherited commands; lane scenarios cover spawned troops and bases. The controlled scene runner also executes headlessly there. Exact cadence, visibility invalidation, wave timing, and pending-action clearing are rule assertions, not pixel measurements.

The fixture runner also plays Burst in both modes. Inspect frames 07 through 10 for the red out-of-range circle, valid blue circle, gold impact, and cooldown. The check log covers Q, Escape, contextual right-click, both Q/A sequences, ground placement over unit bodies and footprints, movement during casts, restart, and Wind-up input. The shared rules check exact damage and cooldown. Run `python3 scripts/test_game.py --prove-failure` to exercise the deliberate failing assertion and expect exit code 1.

The same fixtures play Rally in both modes. Inspect frames 11 and 12 for the green ground preview and the markers above protected troops. The checks cover E/Q/A replacement, Escape, both contextual right-click orders, invalid range, ability placement over an allied body or footprint, ordinary ally inspection, and restart with tuned wind-up. The shared rules check troop eligibility, damage before and after expiry, and both cooldowns through defeat and respawn.

Inspect frames 13 and 14 for the active Bombardier warning and the hero outside the circle before impact. These controlled fixtures exercise Bombardier footprint commands, WASD fire during a dodge, and a right-click ground escape followed by a direct attack. Compare the 0.15s and 0.40s hero wind-up settings against the shared 1.25s warning. The lane scenarios check standing damage, avoidance, attacker death, replacement, and restart.

Human judgement must establish control comfort, readable crowding, hero influence, and suitable balance. Performance is not measured by these journeys.
