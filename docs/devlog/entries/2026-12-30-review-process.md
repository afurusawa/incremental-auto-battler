# How will a completed review be visible?

The retrospective found that later changes could be handed back without a recorded independent review. The user asked how Matt Pocock, Lauren Tan, and other engineers approach review, then authorized implementing a process with fresh reviewers, evidence for findings, and review of substantive fixes.

The repository now has one review procedure in `docs/agents/review.md`, reached from the working agreement and delivery workflow. One reviewer compares changes to the accepted spec; another checks documented standards and maintainability. Reviewers receive the actual changes and context, and the implementing agent verifies findings before fixing them. Behavior bugs need reproduction evidence when feasible; design concerns explain their maintenance cost and remain labeled as judgment calls.

Each task records its exact reviewed commit, reviewer identities, findings and dispositions, checks, and remaining gaps in `docs/reviews/`. A later code or instruction change gets a new review; committing the review result itself does not create an endless review requirement. Ticket completion follows authorized delivery to `main` and retains unfinished human acceptance work.

This change uses repository-owned instructions and existing review tools. The checkout already contains lane-battle commits and unrelated skill/lockfile edits from another task. Those edits are outside this change. The review record for this procedure will document the independent checks of this task's diff.

## Notes to fill in

- Do future review reports identify useful problems with enough evidence to act on?
- Which recurring findings can be eliminated through code structure or automated checks?
