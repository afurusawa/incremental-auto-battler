# Skill lockfile correction review record

- Accepted brief: fix the setup-check failures for `optimize-tests`, `retro-explain`, and `to-product-owner`, then commit and push the correction.
- Base: `009fa04b9c076c5ca4da31fd50316e039385b2b6`.
- Final reviewed head: `e9e2debd2b2768066df6d74a1ca170b9eaeace75`.
- Scope: `skills-lock.json` and `.agents/skills/retro-explain/SKILL.md`.
- Commits: `6546e943d4f0f05002ba7224388465263912bf5c` restored matching refs; `e9e2debd2b2768066df6d74a1ca170b9eaeace75` removed copy-mode overrides and aligned installed retro-explain content with its locked source.

## Initial review

At head `6546e943d4f0f05002ba7224388465263912bf5c`, the Spec reviewer `/root/lockfile_spec_review` completed with no findings. Its report is `.scratch/review-process/lockfile-spec-6546e94.md`.

The Standards reviewer `/root/lockfile_standards_review` completed and found two issues. First, `installMode: "copy"` would make the pinned Skills CLI copy into agent directories while this repository requires Claude skill links to point to `.agents/skills/`. Second, the lock hash for `retro-explain` represented the updated skill but that content was not yet committed. Its report is `.scratch/review-process/lockfile-standards-6546e94.md`.

## Dispositions and final review

Both findings were confirmed and fixed. The three `installMode: "copy"` fields were removed so Skills CLI 1.12.2 uses its default symlink mode; no project skills config overrides that default. The tracked `retro-explain` file was updated to the content at the pinned source commit `c197e0adb84d02c274431288b35740fc938f2232`. Its computed hash matches the lock entry. The source content is available at [the pinned upstream file](https://github.com/afurusawa/skills/blob/c197e0adb84d02c274431288b35740fc938f2232/skills/retro-explain/SKILL.md).

Fresh reviewers checked the final diff from base `009fa04b9c076c5ca4da31fd50316e039385b2b6` through head `e9e2debd2b2768066df6d74a1ca170b9eaeace75`:

- Spec reviewer `/root/lockfile_spec_rereview`: complete, no findings. Report: `.scratch/review-process/lockfile-spec-e9e2deb.md`.
- Standards reviewer `/root/lockfile_standards_rereview`: complete, no findings. Report: `.scratch/review-process/lockfile-standards-e9e2deb.md`.

## Checks and limits

- `python3 scripts/check_setup.py`: passed with 50 pinned skills and one project-owned skill. It checks matching refs and Claude symlinks, but only checks the computed-hash format; the pinned CLI 1.12.2 hash algorithm was also used to verify the installed skill content.
- `git diff --cached --check`: passed for the final implementation commit.
- No gameplay checks or human playtests were needed for this setup-only change.

This record and its journal update are administrative follow-up to the reviewed implementation. They introduce no new requirements.
