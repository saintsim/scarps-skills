---
name: plan-review
description: Loop an independent Fable sub-agent review and fix cycle over markdown plans — roadmap items, build specs, project READMEs — until Fable judges them clean. For intent-only repos (e.g. Open-Road) where review-loop's code dimensions don't apply. Also has a slim spec mode, `/plan-review spec #N <comment URL> <file>`, that reviews one roadmap item's spec comment before any code and posts the verdict on the issue as its `spec` stage. Findings too big to fix now, and owner-only calls, are recorded in the project's deferred-review log — never silently ignored.
user-invocable: true
allowed-tools: Read, Grep, Glob, Edit, Write, Bash, Agent, SendMessage
---

You are running an **iterative, independent review loop over markdown plans** — roadmap items, build
specs, project READMEs and CLAUDE.md conventions in an intent-only repo. A **Fable sub-agent is the
reviewer/judge**; **you (the orchestrator) do all the fixing**; the loop repeats until the *same*
sub-agent reports the plans clean. It runs **unattended** — do not stop to ask for approval between
rounds.

This is the plans counterpart of `/review-loop`. Code dimensions (bugs, tests, performance) don't
apply to a repo that holds **intent, not code** — but plans fail in their own ways: frontmatter that
breaks the schema, references that dangle, claims that drift from reality, and ambiguity that makes
an implementing agent build the wrong thing. Those are what this loop hunts.

The loop's value is an **independent second model**, so keep the roles separate:
- **Fable = reviewer only.** It returns findings and a verdict. It must **not** edit files, and you
  do not tell it to invoke any skill — give it the self-contained instructions below.
- **You = fixer.** Apply every fix, then hand the fixes back to the *same* sub-agent for an honest
  re-review.

## Scope

From `$ARGUMENTS`:
- No arguments → the working diff: `git diff` plus staged/unstaged changes, falling back to
  `git diff main...HEAD` (or `master`) if the working tree is clean.
- An item id (e.g. `RM-05`), file, directory, or project name → that scope, plus everything that
  references it.
- `"all"` or a project folder → audit that whole plan set against the repo's rules.
- `spec #<N> <spec comment URL> [<file>]` → **spec mode**: one roadmap item's spec comment, reviewed
  before any code. Read *Spec mode* below and follow it instead of the rest of this section and
  *The loop*'s round 1 prompt; the relay, fix, self-review and re-review steps still apply as it
  says.

**Not for recording an item done.** This loop is for plans that are new or restructured — a newly
written item, a renumbering, a deliberate `depends_on` rework, a spec reconciliation — so that an
implementing agent can build against them. Marking an item `done` is not that, even though it edits
`depends_on` and touches the README: it is bookkeeping, verified by the roadmap repo's validator or
by hand-check. If you were sent here to record a completion, **stop and hand back** — the done-flip
does not gate on this review.

Run `git status` and `git branch --show-current` first. Then **identify the repo's authority
documents** — the schema/contract doc (e.g. `SCHEMA.md`), the repo-root CLAUDE.md, and any
per-project CLAUDE.md/README covering the scope — and name them in the reviewer's prompt. Report the
resolved scope before starting round 1.

## Spec mode — one spec, before any code

What `/roadmap-item` runs at its Gate 1 (`roadmap-item/spec.md` §4), and what anyone can run by hand
on a spec comment. The review is small because the spec is: a page, judged on whether it can be
built as written. It posts its verdict to the issue itself, so the board sees it whichever skill
called it.

**The shape is saintsim/Sidebar's `docs/item-flow.md`** (*The spec comment*, *The `spec` stage*),
and `sidebar/issues.py` is the authority on it. Read it from GitHub, not from memory:
`gh api repos/saintsim/Sidebar/contents/docs/item-flow.md --jq .content | base64 -d`. saintsim/Sidebar
is private, so a session whose token cannot reach it — a cloud session in another repo may well be
one — falls back to the rules below, and tells the reviewer and the report that it did. They are
copied from that file at Sidebar `22a6f9a`, read 2027-01-01, and the live file wins wherever the two
differ:

- A spec is **dropped whole** when its ```` ```yaml ```` block is missing or does not parse; `size`
  is not S, M or L, `lane` not logic, look or play, or `tier` not low, normal or high; `visible` is
  not the word `true` or `false`; `questions` is not a whole number from 0 to 999; or there is
  neither a 7–40 hex `sha` nor a `branch`. `session` is lenient.
- A `spec` stage is **dropped** when `verdict` is not `clean`, `questions`, `approved` or
  `answered`; `approved` or `answered` lacks `by: owner`; or `spec` is neither a comment id nor a URL
  ending `#issuecomment-<id>`. It carries no `sha`.

**Inputs.** The issue `#<N>` on the repo you are in, the spec comment's URL, and the local file
holding the spec's text. No file given → write the comment's body to one in the scratchpad
(`gh api repos/<owner>/<repo>/issues/comments/<id> --jq .body`). The file is what gets fixed; the
posted comment is **never edited or deleted** — a spec, like a start comment, is append-only.

**The reviewer.** One Fable sub-agent, spawned and re-used exactly as in *The loop* (same model,
medium effort, review only, the same agent id for every round). Give it the spec file, the issue
body (`gh issue view <N>`, or `gh api repos/<owner>/<repo>/issues/<N>` where `gh issue` is
refused), every `Depends on:` issue, the repo's `CLAUDE.md`, `docs/item-flow.md`, and the
definitions of size, lane, tier and visible from `roadmap-item/spec.md` §1 — read from the
`roadmap-item` skill's directory (`~/.claude/skills/roadmap-item/spec.md`, or this repo's copy). If
no copy is installed, say so, and tell the reviewer to judge those values on their plain meaning.
Ask it to read the code the spec's *Touches* names, at the spec's `sha` or `branch`, and to check:

1. **Divergence** — would two sensible builders, reading only this spec, build different things?
   Is each Behaviour criterion observable, rather than a restatement of the intent?
2. **Contradiction** — with `CLAUDE.md`, a contract another repo reads, a dependency, the issue's
   *Scope*, *Done when* or *Deliberately not*, or the code as it stands.
3. **Testability** — every Behaviour criterion has a Proof entry that would actually show it, and
   no Proof entry names a criterion that does not exist.
4. **Shape** — the yaml block parses and survives every *Dropped whole* rule in `docs/item-flow.md`;
   `questions:` equals the number under *Questions*; an M or L carries the eight headings in order,
   an S its three; the cap (one screen, under ten criteria) holds, or the size is L.
5. **The values** — size, lane, tier and visible fit the definitions. An S that is visible, high-tier
   or carries a question is wrong by definition.
6. **Questions** — each one genuinely blocks the build and carries a default; none is routine
   judgement. Name any blocking question the spec missed, and list separately every question **only
   the owner can settle**.

It returns numbered findings with severities and the verdicts of *The loop* (`NEEDS_WORK`,
`CLEAN_AFTER_NITS`, `CLEAN`), plus its list of owner questions.

**Each round** relay the findings in full, fix them in the file, self-review, and send the fixes back
to the same reviewer, as *The loop* says. An owner question goes into the spec's *Questions* with
your default, and `questions:` is raised to match — it is not yours to answer. **Nothing in spec
mode is deferred**: a finding you cannot settle becomes a question for the owner instead, because a
deferred flaw in a spec is built in.

**Cap: three rounds.** A spec that has not converged by then goes to the owner: put each open
finding under *Questions* with your default, and finish.

**When it ends:**
1. **If the file differs from the posted comment, post it as a new comment** — the revised spec, as
   the file stands after the last fixes (nits fixed under `CLEAN_AFTER_NITS`, or open findings moved
   under *Questions* at the cap, with `questions:` re-counted). It is now the newest spec, and the
   one the stage names.
2. **Post the `spec` stage**, naming that spec by its comment id. The verdict is **`questions`** when
   the final spec has `questions:` above 0, and **`clean`** otherwise. `round` is the number of
   review rounds run. `by: fable`. `session` as the spec's own: the calling session's uuid on a Mac,
   its start comment's `link` on a cloud session, or left out when there is none.

````markdown
<!-- sidebar:stage -->
**Spec reviewed** · round 2 · clean

```yaml
stage: spec
verdict: clean
round: 2
spec: 8259438664
by: fable
session: 9f2c1e04-7a3b-4d51-8c6e-2b0f4a7d9e13
```

Fable returned CLEAN after two rounds; round 1 made criterion 3 observable and fixed its Proof.
````

Never write `approved` or `answered`: those are the owner's words, posted by the session they said
them to. Post both comments as `/roadmap-item` posts the spec — `gh issue comment <N> --body-file
<file>`, else `gh api repos/<owner>/<repo>/issues/<N>/comments -F body=@<file>`, else the
`mcp__github__*` comment tool — and if none works, **print each exact comment and ask the user to
post it**: the revised spec first, then wait for them to give its URL, and only then compose the
stage naming its id.

**Report** the verdict, the rounds, every finding and how it was fixed, the owner questions added,
and the URLs of the final spec and of the stage. Spec mode commits nothing: the spec lives on the
issue.

## The loop

### Round 1 — spawn the Fable reviewer

Spawn **one** Fable sub-agent with the **Agent** tool (`model: "fable"`,
`subagent_type: "general-purpose"`), and **keep its agent id** — every re-review goes back to this
*same* agent via `SendMessage`, so it remembers its earlier findings and can tell you honestly
whether anything changed.

**Reasoning effort:** run the reviewer at **medium** effort (the Agent tool's `effort`), not high —
medium is enough for this loop and high burns far more tokens for no gain in review quality.

Write the reviewer a thorough, self-contained prompt: the resolved scope, the authority documents by
path, and any invariants specific to this repo. Instruct it to:

1. **Review only — do not edit any files and do not invoke any skills.** Return findings; the
   orchestrator applies fixes.
2. Read the authority documents first, then every changed file in full, then every file that
   *references* the changed files — plans fail at the seams between documents more than inside any
   one of them.
3. **Verify, don't just read.** Plans make checkable claims — check them:
   - Run the repo's **validator** if one exists; otherwise parse every touched frontmatter block
     itself and check it against the schema.
   - Follow every relative **link** and section citation (`§2.7` style) in the changed text and
     confirm the target exists and says what the citation implies.
   - Confirm every referenced **item id** exists and its frontmatter agrees with what the reference
     claims (a `depends_on` id exists; a "done" claim matches `intent: done`).
   - Where the plan names artefacts in a **code repo** (branches, file paths, commands, measured
     numbers) and that repo is available locally, check them there — a claim about git is one git
     can answer.
   - State **what it verified and what it only read** — read-only areas are lower-confidence.
4. Check, at minimum, every dimension below, and give each finding a severity:
   **critical / major / minor / nit**.
5. Return a structured result: numbered findings (each with `file:line`, severity, category, and a
   concrete description) and an explicit verdict:
   - **`NEEDS_WORK`** — at least one finding of severity minor or above remains.
   - **`CLEAN_AFTER_NITS`** — everything remaining is nit-level (wording, punctuation, trivial
     phrasing). List the nits; the orchestrator fixes them and re-runs the mechanical checks, and
     **no further review round is needed**.
   - **`CLEAN`** — nothing remaining.

   Nits never gate the verdict on their own.

Review dimensions (make these explicit in the reviewer's prompt):
- **Schema adherence** — frontmatter carries exactly the keys the schema allows, with valid values;
  ids well-formed and padded per convention; no key the validator would reject.
- **Repo invariants** — the standing rules in the repo's CLAUDE.md files hold *after* this change.
  In Open-Road that means: exactly one item marked `next` (or the stated exception recorded);
  `intent` hand-owned, never inferred from a merged PR or green build; `blocked` derived, never
  declared — no item is `next` while a `depends_on` id isn't `done`; the README item table and its
  closing prose agree with every item's frontmatter; a roadmap PR recording an item `done` states
  its dependency on the code PR that merges first.
- **Reference integrity** — no dangling `depends_on`, no dependency cycles, no broken links, no
  stale section citations, no reference to an item saying something the item doesn't say.
- **Internal consistency** — the body agrees with its own frontmatter; two items don't claim the
  same work or contradict each other's constraints; a spec and the items built from it tell the same
  story. Where reality diverged from the spec, the spec was reconciled in the same change — **the
  spec must not lie**.
- **Ambiguity an implementer would diverge on** — the audience for these plans is an implementing
  agent. Flag any instruction two reasonable readers would build differently: undefined terms,
  unstated defaults, "done when" criteria that aren't actually checkable, decisions the plan defers
  without saying who decides.
- **Feasibility and sequencing** — `depends_on` reflects the real prerequisites (nothing depended on
  that isn't needed; nothing needed that isn't depended on); an item's scope is deliverable in one
  branch; overlaps between items are named and assigned an owner rather than left to collide.
- **Evidence discipline** — completed items carry the measured evidence and decisions the convention
  requires, not just a status flip; claims of what shipped match the delivering branch.
- **Prose and convention** — British English; concise; items **obey the authorities rather than
  restating them** (no schema rules copied into items); nothing pushed into a README level that the
  conventions reserve for another.

### Each round — show the user the findings in full

When the reviewer's report arrives — round 1 and every re-review — **relay the findings to the user
in full before you start fixing**. The loop runs unattended, so this text is the user's only window
into what Fable actually said:

- State the verdict, then list **every** finding with its number, `file:line`, severity, category,
  and the reviewer's actual description — quote or faithfully reproduce it. A one-line summary may
  precede the list but **never replaces it**.
- On re-review rounds, also list per prior finding whether the reviewer confirmed it resolved, any
  new findings in full, and the reviewer's answer to "is your feedback the same or has it changed?".

### Each round — fix everything

For **every** finding Fable returns:
1. **Fix it now** if it's reasonable to do so in this session. Apply the fix with Edit.
2. **Fix the class, not the instance.** Grep the scope for sibling occurrences of the same defect —
   the same stale citation in another item, the same schema slip in a neighbouring file — and fix
   them all in the same pass.
   - **When the finding is a false or unverified factual belief, sweep for the *concept*, not the
     phrasing.** A belief gets restated in different words at every copy ("iCloud Drive off" /
     "iCloud Drive was off" / "with iCloud off"), so a grep for the exact phrasings you know about
     reports clean while copies survive — each costing a full extra round when the reviewer finds
     it. Grep the subject keyword alone and intersect with context words instead, e.g.
     `grep -rn "iCloud" --include="*.md" | grep -i "restore\|purchas\|recover"`, and read every hit.
   - **The sweep scope is every repo in the review's remit, untouched files included** — the
     authority documents, the whole roadmap set, and any code-adjacent repo the plans are written
     from. A false belief's copies live precisely in the files the change *didn't* touch.
   - **Hand the reviewer the sweep evidence**: the exact command, its hits, and how each hit was
     dispositioned (fixed / genuine non-instance and why) — so it verifies your sweep instead of
     running its own incrementally wider one each round.
3. **Respect hand-owned fields.** Some findings are not yours to fix: if the correct fix would
   change `intent`, reorder the README table, or renumber an id, that is the owner's call — record
   it as a deferred/decision item and put it to the reviewer as such, don't make the call yourself.
4. If a finding is **genuinely too big to fix now**, record it — **never silently ignore it** (see
   *Deferred findings* below).

**Disagreeing with a finding:** you may push back, but a finding is **never resolved by assertion**.
Put your counter-argument to the reviewer as an explicit question and let its ruling stand. Anything
you decline to fix that the reviewer hasn't ruled on is an open finding.

### Each round — self-review before re-review

Fix-introduced collateral is the number-one cause of extra rounds, so before sending fixes back:
1. **Re-read every hunk you edited, plus the documents that reference it.** Did a fix make a README
   row, a closing-prose paragraph, a citation, or a sibling item stale? Fix those now.
2. **Run `git status` and `git diff`** and check nothing unintended is in the change. Stage
   explicitly by path — never `git add -A`.
3. **Re-run the mechanical checks** — the validator if one exists, otherwise your own frontmatter
   parse and link sweep over every touched file.

### Each round — same Fable sub-agent re-reviews

Use **`SendMessage`** to the **same** Fable agent id (never a fresh Agent call — that loses its
memory of the prior round). Tell it what you fixed per prior finding — reminding it to **verify each
claimed fix against the actual diff, not your description** — what you deferred or flagged as
owner-only and why, and any finding you're contesting. Ask it to confirm each prior finding
resolved, raise any new issues the fixes introduced, and return an updated verdict.

Explicitly ask: **"Is your feedback the same as the last review, or has it changed?"** Report the
answer each round.

### Stop conditions

- **`CLEAN`** → done. Deferred and owner-decision items don't block a clean verdict, but they must
  already be recorded **before** you accept it.
- **`CLEAN_AFTER_NITS`** → fix the listed nits, re-run the mechanical checks, and finish **without
  another review round**. If a nit turns out to need a real change, it wasn't a nit — send it back.
- **Do not edit the reviewed files after the final verdict.** Anything that must change post-verdict
  goes back to the reviewer.

**Safety cap:** if you reach **6 rounds** without converging, or findings start oscillating, **stop**
and report the state to the user rather than looping forever.

## Deferred findings — an issue, labelled `deferred`

A finding too big to fix now is **recorded, never silently ignored**. Where it is recorded depends on
how the project keeps its roadmap, and there is one question to ask: does the repo's `.roadmap` say
`kind: github-issues`?

**Yes — file an issue on that repo, labelled `deferred` and nothing else.** Not a markdown log: the
finding is about that repo's code, it belongs beside it, and promotion is then one label edit rather
than a retype. Create the label if it is missing (no-op when it is not):

```sh
gh label create deferred --color c5def5 \
  --description 'a deferred review finding — not roadmap work until promoted' 2>/dev/null || true
gh issue create --repo <owner>/<repo> --label deferred --title '<title>' --body-file <file>
```

- **Title:** `[<category>] <subject> — <the finding, trimmed>`, about 90 characters. The category is
  the one you gave the finding (`schema`, `reference-integrity`, `ambiguity`, …), lower-cased.
- **Body:** the finding as the reviewer described it, then **Why deferred** and **Suggested
  follow-up**, then a line saying it is not roadmap work. `file:line` references are relative to
  this repo.
- **Never add an `intent:` label and never add `roadmap`.** A deferred finding is not work anyone has
  decided to do, and `intent` is hand-owned. A `deferred` issue carrying no `roadmap` label is
  invisible to the board by design, which is the whole point of the split.
- **Promotion is the owner's**, and it is one `/roadmap-edit` away: add `roadmap` plus an intent and
  the finding becomes an item, carrying its issue number and history with it. Say in your final
  report that this is how it would be picked up; do not do it yourself.

**No — the project keeps a markdown roadmap, or none at all.** Then use the markdown log, at the
location the project's own conventions name, never a path this skill picks:

1. **A `.roadmap` pointer at a markdown roadmap** → the log lives in the **roadmap repo**, alongside
   that project's items. Read that repo's conventions (`SCHEMA.md`, `CLAUDE.md`) for the layout and
   look for an existing `deferred-review-items.md`. An existing file **is** the answer; never create a
   second one, and never add one to the code repo.
2. **No pointer, but the repo's `CLAUDE.md` names a deferred log** → use that.
3. **Neither** → `docs/deferred-review-items.md` at the repo root (create it and `docs/` if missing).

**That log is often not in the repo you are reviewing.** When it isn't, the append is a separate
change in that repo, and `/ship-now` will **not** carry it with the code branch: commit and push it there
on its own branch, from a worktree cut off a fresh fetch of that repo's default branch — never by
`switch`ing a shared checkout, which would move another session's HEAD mid-edit. **One exception:** if
this session is already going to open a PR against that repo, don't open a second; report the entries
and let that branch carry them.

Append an entry — never overwrite existing ones, and follow the shape of the entries already there:

```markdown
## <YYYY-MM-DD> — <branch> — round <N>
- **[<CATEGORY>] <file>:<line>** — <finding as Fable described it>
  - **Why deferred / whose call:** <concrete reason, or the owner decision required>
  - **Suggested follow-up:** <what resolving it would involve>
```

Use today's date. Unlike `/review-loop`, the log is in the repo you are reviewing, so the append
rides the same branch and PR as the plan fixes — it needs no separate change. Mention the log (and
how many items you added) in the final report.

## Final report

When the loop converges (or hits the safety cap), report:
1. **Verdict** — Fable's final verdict, quoted.
2. **Rounds** — how many, and whether the feedback converged or oscillated.
3. **Fixed** — the findings fixed, grouped by category, including any nits fixed under
   `CLEAN_AFTER_NITS`.
4. **Contested** — any findings you pushed back on and how the reviewer ruled.
5. **Owner decisions & deferred** — items written to the deferred-review log, naming the path they
   landed in, with the count, separating "too big for now" from "the owner must decide".
6. **Verification** — what was mechanically checked (validator, links, cross-repo claims) and
   anything that could not be verified from here.

Do not claim "clean" unless Fable actually said so — report faithfully.
