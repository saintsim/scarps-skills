# The stage comment `/swift-verify-ui` writes — `verified`, `by: swift-verify`

The shape is saintsim/Sidebar's `docs/item-flow.md` (*The stage comment*); a stage that breaks it
is dropped whole. **At most one stage per run**, append-only: never edit one.

## When

Only on an empty `git status --porcelain`: what ran on HEAD plus edits has no SHA. Rules 1 and 2
post — the first that applies; rule 3 reports, whatever was posted:

1. **The first time a UI suite goes red on a clean tree**, before the fix loop edits anything →
   post `failed` at that SHA now, and nothing more this run. If an untouched re-run then passes, the
   `failed` stands; the report names the suite as flaky.
2. **Otherwise at the end of the run**, on a clean tree → `clean` only when the ladder (reused from
   the state file or run this session) and every UI suite passed; else `failed`. The ladder still red
   after `/swift-verify` → `failed`, UI suites not run. No UI targets → the ladder's verdict — but
   when the ladder was reused from the state file, post nothing: `/swift-verify`'s stage stands.
3. **A dirty tree at the end** → post nothing more; say so in the report, and that the item's latest
   stage, if any (this run's `failed`, or an earlier one), still stands until a committed re-run.

## Resolve the item, in this order

1. **The open PR's `Refs`**:
   `gh api 'repos/<owner>/<repo>/pulls?state=open&head=<owner>:<branch>' --jq '.[].body'`
   (`gh pr list` is GraphQL, refused on cloud sessions). `Refs <owner>/<repo>#N` names that repo's
   issue whatever `.roadmap` says, and the comment goes to that repo; a bare `Refs #N` counts only
   where this repo's `.roadmap` says `kind: github-issues`.
2. **Else the branch**, only where `.roadmap` says `kind: github-issues`: `41-…` → #41; `rm-NN-*` →
   the issue titled `RM-NN — …`.
3. **The issue carries the `roadmap` label**:
   `gh api repos/<owner>/<repo>/issues/<N> --jq '.labels[].name'`.

Post nothing, and say why in the report, when: nothing resolves; several items are named; the
branch's number and a bare `Refs #N` disagree; the issue is unlabelled. Where the labels cannot be
read, also print the comment for the owner to post.

## The comment, keys verbatim

````markdown
<!-- sidebar:stage -->
**Verified** · swift-verify-ui · clean

```yaml
stage: verified
verdict: clean
by: swift-verify
sha: 4f2a9c1
branch: 41-issues-roadmap
```

UI suites AppUITests (38 tests) passed on iPhone 17 Pro (iOS 26.2), on a ladder reused from
`/swift-verify`: lint clean, build, build-for-testing and 214 unit tests passed.
````

- **`verdict`**: `clean` or `failed` (and **Verified** · swift-verify-ui · failed). No other word.
- **`by: swift-verify`**, always — the contract's one verifier value. **Never `by: owner`**.
- **`sha`**: `git rev-parse --short HEAD`. **`branch`**: `git branch --show-current`.
- **`session`**, optional: the `session:` of this session's start comment on the item, else omit it.
- **The paragraph** names the UI suites run and the destination, whether the ladder was reused or
  run, and anything still red; where the UI suites were not run (ladder red, no UI targets), it
  says so.

**Access:** `gh api repos/<owner>/<repo>/issues/<N>/comments -F body=@<file>`; failing that, print
the comment and ask the user to post it.
