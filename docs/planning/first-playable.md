# First playable milestone plan

Status: milestone scope and seven delivery checkpoints are confirmed and published. Checkpoints 1 and 2 are implemented. Checkpoints 3–7 remain planned.

Published specification: [First playable: solo lane battle and movement comparison](https://github.com/afurusawa/incremental-auto-battler/issues/1). The tracker issue is the delivery specification; this document retains the planning context.

## Purpose

Test whether controlling a hero changes an army battle's outcome, and compare WASD with right-click movement under the same combat rules. The goal is to approximate the idea, feel, and mechanics before investing in polish or progression.

## Hero controls

The player directly moves one hero. Ordinary troops move and fight automatically. Direct troop commands are outside the first playable.

The first playable uses keyboard and mouse with a fixed elevated camera. WASD is the provisional starting movement scheme. Both WASD and right-click movement must be available for comparison before choosing a lasting scheme.

## Basic attacks

The prototype hero has ranged basic attacks, with different orders for each movement mode. In WASD mode, left-clicking a visible enemy both inspects it and sets it as the attack target, at any distance. The hero attacks that target whenever it is in range, including while moving. It keeps the target through range loss until the enemy dies or the player clicks another enemy. It never chases or automatically picks a new target. Left-clicking an ally only inspects it; left-clicking empty ground clears inspection without changing the attack target. Right-click has no command in WASD mode; A still moves left.

In right-click mode, left-click only inspects a visible unit. Right-clicking an enemy gives a direct attack order: the hero pursues it, stops at attack range, and attacks automatically. If the enemy moves out of range while it remains gameplay-visible, the hero follows again. Death or a gameplay visibility break clears the order and stops the hero; it does not resume when visibility returns. Camera-edge or off-screen position alone does not break visibility. Right-clicking ground gives a move order and never attacks enemies along that route. Pressing A arms one left-click: ground gives an attack-move order, which pauses to attack the nearest visible enemy in range and resumes the route after the enemy dies or leaves range; an enemy gives a direct attack order. Escape cancels the armed A command, while right-click cancels it and performs the ordinary right-click command. A is an attack command only in right-click mode.

Both modes share a default 0.15-second wind-up, a 1.2-second interval between attack starts, and 25 damage. An on-screen numeric field allows wind-up tuning from 0.00 to 1.20 seconds in 0.01-second steps, with a reset to 0.15s. Edits apply to newly started attacks and survive restarts and mode changes during the session; reopening the game restores the default. An attack already preparing keeps its release schedule. Movement and order changes cannot shorten the interval; WASD movement does not cancel an attack wind-up. Left-click inspection shows unit name, type, team, and current/max health. Add damage, range, and interval when those stats are defined for the inspected unit.

Unit clicks accept the model body and a circular ground footprint with a 0.9m radius matching the blue ring. The footprint remains active when the ring is hidden. Inspection, right-click attacks, and A-click attacks use the same picking rule: direct body hits take priority, overlapping bodies choose the frontmost hit, and overlapping footprints choose the nearest center on the ground. Invisible units do not intercept clicks. This changes click tolerance without changing attack range or movement collision.

## Active abilities

The hero starts with two fixed active abilities in both movement modes:

- Q selects burst, an aimed attack that damages enemies around the selected point.
- E selects rally, a ground-targeted ability that temporarily reduces damage taken by allied troops around the selected point.

Selecting an ability shows a preview of its affected area. Left-click confirms its placement instead of selecting a basic attack target. Pressing the ability key alone does not cast it.

Escape or right-click cancels targeting without consuming a cooldown. In right-click movement mode, that right-click also gives the contextual command: a ground move or a direct enemy attack using the shared picking rule. When abilities arrive, their preview and A attack-move are mutually exclusive; the newest command replaces the other without spending a cooldown. A remains left movement in WASD. During an ability preview, clicking a unit body or enlarged footprint confirms placement at the pointer's ground location instead of inspecting or targeting the unit.

An out-of-range location is visibly invalid. Clicking there keeps the preview open, consumes no cooldown, and does not make the hero walk into casting range.

Aiming and casting preserve movement. WASD remains usable while aiming. In right-click movement mode, the hero continues toward the last destination while the player aims. A valid confirmed cast activates immediately, without a casting delay or movement stop. Basic attack orders retain the mode-specific behavior above.

Acquiring abilities, four active ability slots, and a rebinding menu are outside the first playable.

## Battle and defeat

The battle has one short, broad lane between two bases. Both bases spawn small melee waves on a fixed schedule. Troops advance and fight automatically, spreading out enough to make combat readable. The hero can pass through troops. The ground is open, keeping crowd blocking and terrain navigation outside this first movement comparison.

The enemy maintains one ranged attacker with a clearly marked attack for the hero to dodge. If killed, it is replaced on a later wave. Destroying the enemy base wins, and losing the player's base loses. Enemy heroes, towers, and branching paths are outside the first playable.

Hero defeat causes a short respawn delay while the army continues fighting. Battle and cooldown timers keep running during the delay. The hero returns at the player's base with full health. Hero defeat alone does not end the attempt.

The first playable must test whether the player's decisions during combat can change the battle's outcome. Replaying the same starting situation with different decisions should help the player understand why the result changed. Progression carried between runs is deferred from the first playable.

The first playable supports one player. Two-player cooperative play is deferred.

## Presentation and tuning

Use simple 3D shapes with distinct teams and readable health, attack releases, ability effects, cooldowns, and enemy warnings. Aim for a battle lasting a few minutes with a few dozen troops visible. Damage, wave sizes, spawn intervals, cooldowns, and other numerical balance values may be adjusted through tuning within this scope. This is not the large-army performance experiment.

Steering around enemy attacks while aiming abilities is a meaningful part of combat. Threats should be occasional and clearly signaled, leaving time to watch the army.

## Control comparison and playtesting

Choose a movement mode and restart the same battle to compare WASD and right-click movement. Keep forces, attack timing, abilities, and starting positions identical. Test target inspection, attacking while moving, direct pursuit, attack-move, dodging marked attacks, and placing abilities while moving. Separately, check whether useful intervention saves troops and changes the battle's outcome. The user's playtesting determines the preferred controls.

Polished movement is not a prerequisite for this experiment, and the control comparison should account for that limit. A preferred movement scheme may remain undecided after early playtesting if more refinement is needed to judge it fairly.

## Planned verification

Automated scenarios, the fresh-launch check, the layout check, and rendered interaction have been completed for checkpoints 1 and 2. Human playtesting has not been done. The checks below for checkpoints 3–7 are planned for future implementation.

Automated scenarios should exercise the same battle rules used by the playable scene. They should check no target acquisition while idle, mode-specific inspection and targeting, movement during a selected attack, direct target pursuit and invalidation, ordinary movement without attacks, attack-move pause/resume and target choice, shared cadence, and restart state. They should also check valid ability effects and cooldowns, cancellation and invalid targeting, wave spawning, ranged-attacker replacement, hero respawn, and base victory and defeat.

Rendered interaction should verify both movement modes, unit details, target rings, WASD attacks while moving, right-click pursuit, plain movement, attack-move, cancellation, and later ability previews and click confirmation. Health, attack releases, targeting, cooldowns, and enemy warnings must be readable in the scene.

Human playtesting should compare the same battle in both movement modes and compare useful hero intervention with little or no intervention. Record whether troops survive longer, the army advances, and base damage or the battle result changes. Human judgement is needed for target selection, pursuit, attack-move, dodging, aiming comfort, and whether the hero's influence is understandable.

Follow the repository workflow after the first runnable slice: create the project-owned verification skill from the real launch and interaction paths, prove one feature end to end, and preserve evidence under `.scratch/`. Report automated checks, rendered interaction, human playtesting, and any performance measurements separately. This prototype does not establish large-army performance requirements.

## Deferred game decisions

In the intended game, the hero gains abilities during a run, and those acquired abilities reset when the run ends. How abilities are acquired and whether a run contains one battle or several remain open.

The user is considering meta-progression, meaning progress retained across runs, but has not decided whether the wider game should include it or what form it would take. Deferring it from the first playable does not reject it for the wider game.

Four active ability slots and bindings such as QWER or QERF remain future possibilities. The prototype uses Q and E in both movement modes.

Cooperative play, enemy heroes, additional lanes and structures, crowd blocking, polished assets and animation, and large-army benchmarking are outside this milestone.

## Approved delivery checkpoints

Each checkpoint delivers a complete behavior the user can try in the running prototype. Each should fit a bounded implementation ticket and include its relevant automated checks and rendered interaction evidence. The numbered order is a recommended delivery sequence; the blockers describe the actual prerequisites.

### 1. Move the hero and restart the scene

Blocked by: none.

Deliver a runnable 3D scene with the fixed elevated camera, visible hero, both movement modes, and a way to restart from the same starting position. This is the first opportunity to try movement, before combat exists.

Completion evidence: move the hero with WASD, restart in right-click mode, move to a clicked location, and restart again with no leftover movement order. After this first runnable slice, create the repository's project-owned verification skill from these real launch and interaction paths and prove movement and restart end to end.

### 2. Attack and move in both control modes

Blocked by: checkpoint 1, Move the hero and restart the scene.

Deliver mode-specific attack orders, unit inspection, readable health and shot release, and shared attack timing. In WASD mode, selecting an enemy attacks it while moving without chasing. In right-click mode, enemy clicks pursue and attack, ground clicks move only, and A+click gives attack-move or a direct target order. A small enemy encounter makes targeting and timing testable before the full army battle.

Completion evidence: verify unit inspection and target selection in both modes, WASD attacks while moving, right-click enemy pursuit and ground movement, A attack-move and direct orders, Escape cancellation, unchanged attack cadence, and a clean restart. Automated scenarios verify that no target is acquired while idle, orders behave by mode, and only direct right-click orders chase.

### 3. Fight a complete lane battle

Blocked by: checkpoint 2, Attack and move in both control modes.

Deliver both bases, scheduled melee waves, readable autonomous troop fighting, base damage, victory and defeat, and hero defeat and respawn. The hero can pass through troops and participate through its basic attacks. The enemy ranged attacker and active abilities arrive in later checkpoints.

Completion evidence: troops spawn, fight, advance, and damage a base; a base can be destroyed; the hero can die and return while the battle continues; and restarting restores the full battle. Carry mode-specific targeting, crowded-unit picking, allied inspection, and wind-up tuning into the lane scene. Automated scenarios cover the same rules used by the scene.

### 4. Aim and cast burst

Blocked by: checkpoint 2, Attack and move in both control modes.

Deliver Q selection, affected-area preview, left-click confirmation, cancellation, invalid-range feedback, damage, and cooldowns. Preserve movement while targeting and casting, including right-click cancellation and movement in right-click mode.

Completion evidence: visibly damage a group of enemies, aim while moving in both modes, cancel without spending a cooldown, and click outside range without casting or automatically walking. Check Q/A replacement, ground placement over a unit footprint, contextual right-click cancellation, and numeric wind-up editing without accidental gameplay commands. Verify both the battle-rule results and the actual pointer and keyboard interactions.

### 5. Protect allied troops with rally

Blocked by: checkpoint 3, Fight a complete lane battle, and checkpoint 4, Aim and cast burst.

Deliver E selection and targeting through the same interaction as burst, with clear temporary protection on affected allied troops.

Completion evidence: a repeatable damage scenario shows protected troops taking less damage during rally's effect and normal damage afterward. In the running battle, the user can place rally on allies and see the protected group. Verify Q/E/A replacement, placing rally over an ally's footprint versus ordinary inspection, and contextual right-click cancellation.

### 6. Dodge the enemy ranged threat

Blocked by: checkpoint 3, Fight a complete lane battle.

Deliver the single enemy ranged attacker, its marked attack area and warning, damage, and replacement on a later wave if killed.

Completion evidence: the hero can leave the marked area before impact and avoid damage, remaining in it can cause damage, and killing the attacker allows one replacement on a later wave. Verify that replacements do not accumulate into multiple living ranged attackers. Check the new attacker's enlarged click area in crowds and WASD attacks while dodging. Hero wind-up tuning must remain separate from enemy warning timing.

### 7. Compare controls and demonstrate hero influence

Blocked by: checkpoint 5, Protect allied troops with rally, and checkpoint 6, Dodge the enemy ranged threat.

Deliver the integrated few-minute battle with readable feedback, adjustable numerical balance, and repeatable restarts for comparison. Human playtesting compares both movement modes and useful hero intervention against little or no intervention.

Completion evidence: record the user's observations of targeting, pursuit, attack-move, crowded-unit selection, wind-up responsiveness, dodging, and troop support. Record the selected wind-up and use the same value for paired mode/intervention comparisons; trials at other values are separate comparisons. Preserve paired battle observations showing whether intervention changes troop survival, base damage, or the result. Separate automated results, engine-injected input and rendered captures, native desktop verification, and human judgement. A lasting movement preference can remain open if roughness prevents a fair comparison; record why and what needs another test.

This final checkpoint includes human judgement. Automated checks can establish rule correctness, but cannot declare the movement comfortable or the battle worth developing further.

## Planning status

The milestone definition and seven-checkpoint breakdown are confirmed. Numerical tuning and the lasting movement preference are intentionally left to the prototype. The specification has seven child tickets with acceptance conditions and native blocking relationships:

1. [Move the hero and restart the scene](https://github.com/afurusawa/incremental-auto-battler/issues/2)
2. [Attack and move in both control modes](https://github.com/afurusawa/incremental-auto-battler/issues/3)
3. [Fight a complete lane battle](https://github.com/afurusawa/incremental-auto-battler/issues/4)
4. [Aim and cast burst](https://github.com/afurusawa/incremental-auto-battler/issues/5)
5. [Protect allied troops with rally](https://github.com/afurusawa/incremental-auto-battler/issues/6)
6. [Dodge the enemy ranged threat](https://github.com/afurusawa/incremental-auto-battler/issues/7)
7. [Compare controls and demonstrate hero influence](https://github.com/afurusawa/incremental-auto-battler/issues/8)

All tickets start with the ready-for-agent planning label. The final ticket includes agent preparation and then human playtesting; once human judgement is the remaining work, it moves to ready-for-human. The first ticket is the only one without blockers. Scope approval and ticket publication do not begin game implementation.

## Proposal history

The earlier small solo battle was a suggestion, not an accepted specification. The lane battle recorded above was subsequently proposed and explicitly accepted during this planning conversation. That acceptance does not authorize implementation yet.
