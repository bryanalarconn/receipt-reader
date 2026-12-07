# Spec: swift-test-ci

Drafted 2026-12-06 from a chat (pickup: "Next: optional GitHub CI running `swift test`"). Status: approved 2026-12-06 (Bryan: "Yes, approve and run").
Issue: bryanalarconn/receipt-reader#14
Loadout: ios

## Goal
Every pull request and every push to `main` runs `swift test` on a GitHub-hosted macOS runner, so a broken test shows on the PR before it lands. The repo is public, so the minutes are free. CI does not run the score floor: the private set stays in `~/ReceiptPhotos/` and the local `--floor 108` rule in CLAUDE.md is unchanged.

## Read
- `CLAUDE.md` (Rules: git, score floor), `STATUS.md`, `decisions.md` (the `VisionTests` serialized-parent line and the v1-hardening "no CI" line, which this spec supersedes)
- `Package.swift` (swift-tools-version 6.2, platforms macOS 14)

## Settled
- macOS runner only: the tests call Apple Vision and CoreText, which Linux lacks.
- The runner must have Swift 6.2 or newer (the package's tools version). Pick a GitHub macOS image whose default Xcode has it, or select a newer Xcode in the job; do not lower `swift-tools-version`.
- CI never reads, downloads or mentions `~/ReceiptPhotos/`, WildReceipt data or the score floor command. No secrets are needed or added.
- A job timeout guards against the old parallel-Vision hang (decisions.md): `timeout-minutes: 20`.
- If a test passes locally but fails only on the runner (for example Vision reads a synthetic fixture differently), STOP and report to Bryan with the failing test names and output. Do not skip, disable or loosen tests to make CI green.
- Spec CHECK lines are literal commands.

## Steps
- [x] 1. Add `.github/workflows/swift-test.yml`: triggers `pull_request` and `push` to `main`; one job on a macOS runner with Swift 6.2+; steps: checkout, print `swift --version`, run `swift test`; `timeout-minutes: 20`; `permissions: contents: read`. Nothing else in the workflow (no caching, no matrix, no artifacts).
- [x] 2. Open the PR ("Closes #14") and confirm the workflow's run on that PR finishes green. If it fails, read the log: fix the workflow (runner image, Xcode choice) if that is the cause; if a test itself fails only on the runner, follow the STOP rule above.

## Done when
- [x] The workflow file exists and runs `swift test`.
  CHECK: grep -c "swift test" .github/workflows/swift-test.yml
  EXPECT: a number 1 or higher
  RESULT: 1
- [x] The workflow never touches the private set.
  CHECK: grep -ci "ReceiptPhotos\|receipt-score\|wildreceipt" .github/workflows/swift-test.yml
  EXPECT: 0
  RESULT: 0
- [x] The newest run of the workflow on the PR succeeded.
  CHECK: gh run list --workflow=swift-test.yml --event pull_request --limit 1 --json conclusion -q '.[0].conclusion'
  EXPECT: success
  RESULT: success (run 47744732231 on head 766a2e9, PR #15; log: Apple Swift version 6.3.3; ✔ Test run with 51 tests in 13 suites passed after 6.280 seconds.)
- [x] Local tests still pass.
  CHECK: swift test
  EXPECT: all tests pass (51 or more)
  RESULT: ✔ Test run with 51 tests in 13 suites passed after 6.877 seconds. (step 2 builder, worktree, before push)

## Out of scope
- Making the check required on `main` (branch protection): a later call for Bryan; add to `inbox.md` if wanted.
- Running the score floor in CI (impossible without the private set; stays local).
- Build caching, a Linux job, an iOS-simulator job, badges in the README.

## Close-out
When every "Done when" box passes: move this file to `specs/done/`, close its issue (the card moves to Done), add a line to `decisions.md`, rewrite `STATUS.md`.

## Run log
- 2026-12-06 · Planner skipped: step 1 is one new file with a clear shape.
- 2026-12-06 · Step 1 PASS in round 1: `.github/workflows/swift-test.yml` on `macos-26`, checkout@v5, `swift --version`, `swift test`, 20-minute timeout, contents read only.
- 2026-12-06 · Scout: `macos-26` is a listed runner label (macos-latest maps to it, so GA inferred); default Xcode 26.6. Swift 6.2+ is not printed in the image readme; the job's `swift --version` line will show it.
- 2026-12-06 · Step 2: PR #15 opened; CI run 47744732231 green on first try (macos-26, Swift 6.3.3, 51 tests in 50s). First critic REDO was only the floor hook refusing extra `gh` checks; fresh critic PASS with lead's pasted evidence. 2 critic rounds, 1 builder round. Note: the check's job name is `test`, the workflow `swift-test`.
- 2026-12-06 · Done-when: all four boxes pass.
