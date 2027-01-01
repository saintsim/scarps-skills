# The stage comment `/swift-verify` writes — `verified`, `by: swift-verify`

The shape is saintsim/Sidebar's `docs/item-flow.md` (*The stage comment*); a stage that breaks it
is dropped whole. One per run, append-only: never edit an earlier stage.

**When this invocation came from `/swift-verify-ui`, post nothing** and report the stage as left to
it: it posts the one stage for the whole run.

**Post only after a run that got past preflight, on an empty `git status --porcelain`.** A fix this
run made, or anything else uncommitted, means what went green is HEAD plus edits, which no SHA names:
post nothing, and say the stage waits for the owner to commit and re-run.

**Resolve the item, in this order:**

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

Post one comment, keys verbatim:

````markdown
<!-- sidebar:stage -->
**Verified** · swift-verify · clean

```yaml
stage: verified
verdict: clean
by: swift-verify
sha: 4f2a9c1
branch: 41-issues-roadmap
```

Lint clean; build, build-for-testing and 214 unit tests passed on iPhone 17 Pro (iOS 26.2).
````

- **`verdict`**: `clean` when every rung passed; `failed` (and **Verified** · swift-verify · failed)
  when anything is still red at the end. No other word.
- **`by: swift-verify`**, always. **Never `by: owner`**: a green ladder is not the owner saying they
  tried it.
- **`sha`**: `git rev-parse --short HEAD`. **`branch`**: `git branch --show-current`.
- **`session`**, optional: the `session:` of this session's start comment on the item, else omit it.
- **The paragraph** says what passed, the destination and anything still red, and that the UI suites
  are **not** part of this verdict.

**Access:** `gh api repos/<owner>/<repo>/issues/<N>/comments -F body=@<file>`; failing that, print
the comment and ask the user to post it.
