# Independent review before completion

Use this procedure with the vendored `code-review` skill for implementation and substantive follow-up changes. Keep vendored skills unchanged. The implementing agent coordinates two fresh reviewers and verifies their findings before calling the work reviewed.

## 1. Establish scope and checks

- Record the base commit and review head with `git rev-parse`, plus the intended changed files and `git log <base>..<head> --oneline`. Use the implementation's starting commit as the base unless the user supplied another. An ambiguous scope needs clarification.
- Commit this task's changes before the final review, as `implement` requires. Preserve unrelated working-tree changes; identify them to reviewers and exclude them from this task's scope. If reviewing uncommitted work, provide its complete patch and new files explicitly.
- Give reviewers the accepted ticket/spec or the user's agreed brief. State the observable behavior to preserve. Include surrounding code and relevant project guidance; an author's summary alone is insufficient.
- Run the existing checks appropriate to the change and retain commands, results, and evidence paths under `.scratch/`. Use `scripts/test_game.py` and `verify-game` for gameplay changes; use `scripts/check_setup.py` for workflow changes. Report unavailable checks and distinguish engine-injected input, native desktop input, and human playtesting.

## 2. Dispatch two independent reviewers

Use fresh contexts and the same base/head for both. Reviewers read the actual changes and relevant surrounding files. Each reviewer reports findings without editing the implementation. They can inspect and run bounded checks needed to evaluate it.

**Spec reviewer brief:** Compare the scoped changes with the accepted requirements. Look for missing, incorrect, and unrequested behavior and gaps in verification. Cite the requirement and file location for each finding. For a behavior bug, provide a reproduction, failing check, or exact input sequence with expected and observed results. Label an untested concern as unverified.

**Standards reviewer brief:** Apply the repository's documented standards and the vendored skill's code-smell baseline. Focus on maintainability, boundaries, duplication, and consistency that existing tools do not enforce. Cite the applicable rule for a violation. Label design concerns as judgment calls and explain their concrete maintenance cost; mark optional polish as optional.

Both reviewers may report no findings. A reviewer failing to run or returning an incomplete report leaves that review incomplete. Record that limit and recover or report the blocker; do not substitute the author's own check for the missing independent review.

## 3. Validate findings and fix confirmed issues

- Check each finding against the actual code, requirement, and evidence. Reproduce claimed behavior failures when feasible. If the environment prevents reproduction, record the constraint and keep the concern unverified; it cannot be counted as a proven bug or silently treated as resolved.
- Record a disposition for each finding: confirmed and fixed, rejected with evidence, optional/deferred with a reason, or unresolved. Evaluate the report rather than automatically accepting every proposed change.
- For a confirmed behavior bug, add or strengthen an appropriate regression check when useful, prove it catches the failure, then fix the implementation. Reuse the accepted test boundaries and run checks relevant to the fix. For a design concern, evaluate the stated tradeoff; a failing test is not required to justify a maintainability improvement.
- Commit fixes and request fresh review of substantive changes against the original scope. Give reviewers the previous reports, dispositions, and new head. After the review/fix cycle, run the required final checks on the final implementation revision. Reopen review if those checks require substantive changes.
- Favor architecture, types, or deterministic checks for recurring mechanical mistakes. Keep written rules for decisions that require judgment. Useful improvements can ship without resolving every optional preference.

## 4. Save a review record

Before handoff, create a concise record under `docs/reviews/<date>-<task>.md` and link it from the task's journal entry. It must identify:

- The ticket or accepted brief, base commit, exact reviewed head, and scoped files.
- Each reviewer's task/run identifier, role, reviewed revision, and whether its report completed.
- Separate Standards and Spec findings, their dispositions, evidence references, and any subsequent review rounds. Preserve returned reports under `.scratch/` and summarize the actionable findings in the tracked record.
- Check commands and results, verification gaps, unresolved concerns, and human decisions still needed.

Record a completed independent pass explicitly even when it found nothing. A statement that tests passed is verification evidence, not a review report. Reconcile the final shipped revision against the record before claiming it reviewed.

A later commit containing only review receipts or a factual journal update may be listed as an administrative commit covered by document checks. Changes to code, tests, requirements, or agent instructions require review of the new revision. This avoids an endless review loop caused solely by committing the review result itself.

## 5. Handoff and delivery

Report what changed, relevant verification and its limits, and separate Standards and Spec outcomes. Link the review record. Human judgement of gameplay feel and important design choices remains explicit; automated reviews cannot establish it.

Push or merge when authorized. Follow `issue-tracker.md` to close completed tickets after delivery to `main`, preserving tickets with outstanding acceptance work. If review or verification remains incomplete, describe the unfinished step rather than declaring the task fully reviewed.
