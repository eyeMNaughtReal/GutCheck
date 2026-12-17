# GutCheck — Working Instructions

## GutCheck 2.0 working branch — current priority

For the current redesign, work only on `gutcheck-2.0` until the owner requests integration. No merge into `development` or `main` before full Xcode validation and branch reconciliation. See [CURRENT_STATUS.md](docs/gutcheck-2.0/CURRENT_STATUS.md), [MASTER_PLAN.md](docs/gutcheck-2.0/MASTER_PLAN.md) and [VALIDATION.md](docs/gutcheck-2.0/VALIDATION.md). The older branch procedures below apply to normal release work, not the isolated redesign.

## Branching and release flow

Two long-lived branches:

- **`development`** — where normal work lands
- **`main`** — release branch, kept in sync with `development` on request

Use pull requests for normal release work; verify actual branch protection and permissions before integration. Never force-push or delete either branch.

### Normal work

**Every issue gets its own branch.** Never commit fixes directly to `development` or `main`.

Branch naming follows the existing convention:

```
fix/<short-description>        bug fixes
feat/<short-description>       new functionality
design/<short-description>     UI/UX work
chore/<short-description>      tooling, config, dependencies
```

Branch from `development`, and target the PR at `development`. Hold the PR open until told to merge — see the commands below.

### Critical issues

A critical issue **bypasses `development` and targets `main` directly.**

Treat as critical only when the problem is live and harmful: a crash, data loss or corruption, a security or privacy exposure, or something blocking release. Performance, cleanup, refactors and UI work are not critical. If it is arguable, ask rather than assume — routing a non-critical fix to `main` defeats the point of having two branches.

After a critical fix merges to `main`, **`development` is now behind** and must be reconciled before any further work lands. Do not leave that for later; it is exactly how the branches silently diverge.

## Commands

### "push to dev"

Merge the open feature branches into `development`.

1. Confirm CI is green on each PR — never merge past a red check
2. Merge them
3. Report what landed

### "push dev to main"

Sync `main` with `development`. **Check for divergence first — this is the point of the command.**

1. Compare both directions:
   ```bash
   git fetch origin
   git log origin/main..origin/development --oneline   # dev ahead
   git log origin/development..origin/main --oneline   # main ahead — the danger case
   ```
2. **If `main` has commits `development` lacks** — typically a critical fix that bypassed dev — say so before doing anything, and reconcile so nothing is lost. Never resolve this by force-pushing over either branch.
3. If `development` is strictly ahead, open a PR `development` → `main` and merge it.
4. **Afterwards, verify the two actually match.** GitHub often creates a merge commit rather than fast-forwarding, which leaves `main` one commit ahead — the branches are out of sync again the moment you finish. Fast-forward `development` back to `main` and confirm both point at the same SHA.

Finishing "push dev to main" means both branches report the same commit, not merely that the PR merged.

## CHANGELOG.md

`CHANGELOG.md` is a real changelog and follows the [Keep a Changelog](https://keepachangelog.com) conventions. Two rules matter above all:

- **Newest first.** The most recent release sits at the top of the file, directly under the title. Never append to the bottom.
- **Date every section, and date it by when it reached `main`.** Not when the branch was cut, not when the PR opened — the day it shipped. Use ISO `YYYY-MM-DD`.

Section shape:

```markdown
# Changelog

## 2026-08-01

### Fixed
- Sodium displayed as `0 mg` because minerals were stored in grams and labelled mg (#355)
```

Group entries under **Added**, **Changed**, **Fixed**, **Removed**, **Deprecated**, **Security** — only the headings you actually need. One line per change, written for someone who did not read the diff, with the issue or PR number.

### The CI writes it

`.github/workflows/update-changelog-after-ci.yml` prepends a dated section after every successful `iOS Build & Test` run on `main`, and commits it to **`development`**.

It describes what reached `main`, but it cannot write there: `main`'s ruleset requires changes to arrive by pull request, so a direct push is rejected with `GH013: Changes must be made through a pull request`. `development` is unprotected, and the entry reaches `main` with the next release — so `main`'s changelog is current as of its previous release, not the one that just shipped. That is the trade-off for keeping the automation without a ruleset bypass.

So:

- **Don't hand-edit `CHANGELOG.md` in a feature branch** expecting it to survive — you will conflict with the bot on the next green build.
- **The bot's entries are raw commit subjects.** Tidying them into proper Added/Changed/Fixed groupings afterwards is fine and expected; that is editing history *prose*, not history.
- `<!-- changelog:last_sha=… -->` near the top is the bot's bookmark for where it last read. **Do not delete it** — without it the next run walks the entire history from the first commit and dumps it into one section.
- The bot matches the title `# Changelog` exactly. Changing the title case breaks its de-duplication and leaves two headings in the file.

Because the bot commits to `development`, a release will usually carry a changelog entry describing the *previous* release. That is expected. What is not expected is the bot pushing to `main` — if you find yourself adding that, check the ruleset first.

## Verification

- **Build and test on a compatible Mac before merging or releasing.** GutCheck 2.0 requires Xcode with iOS 27 SDK. Use `bash scripts/test-ios.sh` from the repository root to check prerequisites and list devices, then supply an available iOS 27+ simulator UDID. Source-only documentation changes may be committed on the isolated branch with verification limits recorded.
- **2.0 CI:** privacy/website preflight and portable model checks precede a mandatory SDK gate; iOS build and unit tests are configured but skipped if the SDK is unavailable. Check actual job steps, not just run status. UI/device testing remains separate.
- **Run the change on the simulator before pushing.** Not "does it compile" — actually drive the app to the screen the change affects and confirm the new behaviour with your own eyes. A green build says nothing about whether the fix worked: the sodium unit bug compiled fine for months while displaying `0 mg`.
  - Reproduce the original problem first where you can, so "fixed" means something.
  - **Verify UI changes in both light and dark.** Dark mode has already caught bugs light mode hid.
  - State the device and OS you verified on in the commit or PR body.
  - If a change genuinely can't be exercised in the simulator, say so explicitly rather than letting a build stand in for verification.

## Project specifics

- **Dependencies:** the current 2.0 `Package.resolved` has no pins; Firebase is not part of the intended architecture. Verify project package references and final linked frameworks before claiming no third-party code.
- **Secrets:** `GutCheck/GutCheck/Secrets.swift` is a local USDA credential configuration; CI creates a mock when needed. Never commit production credentials, journal data or signing material. Do not add Firebase configuration for 2.0. Release external lookup remains default-deny pending provider review.
- **Design tokens** live in `ColorTheme.swift` and `Typography.swift`. Use them rather than raw `Color.red` or `.font(.headline)`. See `docs/gutcheck-2.0/DESIGN_SYSTEM.md`.
- **Backgrounds:** every root view needs `.background(ColorTheme.background)`, and `List`/`Form` also need `.scrollContentBackground(.hidden)` or they paint the system background over it and render black.

## Working style

- **Verify issue claims against current code before acting.** Roughly 40% of the #299–#318 audit batch turned out stale or misdescribed — some already fixed, one prescribing the wrong remedy. Check first, then fix.
- **Say what was actually verified.** Distinguish "compiles", "verified on simulator" and "verified on device". Do not imply more than was done.
- **Flag decisions rather than burying them.** If a fix involves a trade-off, or an issue's suggested approach is wrong, say so and explain why.
