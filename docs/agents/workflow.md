# Development workflow

The current milestone is the first playable solo battle. Deliver the requested checkpoint from the approved GitHub specification.

## Planning and delivery

Reuse accepted decisions. Use `grilling` for unresolved behavior and scope, `wayfinder` for decisions spanning sessions, then `to-spec` and `to-tickets` for agreed milestones. Use `implement` or `implement-spec` for delivery, with TDD for defined behavior and bounded prototypes for exploration. Apply the steps the task needs; routine fixes do not need a new milestone plan.

Each implementation ticket should describe one complete behavior, its scope and blockers, observable acceptance conditions, and how to verify them. Apply `ready-for-agent` only when consequential decisions are settled. Keep exploratory prototypes separate from accepted implementation.

Honor the user decisions required by each skill. Continue routine work within an accepted ticket without asking for the same approval again.

When game code begins, keep simulation rules separate from presentation and networking so automated scenarios can exercise the same rules.

Before handing back implementation or shipping it, complete [independent review](review.md). Use two fresh reviewers for spec and standards, verify their findings, and record the exact reviewed revision and outcomes. Review substantive fixes before declaring completion. Review does not authorize a push or merge that the user has not requested.

## Progress journal

Before handing back completed project setup, a consequential design decision, or a gameplay checkpoint, update the [development journal](../devlog/index.md) and add or revise its dated entry. Reconstruct missed notes from the approved issue, current diff, commit history, and verification records.

Write for the user's future self and for readers who are new to game development. Open with the question and why it matters to this game. Explain game and engineering terms when they first appear. Tell the decision in order: what the user asked, what evidence or tradeoff affected the choice, what they chose, and what remains open. Use the user's prompts to infer their reasoning, label each inference, and keep it separate from what they said directly. Explain what an agent could test and what only the user can judge. End with a few specific prompts to help the user fill missing details.

For a rendered game feature, inspect the real screenshots from the relevant `.scratch/` run, then copy one to three representative frames into `docs/devlog/images/` with descriptive captions. Keep the original run evidence under `.scratch/`. Record when rendered evidence or human playtesting is unavailable. Setup-only work can use text evidence.

Once the dated entry and its selected screenshots are ready, hand off the checkpoint to the portfolio. Use a local portfolio checkout that contains the importer and run this from its root:

```sh
node scripts/import-game-journal.mjs "<absolute path to docs/devlog/entries/YYYY-MM-DD-checkpoint.md>" "<focus from the journal index>"
```

Keep the journal filename stable and use standalone Markdown image links to the selected files in `../images/`. Confirm the importer reports `Created draft` or `Already exists`. Report the portfolio draft path, or report the failed handoff if the checkout or command is unavailable. Leave publication and pushing to Andrew.

## Verification

Setup checks establish repository and toolchain readiness. Report automated game checks, rendered interaction, human playtesting, and performance measurements separately; claim only what was observed.

After the first runnable game slice, use `create-verification-skill` to inspect the real launch and interaction paths. Keep the project-owned skill at `.agents/skills/verify-game/`, register it for both harnesses, and adapt the setup checker to distinguish it from vendored skills. Prove one feature end to end and preserve evidence before calling the skill working. Use `maintain-verification-skill` for later audits. These pstack helpers supplement Matt's planning workflow.

## Performance decisions

Hundreds of visible units, potentially 1,000, is a design goal. Before building a benchmark, agree with the user on target hardware, visual and animation workload, representative battle behavior, simulation and network responsibilities, measurement procedure, and acceptance criteria. No frame-rate or unit-cost budget is agreed yet. Create `benchmark-battle` only after the methodology and runnable experiment exist.
