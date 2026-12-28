# Verification setup

## Available now

`python3 scripts/check_setup.py` validates the tracked workflow configuration, pinned skill inventory, skill names, required companion files, and agent links. `python3 scripts/doctor.py` adds checks for the local toolchain. Neither command proves game behavior.

## Relationship to pstack

pstack's `create-verification-skill` creates a project-specific `verify-<app>` skill by inspecting a working application and its existing ways to launch, drive, and observe it. `maintain-verification-skill` updates that skill and its feature map as the application changes. The two upstream helpers are installed here; the complete pstack orchestration workflow is not installed.

The planned `verify-game` skill is this pattern applied to the running Godot game. It will describe launch, readiness checks, player actions, observed outcomes, evidence, and cleanup. Headless rule tests supplement rendered checks; they do not establish that controls, animation, or feedback work visually.

## Generate after the first runnable slice

There is currently no `project.godot`, player control, game launch command, or gameplay feature map to inspect. The generator is installed, but a game-specific verification skill has not been generated or claimed as working.

Once a runnable slice exists:

1. Invoke `create-verification-skill` and inspect the actual launch and interaction paths.
2. Generate the canonical skill under `.agents/skills/verify-game/`, with any other harness paths linked to it. This repository path overrides upstream examples that name a different harness directory.
3. Drive one real feature end to end, retain evidence in `.scratch/verify/`, clean up owned processes, and confirm the evidence survives cleanup.
4. Register the proven local skill in the repository workflow and validate its agent links. Keep project-owned skills distinguishable from upstream vendored skills in the setup checker.

Until those steps succeed, describe any generated instructions as a draft. Use `maintain-verification-skill` when the working feature map needs an audit.

Battle-performance methodology is a separate future discussion tracked in `workflow.md`. There is no battle benchmark or frame-rate gate in the setup checks.
