# Development journal

This is the dated record of building the game and learning the agent workflow. The repository is the journal's home for now, with entries and screenshots in plain Markdown and image files.

Each entry tells the story of one question. It explains why the question mattered to this game, what I asked, how I reached a decision, and what the evidence can or cannot show. Terms are explained for readers who are new to game development. A short "Notes to fill in" section keeps open questions visible while I write the story.

Entries reconstructed from commits or verification artifacts are labeled as reconstructed. They distinguish observed behavior from human playtesting and design preference.

| Date | Entry | Focus |
| --- | --- | --- |
| 2027-01-02 | [Can the hero change the course of a lane battle?](entries/2027-01-02-control-comparison.md) | Repeatable control trials and hero influence |
| 2027-01-02 | [Can the hero read and dodge a ranged attack?](entries/2027-01-02-ranged-threat.md) | Enemy attack warnings, dodging, and later-wave replacement |
| 2027-01-01 | [Can the hero protect a group of allied troops?](entries/2027-01-01-rally.md) | Temporary troop protection and shared ability controls |
| 2027-01-01 | [Can the hero aim a burst while moving?](entries/2027-01-01-burst.md) | Ground targeting, damage, cooldown feedback, and command precedence |
| 2026-12-30 | [How will a completed review be visible?](entries/2026-12-30-review-process.md) | Independent spec/standards reviews, verified findings, and revision-specific completion evidence |
| 2026-12-29 | [Can the hero take part in a complete army battle?](entries/2026-12-29-lane-battle.md) | Troop waves, automatic melee, bases, results, hero respawn, and inherited controls |
| 2026-12-29 | [Will later checkpoints preserve the revised controls?](entries/2026-12-29-spec-ticket-sync.md) | Carrying selection, attack timing, and command rules into remaining tickets |
| 2026-12-29 | [Can the units be easier to click?](entries/2026-12-29-unit-picking.md) | Larger selection footprints and predictable overlap priority |
| 2026-12-29 | [How quickly should an attack start?](entries/2026-12-29-windup-tuning.md) | Adjustable wind-up and a fixed attack interval |
| 2026-12-28 | [How should each control mode issue attacks?](entries/2026-12-28-combat-checkpoint.md) | Unit inspection, mode-specific target orders, and shared attack timing |
| 2026-12-28 | [WASD or click to move?](entries/2026-12-28-movement-checkpoint.md) | What kind of control fits a hero in an automatic battle? |
| 2026-12-27 | [Choosing Godot for agent-driven development](entries/2026-12-27-stack-and-agent-workflow.md) | Why headless testing and readable project files mattered |
| 2026-12-24 | [Working through the game idea](entries/2026-12-24-hero-army-idea.md) | The objective and subjective measures behind the game idea |

Use [the entry template](template.md) for future notes.
