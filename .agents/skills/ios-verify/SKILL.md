---
name: "ios-verify"
description: "Run the standard verification pipeline for Companion: SwiftFormat check, SwiftLint, Xcode build, test suites, and simulator UI flows. Use after any code change, before a handoff, or when the user asks to verify, validate, or check the build. Adapts scope to the change — documentation-only changes skip the full build; UI changes include simulator verification."
---

# iOS Verify

Deterministic verification pipeline for the Companion iOS app. Each stage uses a tool that
produces machine-readable output — prefer these over asking an LLM to reason about
correctness.

## Determine scope first

Not every change needs every stage. Check what actually changed before running the full
pipeline.

| Change type | Required stages |
| --- | --- |
| Documentation only (`.md` files, no `.swift`) | Links/paths check only |
| Core/scoring logic (`Companion/Core/`) | Format → Lint → Package tests → Simulator tests |
| App/features (`Companion/App/`, `Companion/Features/`) | Format → Lint → Simulator tests |
| UI-visible changes (screens, themes, layout) | Format → Lint → Simulator tests → Simulator UI inspection |
| Build/project config (`.xcodeproj`, `Package.swift`) | Format → Lint → Package tests → Simulator tests |
| Test changes only | Format → Lint → affected test suite |

When in doubt, run the full pipeline. It's cheaper than missing a regression.

## Pre-commit version gate

Follow [app versioning](../../../docs/reference/versioning.md). For a completed user-facing change, verify the appropriate MAJOR.MINOR.PATCH bump and monotonically incremented build number before its implementation commit, even without publication. Check Debug/Release alignment, concurrent/already-applied bumps, and the built app plist when building. Record old → new numbers; docs/tests/tooling/formatting-only changes are exempt. Do not bump per edit or test run.

## Stage 1 — SwiftFormat (check mode)

Run SwiftFormat in check mode to detect formatting violations without modifying files.
The `.swiftformat` config at the repository root defines the project style.

```sh
swiftformat . --lint
```

**Pass criteria:** Zero formatting violations.

**On failure:** Run `swiftformat .` to auto-fix, review the diff, then re-run the check.
Do not commit auto-formatted changes without reviewing them — the formatter may make
unwanted changes to intentionally formatted code.

## Stage 2 — SwiftLint

Run SwiftLint against the codebase. The `.swiftlint.yml` config scopes linting to the
`Companion/` directory.

```sh
swiftlint lint
```

**Pass criteria:** Zero errors. Warnings are acceptable if they are pre-existing and
documented in the most recent handoff. New warnings introduced by the current change
should be fixed before proceeding.

**On failure:** Fix violations in the source, not by disabling rules. If a rule is
genuinely wrong for this codebase, propose a config change rather than adding inline
`swiftlint:disable` comments.

## Stage 3 — Build and test

Use XcodeBuildMCP (CLI or MCP tool) to build and run tests. Two test suites exist:

### Foundation / domain suite (Swift package)

Tests Core scoring, calendar arithmetic, and domain logic. No simulator required.

```sh
xcodebuildmcp swift-package test --package-path <repo-path>
```

If this fails with stale `.build` cache errors (especially after the repository was moved
or renamed), clean first:

```sh
xcodebuildmcp swift-package clean --package-path <repo-path>
xcodebuildmcp swift-package test --package-path <repo-path>
```

### iOS integration + UI suite (Xcode project)

Tests SwiftData persistence, AppStore commands, calendar integration, and simulator UI flows.

```sh
xcodebuildmcp simulator test \
  --project-path <repo-path>/Companion.xcodeproj \
  --scheme Companion \
  --simulator-id <simulator-uuid>
```

To find available simulators:

```sh
xcrun simctl list devices available | grep iPhone
```

Prefer the simulator named in the latest handoff entry for consistency. If unavailable,
pick a recent iPhone simulator running the latest available iOS.

**Pass criteria:** All tests pass. Zero failures, zero unexpected skips.

**On failure:** Diagnose before proceeding. A test failure after a code change is a
regression until proven otherwise. Do not skip failing tests or mark them as known
failures without explicit user authorization.

## Stage 4 — Simulator UI inspection (when applicable)

If the change affects anything visible — screens, themes, layout, navigation, animations —
verify it visually in the simulator.

1. Launch the app in the simulator (the test suite already does this; alternatively use
   `xcodebuildmcp simulator launch`).
2. Navigate to the affected screen(s).
3. Check both light and dark mode if theme-related.
4. Take screenshots of the verification for the handoff record.

This stage is judgment-based, not pass/fail. Report what you observed, including anything
that looks wrong or different from the spec/design.

## Stage 5 — Documentation check (when applicable)

If documentation was changed, verify:

```sh
# All Markdown links resolve
# (use the orphan/dangling-pointer check from docs-restructure, or manual grep)

# No whitespace errors
git diff --check
```

## Recording results

After running the pipeline, record the results as part of your session's `docs/session-log.md`
entry (via session-closeout) or handoff. Include:

- Tool versions (SwiftFormat, SwiftLint, Xcode, iOS simulator).
- Which stages were run and why others were skipped.
- Pass/fail counts for each test suite.
- Any warnings that were accepted as pre-existing vs. newly introduced.
- What was NOT verified (e.g., "Release build not tested", "No real-device verification").

Do not claim verification was performed if you skipped stages. A future agent reading the
handoff needs to know exactly what was and wasn't checked.

## Quick reference — full pipeline

```sh
# 1. Format check
swiftformat . --lint

# 2. Lint
swiftlint lint

# 3. Package tests (Core/domain)
xcodebuildmcp swift-package test --package-path .

# 4. Simulator tests (iOS integration + UI)
xcodebuildmcp simulator test \
  --project-path ./Companion.xcodeproj \
  --scheme Companion \
  --simulator-id <sim-id>

# 5. Doc links (if docs changed)
git diff --check
```
