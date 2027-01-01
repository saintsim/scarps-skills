# roadmap-item — the spec, before any code

Read from `issues.md` §4; issues flow only (`markdown.md` keeps its own Gate 1). After the three
marks and the reading, before the first code commit: §1 size → §2 mockup → §3 post → §4 review →
§5 build or stop. §6 is not a session step; §7 is for a resume.

**The shape is saintsim/Sidebar's `docs/item-flow.md`** (*The spec comment*, *The `spec` stage*),
parsed by `sidebar/issues.py`. Copy the markers, yaml fence and keys verbatim: a block that does
not parse drops the whole spec.

## 1. Size it, and set lane, tier and visible

Read the code the item will touch first. Each value is a call the owner could make the other way;
put a doubtful one under *Assumptions*.

- **`visible`** — `true` if the change shows in the running product's UI or output (a screen, copy,
  a colour, an error message, what a command prints). Source, docs, tests, a README and a skill's
  text never are. Write `true` or `false`, never `yes` or `no`.
- **`lane`** — `look` (the UI changes: the owner is shown a screenshot first), `play` (how the app
  is used changes: the owner tries it), else `logic` — including a bug fix or performance work the
  session proves itself, such as a UI test that fails before the fix and passes after. `look` and
  `play` are always visible. The lane is a proposal: the project's manager makes the final call,
  and the owner asking for a demo wins.
- **`tier`** — `high` if it changes a shape another repo reads, deletes or migrates user data,
  touches credentials, permissions or money, or is hard to undo; `low` if nothing that runs changes
  (docs, comments, tests — in a skills repo a skill's text runs, so it is not low); else `normal`.
- **`size`** — **S**: one observable behaviour in about one file, and never visible, high-tier or
  carrying a question (any of those makes it M). **L**: the full spec would pass one screen or ten
  Behaviour criteria, or the item is several deliverables. **M**: the rest.
- **`questions`** — how many block the build: two sensible builders would diverge and nothing
  decides it. Routine judgement (naming, layout, helpers, test structure) is never a question.

## 2. Mockup — visible changes only

Cut the branch now (`issues.md` §5), draw `docs/mockups/<N>-<slug>.svg`, commit it alone and push
(`git push -u origin <N>-<slug>`). Link it by its full blob URL on the branch. Push refused → link
the path and say it is unpushed. **Whenever a later revision changes what the mockup shows, redraw,
commit and push it before posting that revision.** Not visible → *Mockup* says `none`.

## 3. Write and post

`git fetch --quiet origin`; the default branch is
`git remote show origin | sed -n 's/.*HEAD branch: //p'`. Write the spec to a scratch file (the
review edits that file), then post it.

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

**Intent** The owner wants to see which items wait on them from the Board tab.

**Behaviour**
1. An item whose spec awaits the owner shows an amber outlined chip reading "spec".
2. Tapping the chip opens the spec comment on GitHub.

**Not doing** Drawing the spec's text on the board.

**Assumptions** The chip reuses the *awaiting your verification* pill's colour.

**Questions**
1. Show the chip for a visible-only spec too? — default: yes, it still waits on the owner.

**Touches** `web/src/board/Chip.tsx`, `web/src/board/Chip.test.tsx`

**Mockup** https://github.com/saintsim/Sidebar/blob/254-board-chip/docs/mockups/254-board-chip.svg

**Proof** 1 → unit test on the chip's state · 2 → screenshot of the tap target
````

- **M**: all eight headings in that order; *Questions* says `none` when `questions: 0`, and the
  count always equals the list. Cap: one screen, under ten criteria, else it is L.
- **L**: the same form about a split, not the whole item — one Behaviour criterion per proposed
  part, and question 1 is the split: "Split #N into (a) …, (b) …? — default: yes; on your word this
  session raises each part with `/roadmap-new` and builds none".
- **S**: the block with `size: S`, `visible: false`, `questions: 0`, then one line each for
  **Intent**, **Behaviour** and **Proof**.
- `sha` is `git rev-parse --short origin/<default-branch>`; `branch` is the item branch if §2 cut
  it, else the default branch. `session` is the start comment's uuid on a Mac, its `link` on a
  cloud session; omit it if there is none.

**Append-only: never edit a spec**; a revision is a new comment, and the newest stands. Post with
`gh issue comment <N> --body-file <file>`, else
`gh api repos/<owner>/<repo>/issues/<N>/comments -F body=@<file> --jq .html_url`, else the
`mcp__github__*` comment tool. None works → print it, ask the owner to post it, and wait for its
URL. The id is the number after `#issuecomment-`.

## 4. Review — M and L

**S skips it** and builds (§5); how a board reads it is in saintsim/Sidebar `docs/item-flow.md`.

Otherwise run `/plan-review spec #<N> <spec comment URL> <spec file>` with the Skill tool. It
reviews, posts any revised spec and the `spec` stage, and reports the verdict, rounds and the
**final** spec's URL — work from that one. First check the loaded text has a *Spec mode* section;
an older copy does not — abandon it unrun.

**Not installed, too old, or ended without posting a stage** → say which, ask whether to build on
the unreviewed spec, and build nothing meanwhile. Never review it yourself. If the owner says
build, post their `approved` (§5) noting it was unreviewed.

## 5. Build or stop

**Stop** if the final spec has questions above 0 (or a `questions` verdict), `visible: true`,
`tier: high` or `size: L` — the same four that make the board read *spec awaiting you*. **On every
surface, whatever the opening message waived**: those skip Gate 2, not this. Say in one line what
you need, with the spec's URL, and build nothing beyond §2's mockup. **Never proceed on the defaults
after a wait** — silence, a resume or a new day is not the owner's word.

Record the owner's answer as a `spec` stage, `by: owner`, naming the spec answered, `session` as in
§3, posted like the spec. Never inferred:

- **"go" with nothing to change → `approved`**, and build. On an L a bare "go" agrees to the
  split; building it whole needs those words, quoted.
- **Answers or changes → `answered`**, then a revised spec (`questions:` re-counted), §4, and the
  four rules again. If the same words also said to build and the re-review added nothing, post
  `approved` on the revised spec, quoting them, and build.
- **An L's split agreed → `answered`**, quoting the agreement. Raise each part with `/roadmap-new`
  naming #N (not installed → print each title and body for the owner), build none, leave #N open and
  tell the owner it is covered by the new items (theirs to close or keep with `/roadmap-edit`), and
  take `in-progress` off if the latest start comment is this session's.

````markdown
<!-- sidebar:stage -->
**Spec answered** · by the owner

```yaml
stage: spec
verdict: answered
spec: 8259438664
by: owner
session: 9f2c1e04-7a3b-4d51-8c6e-2b0f4a7d9e13
```

The owner answered Q1 "no"; a revised spec follows.
````

`approved` is the same block with `verdict: approved`.

**Otherwise build at once**; the owner reads the spec on the PR. If reality contradicts the spec
mid-build, stop, post a revised spec, and run §4 and §5 again.

**Over the queue limit (#40, once it lands)**: still write and review the spec, then stop, naming
the PRs to merge first.

## 6. Earning its keep — for the owner, not a session

For the fortnight before this file merged and the fortnight after, count per merged `Refs #N` PR
the follow-up rounds: Gate 2 repeats after a reported problem, plus owner-requested pushes after
Delivered. Group by `size`; where a size's count does not fall, the owner may drop the spec for it.

## 7. Resuming

With a spec, the newest one and the stages naming it govern, whatever the branch holds. Without one,
Gate 1 runs only if the branch has nothing beyond a mockup.

| Found | Do |
| --- | --- |
| no spec, nothing beyond a mockup | §1 |
| no spec, code on the branch | no spec; rejoin the build |
| spec, no stage, M or L | §4 |
| spec, no stage, S | build |
| `clean`, none of the four held | build |
| `clean` with one held, or `questions` | wait, unless the owner has answered since |
| `approved` | build |
| `answered`, no newer spec | revised spec (§5) — unless it agreed an L's split: raise any part not yet raised |
| build stage or Delivered newer than the spec | retired; rejoin the build |
