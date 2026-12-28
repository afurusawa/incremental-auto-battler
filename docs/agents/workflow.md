# Development workflow

The initial milestone installs and configures the development workflow. Game implementation, animation labs, scenario runners, multiplayer, and battle benchmarks are later milestones.

## From an idea to a completed slice

1. Use `grilling` or `grill-with-docs` to resolve unknown player behavior, scope, and consequential decisions. Reuse decisions the user has already made.
2. Use `wayfinder` when the work spans sessions and important decisions remain open. Research or a small prototype can supply evidence for a decision. Its map and decision tickets live in GitHub Issues.
3. Use `to-spec` to record the agreed milestone. Record intended behavior, unresolved tuning, verification requirements, and exclusions.
4. Use `to-tickets` to split the agreed milestone into complete, individually verifiable slices, with their actual blocking dependencies.
5. Use `implement` or `implement-spec`, with the relevant Godot skills. Use TDD for defined behavior. For exploratory design, use a bounded prototype and inspect the result before committing to a larger design.
6. Run the relevant checks, exercise the affected player path once it exists, review the change against its ticket, and hand back observed evidence.

Grilling, prototype review, and ticket publication keep the user decisions required by their skills. Routine implementation within an accepted ticket proceeds without requesting the same approval again.

## What a ticket must make clear

- The end-to-end behavior or the question an experiment answers.
- Dependencies and scope boundaries.
- An observable acceptance condition.
- How the result will be checked: automated rules, interaction with the rendered game, human playtesting, or a separately agreed performance experiment.
- Any consequential unresolved decision that prevents implementation.

Only label work `ready-for-agent` when its acceptance conditions and remaining decisions are clear enough for an agent to proceed.

## Performance decisions reserved for discussion

The desired scale is hundreds of visible units, potentially reaching 1,000. This is a design target, not a benchmark result.

Before writing a battle benchmark, discuss the target hardware, intended visual and animation workload, representative battle behavior, simulation and network responsibilities, measurement procedure, and acceptance criteria with the user. There is no agreed frame-rate target, unit-cost budget, benchmark scene, or performance gate yet.

The installed performance skill is available for that future work. Installing it does not settle these decisions. A project-specific `benchmark-battle` skill will be written only after the methodology and runnable experiment exist.
