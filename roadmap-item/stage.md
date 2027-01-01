# The stage comments `/roadmap-item` writes — Gate 2 and the owner's verdict

The shape is saintsim/Sidebar's `docs/item-flow.md` (*The stage comment*); a stage that breaks it
is dropped whole. Append-only, one per stage, the latest winning; **never edit an earlier one**.
`/review-loop` posts its own `reviewed` stage: never post one from here.

**Access:** `add_issue_comment`, else
`gh api repos/<owner>/<repo>/issues/<N>/comments -F body=@<file>`; failing both, print the comment
and ask the user to post it.

## `testing` — as Gate 2 stops

After the commit, as you hand back (§8), post this, keys verbatim:

````markdown
<!-- sidebar:stage -->
**Testing** · Gate 2 · handed back to the owner

```yaml
stage: testing
sha: 4f2a9c1
branch: 41-issues-roadmap
session: 9f2c1e04-7a3b-4d51-8c6e-2b0f4a7d9e13
```

Built and committed; waiting for the owner to try it.
````

- **`sha`** is `git rev-parse --short HEAD`, the commit handed back. No `verdict`.
- **`session`** is the start comment's (§2); leave it out if §2 had none, and post anyway.
- **Every hand-back posts its own**, the second after a reported problem as well as the first.
- **A skipped Gate 2 posts nothing**: a cloud session not asked to stop, or a waiver.

## `verified`, `by: owner` — only on the owner's words

When the owner says they tested it and it is good — the go-ahead that ends Gate 2, or the same words
later in any session on the item — post this at **the commit they tested**: the latest `testing`
stage's `sha`, or the `reviewed` stage's when they verify the PR after review. A reported problem
is the same shape with `verdict: failed`, headed **Verified** · by the owner · failed, posted before
you start fixing.

````markdown
<!-- sidebar:stage -->
**Verified** · by the owner · clean

```yaml
stage: verified
verdict: clean
by: owner
sha: 4f2a9c1
```

The owner tested it at Gate 2 and gave the go-ahead.
````

**Never without those words**: not a green build, a clean review, a skipped gate or silence. A
go-ahead that says they did not test ("haven't tried it, ship it anyway") posts nothing, and nor
does a bare `/ship-now` or "ship it" on a session whose Gate 2 never ran. If the head has moved since
the last `testing` or `reviewed` stage and you cannot tell which commit they tested, ask.
