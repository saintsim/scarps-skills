# The stage comment `/roadmap-item` writes — the owner's verdict

The shape is saintsim/Sidebar's `docs/item-flow.md` (*The stage comment*); a stage that breaks it
is dropped whole. Append-only, one per stage, the latest winning; **never edit an earlier one**.
`/review-loop` posts its own `reviewed` stage: never post one from here. Nothing here writes a
`testing` stage: there is no stop for the owner to test before the PR (`issues.md` *Touch points*).

**Access:** `add_issue_comment`, else
`gh api repos/<owner>/<repo>/issues/<N>/comments -F body=@<file>`; failing both, print the comment
and ask the user to post it.

## `verified`, `by: owner` — only on the owner's words

When the owner says they tried it and it is good — in any session on the item — post this at **the
commit they tried**: normally the latest `reviewed` stage's `sha`. A reported problem is the same
shape with `verdict: failed`, headed **Verified** · by the owner · failed, posted before you start
fixing (`issues.md` §8 says what follows).

````markdown
<!-- sidebar:stage -->
**Verified** · by the owner · clean

```yaml
stage: verified
verdict: clean
by: owner
sha: 4f2a9c1
```

The owner tried the PR's head and said it is good.
````

**Never without those words**: not a green build, a clean review, a Delivered comment or silence.
Words that say they did not try it ("haven't tried it, ship it anyway") post nothing, and nor does
a bare `/ship-now` or "ship it". If the head has moved since the last `reviewed` stage and you
cannot tell which commit they tried, ask.
