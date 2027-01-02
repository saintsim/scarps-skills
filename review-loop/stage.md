# The stage comment — once per verdict on a pushed head

Where the PR's item is a roadmap issue, the verdict goes on it as a `<!-- sidebar:stage -->`
comment, whether `/roadmap-item` called the loop or the owner ran it by hand. The shape is
saintsim/Sidebar's `docs/item-flow.md` (*The stage comment*); a stage that breaks it is dropped whole.
Append-only: never edit an earlier stage, and never post one per round.

**The reviewed code must be a pushed commit on an open PR**, or post nothing:

- an open PR has this branch as head:
  `gh api 'repos/<owner>/<repo>/pulls?state=open&head=<owner>:<branch>'`, or
  `list_pull_requests` (`gh pr list` is GraphQL, refused on cloud sessions);
- `git status --porcelain` is empty;
- `git rev-parse HEAD` equals `git rev-parse @{u}`; an `@{u}` error counts as unpushed.

**Resolve the item, in this order:**

1. **The PR body's `Refs`.** `Refs <owner>/<repo>#N` names that repo's issue whatever `.roadmap`
   says, and the label read and the comment go to that repo; a bare `Refs #N` counts only where
   this repo's `.roadmap` says `kind: github-issues`.
2. **Else the branch**, only where `.roadmap` says `kind: github-issues`: `41-…` → #41; `rm-NN-*`
   → the issue titled `RM-NN — …`.
3. **The issue carries the `roadmap` label**: `issue_read` (`get_labels`), or
   `gh api repos/<owner>/<repo>/issues/<N> --jq '.labels[].name'`.

Post nothing, and say why in the report, when: a gate above fails; nothing resolves; several items
are named; the branch's number and a bare `Refs #N` disagree; the issue is unlabelled. Where the
labels cannot be read, or a gate fails because the code is not yet pushed or not yet on an open PR,
also print the comment for the owner to post.

Post one comment, keys verbatim:

````markdown
<!-- sidebar:stage -->
**Reviewed** · round 3 · clean

```yaml
stage: reviewed
verdict: clean
round: 3
sha: 4f2a9c1
branch: 41-issues-roadmap
session: https://claude.ai/code/session_017wSwKg7FYMenuCMUTo5Grw
```

Fable returned CLEAN after three rounds; one finding deferred as #57.
````

- **`verdict`**: `clean` for `CLEAN` or `CLEAN_AFTER_NITS`; `findings` when the safety cap or
  oscillation stopped the loop, once its committed rounds are pushed. Never `failed`.
- **`round`**: review rounds run, not counting the nit-fixing finish. **`sha`**:
  `git rev-parse --short HEAD`.
- **`session`**: the `session:` of this session's start comment on the item, else the claude.ai URL
  your system prompt names, else omit it. Never `CLAUDE_CODE_SESSION_ID`, which cloud sessions set too.
- **A red check's fix is a second verdict.** Once re-reviewed and pushed, post another `reviewed`
  stage at the new head with `round` N+1: `clean`, or `findings` if the reviewer returned
  `NEEDS_WORK`.

**A clean review is not a verification**, and asks nobody to test: where a manager exists it reads
the Delivered comment's *Try it* and decides whether the owner is needed; with none, the owner
reads it. Only if the owner says, in
their own words, that they tested it and it is good, post
their stage at the head they tested (ask if it has moved); a reported problem is `verdict: failed`,
headed **Verified** · by the owner · failed:

````markdown
<!-- sidebar:stage -->
**Verified** · by the owner · clean

```yaml
stage: verified
verdict: clean
by: owner
sha: 4f2a9c1
```

The owner tested the PR's head and said it is good.
````

**Access:** `add_issue_comment`, else
`gh api repos/<owner>/<repo>/issues/<N>/comments -F body=@<file>`; failing both, print the comment
and ask the user to post it.
