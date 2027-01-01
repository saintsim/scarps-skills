# roadmap-item — the spec, before any code

Read from `issues.md` §4. Section numbers are this file's own. It applies to the **issues flow
only**: the spec is a comment on the issue, and a markdown roadmap has no issue to carry one, so
`markdown.md` keeps its own Gate 1.

A session that builds its own reading of an item finds out it was wrong on the pull request, and
the fix is another round. So before any code the session writes down what it will build, an
independent reviewer checks it, and the owner sees it — but is only asked to act when it needs
them. The spec is sized to the work: a typo gets three lines, not a form.

**The shape is saintsim/Sidebar's `docs/item-flow.md`** (*The spec comment* and *The `spec` stage*);
its parser, `sidebar/issues.py`, is the authority. Keep the markers, the yaml fence and the keys
**verbatim** — a spec whose block does not parse is dropped whole, and the item reads as having
none. The heading line and the prose under the block are not parsed.

**Order:** §1 size → §2 mockup (a visible change only) → §3 write and post → §4 review → §5 build
or stop. All of it comes after `issues.md` §2's three marks and §3's reading, and before the first
code commit.

## 1. Size it — S, M or L — and set lane, tier and visible

Read the code the item will touch first: a spec written from the issue alone restates the issue.
Then set five values, each a call the owner could make the other way, so a doubtful one also goes
under *Assumptions*:

- **`lane`** — **`look`** if it changes what the owner sees (layout, copy, colour, an icon);
  **`play`** if it changes how something behaves under their hands (a gesture, motion, timing, what
  a tap does); **`logic`** otherwise — an engine, a parser, data, a skill's text.
- **`visible`** — `true` if anything the owner can see or feel changes. `look` and `play` are always
  `true`; `logic` usually `false`, but a new error message is `true`. Write the word `true` or
  `false`, never `yes` or `no`, which the parser refuses.
- **`tier`** — **`high`** if it changes a shape another repo reads (a marked comment, a wire
  format, an API), deletes or migrates the user's data, touches credentials, permissions or money,
  or would be hard to undo once merged; **`low`** if it changes no behaviour (docs, comments, tests
  alone); **`normal`** otherwise.
- **`size`**:
  - **S** — one observable behaviour, in about one file: a typo, a one-file fix. **An S is never
    visible, never `tier: high` and has no open question** — each of those needs the review and
    the owner's stop that S skips, so any one of them makes it M.
  - **L** — the spec will not fit **one screen of text with under ten Behaviour criteria**, or the
    item is really two or more deliverables. L stops for the owner and proposes a split (§5).
  - **M** — everything else.
- **`questions`** — how many questions **block the build**: ones where two sensible builders would
  diverge and neither the item, the code nor `CLAUDE.md` decides. Routine judgement — naming, file
  layout, which helper to reuse, test structure — is never a question; make the call, and list it
  under *Assumptions* if the owner could reasonably want it the other way.

## 2. The mockup — a visible change only

For `visible: true`, draw the **SVG mockup now**, while changing it is free, not at the PR. Cut the
branch first (`issues.md` §5, the same name it would get anyway), write the mockup to
`docs/mockups/<N>-<slug>.svg`, commit it alone, and push so the spec can link it:

```sh
git add docs/mockups/<N>-<slug>.svg && git commit -m "Mockup for #<N>, before any code"
git push -u origin <N>-<slug>
```

Link it from the spec's **Mockup** heading by its full URL,
`https://github.com/<owner>/<repo>/blob/<N>-<slug>/docs/mockups/<N>-<slug>.svg`. If the push is
refused, link the path alone and say in the spec's paragraph that the mockup is committed but not
pushed. A mockup is not code: this commit comes before the build, and `/ship-now` later carries it
on the same branch. `visible: false` draws nothing, and the heading says `none — nothing visible
changes`.

## 3. Write it and post it

Fetch first, so the commit is current: `git fetch --quiet origin`. Then write the spec to a file in
the scratchpad (the review reads that file), and post it as a new comment.

**M and L — the full form** (Sidebar's worked example, with this skill's values):

````markdown
<!-- sidebar:spec -->
**Spec** · #254 · size M · lane look · tier normal

```yaml
size: M
lane: look
tier: normal
visible: true
questions: 1
sha: 4f2a9c1
branch: 254-board-chip
session: 9f2c1e04-7a3b-4d51-8c6e-2b0f4a7d9e13
```

**Intent** The owner wants to see which items wait on them from the Board tab, without opening each one.

**Behaviour**
1. An item whose spec awaits the owner shows an amber outlined chip reading "spec".
2. Tapping the chip opens the item's spec comment on GitHub.

**Not doing** Drawing the spec's text on the board; a count in the tab bar.

**Assumptions** The chip reuses the *awaiting your verification* pill's colour rather than a new one.

**Questions**
1. Should a spec with only a visible change (no questions) show the chip too? — default: yes, since it still waits on the owner.

**Touches** `web/src/board/Chip.tsx`, `web/src/board/Chip.test.tsx`

**Mockup** https://github.com/saintsim/Sidebar/blob/254-board-chip/docs/mockups/254-board-chip.svg

**Proof** 1 → unit test on the chip's state · 2 → screenshot of the tap target
````

- **The eight headings, in that order**, every one present: *Intent* (who wants what, and why now —
  one or two lines), *Behaviour* (numbered, observable, each provable by a test or a picture),
  *Not doing*, *Assumptions*, *Questions* (each with the writer's default; `none` when there are
  none, and then `questions: 0`), *Touches* (files and areas), *Mockup*, *Proof* (each criterion →
  how it will be shown). `questions:` must equal the number under *Questions*.
- **`sha`** is `git rev-parse --short origin/<default-branch>` — the code the spec was read against.
  **`branch`** is the item's branch when §2 cut it, else the default branch's name. Both are written;
  the parser needs at least one.
- **`session`** is the same value as this pick-up's start comment (`issues.md` §2). If §2 could not
  establish one, leave the key out — a spec, unlike a start, is posted without it.
- **Cap:** one screen of text and under ten Behaviour criteria. Past it, the size is L.

**S — three lines and the block.** Same marker, same keys, `size: S`, `visible: false`,
`questions: 0`; under the block, one line each for **Intent**, **Behaviour** and **Proof**, in that
order. The other five headings are left out: an S has nothing to put in them by definition (§1),
and only the block is parsed.

````markdown
<!-- sidebar:spec -->
**Spec** · #61 · size S · lane logic · tier low

```yaml
size: S
lane: logic
tier: low
visible: false
questions: 0
sha: 4f2a9c1
branch: main
session: 9f2c1e04-7a3b-4d51-8c6e-2b0f4a7d9e13
```

**Intent** `README.md` spells `/ship-now` as `/ship` in its install section; correct it.

**Behaviour** 1. Every mention of the skill in `README.md` reads `/ship-now`.

**Proof** 1 → `grep -n '/ship\b' README.md` finds none.
````

**Append-only, like the start comment: never edit a spec.** A revised spec is a new comment, and the
newest one stands. Post with `gh issue comment <N> --body-file <file>`; on a cloud session, where
`gh issue` is refused, `gh api repos/<owner>/<repo>/issues/<N>/comments -F body=@<file>`; or the
`mcp__github__*` comment tool where it is loaded. If none works, **print the exact comment and ask
the owner to post it**, then wait for them to say it is posted — the review names the comment by
its id, so there is nothing to review until it exists. Capture the comment's URL; its id is the
number after `#issuecomment-`.

## 4. The review — M and L only

**S skips the review** and goes straight to §5's build. It posts no `spec` stage, so a board reads
the S item as *spec in review* until the build's first stage or Delivered comment retires it.

For M and L, run **`/plan-review` in spec mode** with the **Skill** tool:

```
/plan-review spec #<N> <spec comment URL> <path to the spec file>
```

It spawns an independent Fable reviewer, fixes every finding in the file, hands the fixes back to
the same reviewer, posts the revised spec as a new comment if the file changed, and posts the
verdict as the `spec` stage comment naming the spec it judged. It returns the verdict (`clean` or
`questions`), the number of rounds, and the URLs of the final spec and of the stage. **Take the
final spec from its report** — after a revision, that is the newest comment, not the one §3 posted.

**If `/plan-review` is not installed, or predates spec mode** (its `SKILL.md` has no *Spec mode*
section), say so and ask the owner whether to build on the unreviewed spec or stop until it is
installed. Never review the spec yourself in its place: the point is a second reader.

## 5. Build, or stop for the owner

**Stop** when the reviewed spec — the newest, as `/plan-review` reported it — has **any** of:
questions above 0 (or a `questions` verdict), `visible: true`, `tier: high`, or `size: L`. These are
the same four that make saintsim/Sidebar's board read *spec awaiting you*, so the board and the
session agree on when the owner is needed.

To stop: the spec and its stage are already posted. Say in **one line** what is needed — "#254's
spec asks one question and changes what you see: answer it, or say go" — with the spec's URL, and
**build nothing**: no code, no commits beyond §2's mockup. For **L** the line proposes the split,
and the spec's *Questions* carries it as question 1 (`default: raise these as separate items with
/roadmap-new once you agree`); never raise the items yourself.

**Never proceed on the defaults after a wait** (the owner's decision, 2026-12-31). A default says
what the writer would do; it is not permission to do it. Silence, a timeout, a resumed session or a
new day changes nothing: the build waits for the owner's own words.

**When the owner answers**, record it as a `spec` stage with `by: owner`, in saintsim/Sidebar's
shape, naming the spec they answered. Neither verdict is ever inferred, and a reviewer never writes
them:

- **"go", "approved", "build it" or equivalent → `verdict: approved`.** The defaults stand, and the
  build starts.
- **Answers to the questions → `verdict: answered`.** Fold the answers into a revised spec
  (`questions:` drops accordingly), post it as a new comment, and run §4 on it. Then decide again
  by the four rules above: a visible change, a high tier or an L still stops, because the owner
  answered questions, not the revised whole. **One exception:** when the same words both answered
  and said to build ("Q1 is no — then go ahead"), and the reviewer's only changes were the owner's
  own answers, post `approved`, `by: owner`, naming the revised spec and quoting their words in the
  paragraph, and build.

````markdown
<!-- sidebar:stage -->
**Spec approved** · by the owner

```yaml
stage: spec
verdict: approved
spec: 8259438664
by: owner
session: 9f2c1e04-7a3b-4d51-8c6e-2b0f4a7d9e13
```

The owner said "go" in the session; the defaults to its questions stand.
````

Post it the same way as the spec (§3), with the same fallback.

**Otherwise build at once.** A spec with no questions, nothing visible, a tier below high and a size
below L does not wait: the owner reads it on the pull request. Return to `issues.md` §5 and build
exactly what the spec says. If reality contradicts the spec mid-build, stop and say so, as
`issues.md` §6 says of the item — a build that drifts from its spec makes the spec a false record.

**Over the queue limit, spec but do not build** (the owner's decision, 2026-12-31). saintsim/scarps-skills#40
adds limits at pick-up on how many PRs may wait on the owner. Where a pick-up check from it is in
the skill and reports the owner over the limit, §1–§4 still run — a reviewed spec costs the owner
nothing — and the session then stops as above, saying the queue is full and naming the PRs to merge
first, whatever the four rules say. Until #40 lands there is no limit to be over.

## 6. Is it earning its keep?

This step costs a review per item, so it has to pay for itself in fewer rounds after hand-off.
For the fortnight before it landed (the merge date of the pull request that added this file) and
the fortnight after, count per merged pull request the **follow-up rounds**: each batch of changes
the owner asked for after the first hand-off, at Gate 2 or on the pull request. Group the after
fortnight by the spec's `size`. **Where a size's number does not move, drop the spec for that
size** — an owner's call, made as an edit to this file, never by a session on its own reading.
