# Can the hero read and dodge a ranged attack?

The lane already gives the hero enemies to shoot and troops to help. This checkpoint gives the hero a reason to move while the armies are still fighting. A player who sees an incoming shot can step clear and decide when to keep firing.

The requested checkpoint was [Dodge the enemy ranged threat](https://github.com/afurusawa/incremental-auto-battler/issues/7). The Bombardier arrives with the first enemy wave. It marks the hero's position with a red circle and gives the player 1.25 seconds to leave. If the hero's center is still inside or on the boundary at impact, the shot deals 30 damage. The next warning can start seven seconds after impact. Killing the Bombardier clears any pending warning, and a later wave sends a replacement. Restart returns to the same opening wave schedule.

I infer from the request for an occasional attack that the warning should create a short movement decision while leaving time to follow the army fight. The initial tuning uses a 2.2-metre radius. WASD lets the hero keep firing at a selected enemy while steering. A plain right-click moves the hero out of the circle and ends its attack order, and a later right-click on an enemy starts a new order. The Wind-up field adjusts how long the hero prepares its own basic attack. The Bombardier's warning has its own timer.

The battle-rule checks measure damage and warning timing, including a dodge, cancellation on death, replacement, and restart. Rendered fixtures use engine-injected inputs to show targeting and a dodge with each control mode at two hero wind-up settings. Two native desktop attempts lost window focus and stopped, preserving their partial captures. Playtesting still has to establish whether the warning is easy to notice while watching the army and whether either control style feels more comfortable.

The [review record](../../reviews/2027-01-02-ranged-threat.md) identifies the reviewed revision and records verification.

![The Bombardier is targeted in WASD mode as its red warning circle appears under the hero.](../images/2027-01-02-ranged-warning-wasd.png)

![A right-click ground order moves the hero outside the red warning circle before impact.](../images/2027-01-02-ranged-dodge-right-click.png)

## Notes to fill in

- Did I notice the ground circle or the countdown first?
- Did the warning leave enough time to find safe ground in each mode?
- When did it feel worthwhile to stop dodging and target the Bombardier?
