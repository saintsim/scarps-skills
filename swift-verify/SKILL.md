---
name: swift-verify
description: Verify a Swift/Xcode project locally — SwiftLint, build, build-for-testing, then the unit (non-UI) tests, fixing failures and re-running until they pass. Use after /teleport from a web session, or any time the ask is "lint, build and get the tests green" on a Swift app. Needs Xcode and a simulator, so it runs on a Mac. Discovers the scheme, test targets and simulator at run time — nothing project-specific is hardcoded. Does not run the UI tests (that is /swift-verify-ui) and does not commit, push or launch the app. Posts a `verified` stage comment on the roadmap item.
user-invocable: true
allowed-tools: Bash, Read, Grep, Glob, Edit, AskUserQuestion
---

Verify the Swift/Xcode project you are standing in, locally, and leave it green. The ladder is fixed:

**lint → build → build-for-testing → unit tests → fix → re-run until green.**

The scheme, test targets, simulator and conventions are all discovered at run time. Where a repo's
documents disagree with what actually runs on disk, **the disk wins** — and say so.

## Rules that hold for the whole run

- **Never get green by weakening the check.** No skipping, disabling, deleting, `XCTSkip`-ing or
  commenting out a test, no loosening an assertion to fit the wrong answer, no lint rule disabled to
  silence a violation. If a test is genuinely wrong, fix the test *as a test* and say plainly that
  you changed the test rather than the code, and why.
- **Do not commit, push, or open a PR.** Verification is not shipping; `/ship-now` does that, when the
  user asks.
- **Do not launch the app**, and do not run the UI tests. `build`, `build-for-testing` and the unit
  suites only.
- **Fix forward, minimally.** Repair what the failure needs; no refactoring, tidying or widening scope.
- **Read the repo's own conventions first** — `CLAUDE.md`, `README.md`, any `TESTING*.md` — for a
  required simulator, a known-bad runtime, or a gotcha that looks like an app defect.
- **Run unattended.** Don't ask permission to lint, build, run tests, or fix your own breakage. Stop
  only where a step below says stop.

## 0. Preflight — is this even the right machine?

```sh
xcodebuild -version
git rev-parse --show-toplevel
```

No `xcodebuild` → stop and say so. Never substitute another toolchain: its green is a false green.

Then discover the project:

```sh
xcodebuild -list -json                       # schemes and targets; add -project/-workspace if ambiguous
ls *.xcworkspace *.xcodeproj 2>/dev/null
ls *.xctestplan 2>/dev/null
```

- **Scheme:** one scheme → use it. Several → the one named for the app/product; if still ambiguous,
  ask once with `AskUserQuestion` and keep the answer for the run.
- **Test targets:** from the target list (and the test plan, if any). A target whose name ends in
  `UITests`, or that builds as a UI testing bundle, is a **UI target**; anything else with `Tests` in
  the name is a **unit target**. This skill runs the unit targets only.
- **A workspace beats a project.** If a `.xcworkspace` exists, pass `-workspace`; otherwise `-project`.

If the user passed arguments (a scheme name, a device such as `iPhone 17 Pro`, an OS such as `26.2`,
or a `-only-testing`-style filter), they override the discovery below.

### Picking the destination

Prefer, in order: a simulator the **repo's own documents require** (honour a pinned runtime); then a
**booted** simulator; then the newest available iPhone.

```sh
xcrun simctl list devices available | sed -n '/^-- iOS/,$p'
xcrun simctl list devices booted
```

Use a stable destination string, e.g.
`-destination 'platform=iOS Simulator,name=iPhone 17 Pro'`, adding `,OS=26.2` when a specific
runtime is required. If the required runtime has no device, create one rather than silently falling
back:

```sh
xcrun simctl create "swift-verify-<os>" <device-type-id> <runtime-id>
```

### Long commands

`xcodebuild` routinely outruns a foreground timeout. Run each one **in the background**, tee'd to a
log, and poll it:

```sh
xcodebuild ... 2>&1 | tee /tmp/swift-verify-<stage>.log
```

Never conclude anything from a truncated log. Read the tail for the verdict banner
(`** BUILD SUCCEEDED **`, `** TEST BUILD SUCCEEDED **`, `** TEST SUCCEEDED/FAILED **`) and grep the
body for `error:` and failure lines.

## 1. Lint

Only if the repo has a linter (`.swiftlint.yml`, or `swiftlint` referenced in its docs). If it has
none, say "no linter configured — skipping" and move on; don't invent one.

```sh
swiftlint --fix        # auto-corrections first
swiftlint              # then see what is left
```

- **Fix every error.** Errors gate the run.
- **No warning hunt**, but fix any warning on a line this session touched. Report the warning count.
- `swiftlint` not installed → say so (`brew install swiftlint`), continue to the build, and note it in
  the report.

## 2. Build the app

```sh
xcodebuild build -scheme <scheme> -destination '<destination>'
```

Fix every compile error and re-run until `** BUILD SUCCEEDED **`. Compiler warnings introduced by
recent changes are worth fixing; the pre-existing pile is not this run's job.

## 3. Build for testing — this is not optional

```sh
xcodebuild build-for-testing -scheme <scheme> -destination '<destination>'
```

`xcodebuild build` compiles the **app target only**: a test file that does not compile still reports
`** BUILD SUCCEEDED **`. Look for `** TEST BUILD SUCCEEDED **`, and fix test-target compile errors
here (ambiguous type lookups from modules XCTest pulls in, a helper drifted from the API it tests, a
renamed symbol). Check the repo's known gotchas before inventing a theory.

## 4. Run the unit tests

Reuse the build from step 3 — do not rebuild:

```sh
xcodebuild test-without-building -scheme <scheme> -destination '<destination>' \
  -only-testing:<UnitTarget> [-only-testing:<OtherUnitTarget> ...]
```

Naming the unit targets keeps the UI suites out (`-skip-testing:<UITarget>` works too); be sure no UI
target runs.

### The fix loop

For each failure, in this order:

1. **Read the actual assertion**, not just the test name — the message, expected vs actual, and the
   file and line it points at.
2. **Decide who is wrong: the code or the test.** Both happen. Say which you concluded and why.
3. **Fix it**, minimally.
4. **Re-run the narrowest thing that proves it** —
   `-only-testing:<Target>/<TestClass>/<testMethod>` — then widen back to the full unit run before
   declaring green.
5. **Any fix touching app or test source means step 3 again** (`build-for-testing`) before the next
   test run: `test-without-building` re-runs a stale bundle.

**A whole suite failing identically smells environmental.** Before treating it as an app defect,
check the repo's known gotchas and try the runtime the docs require.

**Stop rather than churn.** If the same test fails three times running and your understanding has not
advanced, stop and report: what fails, the assertion, what you tried, and your best reading.

**Flakes get named, never absorbed.** A test that passes on a re-run with nothing changed is named in
the report as non-deterministic; a re-run pass never stands in for a fix.

## 5. Record the run

So `/swift-verify-ui` can skip what this run did, write a state file inside `.git` (never the working
tree):

```sh
cat > "$(git rev-parse --git-dir)/swift-verify-state.json" <<EOF
{
  "finished_at": "$(date -u +%FT%TZ)",
  "head": "$(git rev-parse HEAD)",
  "tree_fingerprint": "$( { git status --porcelain; git diff HEAD; } | shasum | cut -d' ' -f1 )",
  "scheme": "<scheme>",
  "destination": "<destination>",
  "unit_targets": ["<UnitTarget>"],
  "ui_targets": ["<UITarget>"],
  "lint": "clean|skipped|<n> warnings",
  "build": "passed",
  "build_for_testing": "passed",
  "unit_tests": "passed|<n> failing"
}
EOF
```

Write it **only when the ladder actually got that far**, and record honestly what each stage did: the
UI skill trusts it and skips the work.

## 6. Post the stage on the item

Only after a run past preflight, on a clean `git status --porcelain`: an uncommitted fix means no SHA
names what went green. The item is the open PR's `Refs #N` or `Refs <owner>/<repo>#N`
(`gh api 'repos/<owner>/<repo>/pulls?state=open&head=<owner>:<branch>' --jq '.[].body'`), else —
where `.roadmap` says `kind: github-issues` — the branch (`41-…` → #41). Several items, a branch
disagreeing with `Refs`, or no `roadmap` label: post nothing. Shape: Sidebar's `docs/item-flow.md`,
keys verbatim:

````markdown
<!-- sidebar:stage -->
**Verified** · swift-verify · clean

```yaml
stage: verified
verdict: clean
by: swift-verify
sha: 4f2a9c1
```

214 unit tests passed on iPhone 17 Pro; UI suites not run.
````

`failed` if anything is still red; `sha` is `git rev-parse --short HEAD`; never `by: owner`.
Post with `gh api repos/<owner>/<repo>/issues/<N>/comments -F body=@<file>`;
failing that, print it and ask the user to post it.

## 7. Report

Tell the user, briefly:

- **Destination** used, and if it wasn't the obvious default, why.
- **Lint** — clean, fixed *n* errors, *n* warnings outstanding, or not installed.
- **Build** and **build-for-testing** — passed, or what had to be fixed.
- **Unit tests** — count passed, and every failure that had to be fixed, with the one-line diagnosis
  (code was wrong / test was wrong).
- **Anything still red**, plainly, up front.
- **What changed on disk**, since the user will review and commit it themselves.
- **Stage** — its URL, or why none was posted.

Then offer `/swift-verify-ui` if the project has UI targets — noting it will run only the UI suites,
because this run is already recorded.
