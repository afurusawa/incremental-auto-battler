# Issue tracker: GitHub

Specifications, implementation tickets, and wayfinding decisions live in GitHub Issues on `afurusawa/incremental-auto-battler`.

Use the harness's GitHub tools when they support the operation, and `gh` for missing operations. Prefer explicit repository arguments for issue commands. Fetch the issue body, comments, labels, and dependencies before working it.

For multiline issue bodies or comments through `gh`, write the intended Markdown to a temporary file and pass `--body-file`. Preserve actual newlines.

## Publishing

When a skill says to publish a spec or ticket, create a GitHub issue after that skill's applicable review step. Use the labels in `triage-labels.md`. A completed implementation slice should link its originating issue and report the observed verification.

After authorized delivery reaches `main`, close its implementation ticket as completed and read it back to confirm the saved state. Include the [review record](review.md) and verification summary in the completion report. Keep a ticket open when its acceptance criteria still require human judgement or other unfinished work.

**PRs as a request surface: no.** Pull requests remain implementation/review artifacts rather than an additional incoming triage queue.

## Wayfinding operations

Use GitHub's native sub-issue relationship for map children and native issue dependencies for blockers. API calls use issue database IDs, not issue numbers or node IDs. If those relationships are unavailable, use a task list in the parent, a parent link in each child, and a visible `Blocked by` list in blocked children.

An unclaimed ticket has no assignee; an unblocked ticket has no open blocker. Assign a ticket to the driving developer before working it. Refer to issues by linked descriptive titles.
