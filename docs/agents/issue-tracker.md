# Issue tracker: GitHub

Specifications, implementation tickets, and wayfinding decisions live in GitHub Issues on `afurusawa/incremental-auto-battler`.

Use the harness's GitHub tools when they support the operation, and `gh` for missing operations. Prefer explicit repository arguments for issue commands. Fetch the issue body, comments, labels, and dependencies before working it.

For multiline issue bodies or comments through `gh`, write the intended Markdown to a temporary file and pass `--body-file`. Preserve actual newlines.

## Publishing and implementation

When a skill says to publish a spec or ticket, create a GitHub issue after that skill's applicable review step. Use the labels in `triage-labels.md`. A completed implementation slice should link its originating issue and report the observed verification.

**PRs as a request surface: no.** Pull requests remain implementation/review artifacts rather than an additional incoming triage queue.

## Wayfinding operations

- Create the parent issue with `wayfinder:map` and the skill's map body.
- Create child decision issues with their `wayfinder:<type>` label. Link children with GitHub's native sub-issue relationship. If unavailable, use a task list in the parent and a parent link in each child.
- Express blocking edges with native issue dependencies when supported. API calls use issue database IDs, not issue numbers or node IDs. If unavailable, put a visible `Blocked by` list in the child.
- The frontier consists of open, unassigned children with no open blocking issue.
- Claim work by assigning the issue to the driving developer. Resolve it by recording the supported decision, closing the child, and adding a short linked gist to the map's decisions.
- Refer to issues by linked descriptive titles in human-facing updates.

If tracker link tools are available, link issues when taking them on or creating them, and link each created or pushed pull request immediately. Use the harness's PR/check tools when available. Follow the active harness's watch rules for work waiting on checks or reviews.
