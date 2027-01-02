# Can the hero change the course of a lane battle?

The first playable battle exists to test whether one player-controlled hero can help an army whose troops fight on their own. Andrew asked to compare WASD movement with right-click orders and to compare useful hero intervention with leaving the hero idle. The ticket calls for the same starting forces and attack timing in each run. My inference is that keeping those conditions fixed makes it easier to tell whether a result came from what the player did.

Both sides spawn three melee fighters and one Marksman every ten seconds after the opening wave at two seconds. The enemy also maintains one Bombardier, whose projectile lands inside a visible red warning circle. I raised each base from 900 to 2,200 health in the playable scene after the baseline support scripts won in about 68 seconds. The larger health pool gave the battle more time to build up while preserving the wave schedule.

At the 0.15-second wind-up, both idle runs reached the three-minute observation limit with full bases. Both scripted support runs advanced to the enemy base and won at about 90 seconds, with 32?33 living army units, including any Bombardier, at the highest one-second sample. At 60 seconds, idle runs had four living allies and the opposing base still had 2,200 health. Intervention runs had 16?17 living allies and had reduced the opposing base to 1,545?1,553 health. The scripts use basic attacks, Burst damage, Rally protection, and movement away from incoming fire. These observations show what that package of actions can accomplish in the shared battle rules.

Use the [playtest worksheet](../../planning/control-comparison.md) to repeat the comparison manually. Engine-injected inputs and native Windows inputs exercise controls, while the scripts above measure battle outcomes. See the [verification and review record](../../reviews/2027-01-02-control-comparison.md) for the exact runs. Andrew has shared an initial playtest observation. The paired simulations provide the unit counts and battle outcomes. Frame rate was not measured.

![WASD: the incoming shot marks the hero's location while the Bombardier remains targeted.](../images/2027-01-02-comparison-warning.png)

![Rendered fixture: both opposing Marksmen release shots along the left of the lane.](../images/2027-01-02-comparison-marksmen.png)

## Andrew's initial playtest

Andrew found WASD easier to maneuver in combat because he could attack while moving. He also found that the faster hero could run behind the enemy line and pick off ranged units unopposed.

Andrew said targeting feels good for now with the pill-shaped units. He found the Bombardier's attack warning intuitive and liked how it felt.

Andrew suggested that army size, unit variety, or which targets troops prioritize might make that route harder. Those are possible explanations to test. He felt the prototype was too early to tell which would matter. This observation establishes a practical advantage for WASD under the current rules and leaves the long-term control choice open.

## Readability in a crowd

Andrew found the 0.15-second wind-up felt fine. Marksman shots were a little hard to follow once units crowded together, and the health number over every unit added clutter. He pointed out that the eventual weapon and its visual effects, such as a bow versus a gun, could change how the shots read. Projectile effects and the amount of overhead health information are follow-up questions for the next visual pass.
