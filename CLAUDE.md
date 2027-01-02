# Working on scarps-skills

The skills themselves — one directory per skill, each with a `SKILL.md`, installed by symlinking
into `~/.claude/skills/` (`install.sh`, or `/setup`). The repo is the source of truth; the symlinks
pick up edits automatically. Cloud sessions get per-skill ZIP snapshots instead, so a skill can be
current on a Mac and stale on claude.ai — assume nothing about which sibling skills are installed
beside the one being edited. `./check-cloud.sh` names the stale ones; the README's *Cloud sessions*
section says how it decides.

## This repo is on the roadmap, and the three marks apply here too

`.roadmap` says `kind: github-issues`, so items are this repo's own issues carrying the `roadmap`
label. Without that file every roadmap skill stops on sight, and a session changing the skills is
invisible to any board by construction — which is why this section exists.

**A session working an item says so on the item, in three marks and nowhere else.** Before it writes
code it posts the `<!-- sidebar:start -->` comment, adds `in-progress`, and sets `intent:now`.
`/roadmap-item` and `/roadmap-checkin` write all three, and `/roadmap-new` writes them too when the
item it is raising is work this session is already doing; a session that picked work up without any
of them still owes them. The machine lives in the comment's `surface` and `host` and nowhere else —
`claude.ai` for a cloud session, `hostname -s` verbatim for a Mac. Never GitHub's Assignee field: it
holds a *user*, and every session posts with the owner's token, so it names the owner whichever
machine did the work.

`intent:now` is the one intent a skill writes, and only at pick-up — it records the instruction
*work on this*. `next`, `later` and `idea` are hand-owned, never inferred from a green build, a
merged PR or a passing review.

**The close is the fourth mark, and `/roadmap-done` is the only skill that writes it.** The owner
runs it after merging; it proves from GitHub that the PR actually merged before closing the issue as
*completed*, and refuses on an open, draft or closed-but-unmerged PR. Closing as *not planned* stays
hand-owned, one explicit `/roadmap-edit`.

**`intent:now` stays on through delivery, and `/roadmap-done` clears it at the close.** Until the
close the item really is the current work; after it, a finished item claiming to be in hand is
noise every `label:intent:now` search picks up. The **closed state is what says done** — a board
reads the state — so there is no `intent:done`: a fifth value would duplicate the state, need
creating in every repo these skills touch, and be wrong the first time the two disagreed. An open
item with no intent is still a validation finding; a closed one is simply finished.

**Ship before review.** `/roadmap-item` runs `/ship-now` first, so `/review-loop` reads the diff on a
pushed **draft** PR rather than a working tree. **Each review round is committed and pushed as it
ends**, once the round's checks pass — nothing is held back to the end, so a session that dies
mid-loop loses nothing and the PR shows the rounds converging. A second `/ship-now` run is never how
they get there — the PR already exists, and a plain push updates it; never an amend, rebase or
force-push, which rewrites what the reviewer and the PR are both reading. Before each round it
merges in the latest default branch if the branch is behind — a merge, for the same reason — so
the reviewer reads the diff that would merge.

**The cloud runs straight through Gate 2; a Mac stops to test.** Neither skips a spec that stops
for the owner (`roadmap-item/spec.md` §5). Gate 2 exists so the owner can try a
change on the machine that built it. On claude.ai or the phone app there is nothing local to try,
and the owner reads the work on its PR once it is reviewed — so a cloud session skips the gate and
hands over a reviewed draft PR, and `/review-loop` itself ends by putting the reviewed code on a
draft PR (pushing, or running `/ship-now` when there is none) on every surface — then, on a cloud
session in an opted-in repo, marking it ready (*Conventions*). **Neither ever asks whether to ship
or push**: those questions have one answer, and asking only parks the session.

## The start, spec, stage and Delivered comments are a contract shared with other repos

The shapes a skill here writes are parsed elsewhere, and a change touches every repo in the table:

| Where | Repo | Role |
| --- | --- | --- |
| `sidebar/issues.py`, `docs/item-flow.md` | [saintsim/Sidebar](https://github.com/saintsim/Sidebar) | **the authority** — the reference parser, and the spec, stage and Delivered shapes written down to copy |
| `roadmap-item/issues.md`, `roadmap-checkin/SKILL.md` | here | write the **start** comment (`<!-- sidebar:start -->`) |
| `roadmap-item/spec.md` | here | writes the **spec** comment and the owner's `spec` stage |
| `plan-review/SKILL.md` (*Spec mode*) | here | writes the reviewer's `spec` stage and any revised spec |
| `roadmap-item/stage.md`, `review-loop/stage.md`, `swift-verify/stage.md`, `swift-verify-ui/stage.md`, `roadmap-checkin/SKILL.md` | here | write the build's **stage** comments (`<!-- sidebar:stage -->`) |
| `roadmap-item/issues.md` | here | writes the **Delivered** comment (`<!-- sidebar:delivered -->`) |
| `ship-now/SKILL.md` (§8, *The spec*) | here | reads the **spec** comment into the PR body |
| `Parsing/`, `Model/Models.swift` | [saintsim/SidePocket](https://github.com/saintsim/SidePocket) | reads them on the phone |

**Never change a shape in one of them alone.** The marker, the yaml fence and the key names are
verbatim; the heading line and the paragraph under the block are prose and are not parsed.

**The stage comment says where an item is between pick-up and Delivered** — append-only, one per
stage, the latest winning, and always carrying the `sha` it was measured at, so a later push retires
it without anyone posting *back to building*. Its writers, each at the moment the stage is reached:

| `stage` | Written by | When |
| --- | --- | --- |
| `testing` | `/roadmap-item` | Gate 2, as it hands back for the owner to test — only when the gate actually runs: a Mac, or a cloud session asked to stop |
| `reviewed` | `/review-loop` | once the reviewed code is on a PR whose item resolves — inside `/roadmap-item` or run by hand |
| `verified`, `by: swift-verify` | `/swift-verify`, `/swift-verify-ui` | the end of a run, or `/swift-verify-ui`'s first red UI suite, on a clean tree |
| `verified`, `by: owner` | the session the owner tells — `/roadmap-item`, `/review-loop` or `/roadmap-checkin` | the owner saying they tested it and it is good (`clean`), or reporting a problem (`failed`) |

**`by: owner` is written only on the owner's own words.** Verification is theirs, like intent — not
a green build, a clean review, a skipped Gate 2, a green ready-for-review check or a passing
`/swift-verify`. *Awaiting your verification* is never posted at all: the board derives it from the
latest stage and its `sha`. Where a writer cannot resolve an issue, it says so in its report and
posts nothing.

**A spec is append-only, and `approved` / `answered` are written only on the owner's own words.**

## Writing a skill

- **A skill is read by a model that has never seen this repo.** Every branch it can land in needs an
  instruction, including the ones that fail: no `gh`, no MCP tools, a label that does not exist, a
  sibling skill not installed. "Print the exact text and ask the user to post it" is the house
  fallback — never skip a write silently.
- **Detect, never assume.** Where a skill must know what machine it is on, it measures and takes the
  first matching rule in a stated order, and stops and asks where nothing matches rather than
  inventing a value. **The test itself lives in `roadmap-item/issues.md` §2 and
  `roadmap-checkin/SKILL.md` §3, and only there** — it changes as the harness does, and a copy here
  would be the one that rots. `review-loop/SKILL.md` (*Ready for review*) points at §2 rather than
  copying it, and carries only the Darwin line as its own fallback, since it ships alone.
- **Examples get copied more reliably than rules get obeyed.** An example that contradicts the rule
  three paragraphs above it is a bug, not a typo. Keep worked examples consistent with the README.
- **Say what was measured, and when — in the PR, not the skill.** A skill states the fact about an
  environment variable or a command's behaviour; the date and version it was observed at go in the PR
  description or the commit message, where a maintainer checking for a stale claim will look.

## Conventions

**PRs open as drafts. A human merges.** Never merge, and never mark a PR ready unasked — with one
exception: on a cloud session, in a repo whose default branch's `.roadmap` says
`verify: ready-for-review`, `/review-loop` marks its PR ready after the clean verdict and the final
push, so the repo's ready-for-review check runs on reviewed code, and a red check gets one fix
before the PR goes back to draft. The rules live in `review-loop/SKILL.md` (*Ready for review*);
`/ship-now` still opens drafts and watches nothing. A PR body says `Refs #N`, never `Closes` — a merge
closing an issue is automation writing intent.

**British English** in prose. Comment the *intent* — why this shape, not what the line does.

**Reviews run in an independent sub-agent**, which reviews and never edits; the orchestrator applies
every fix and hands them back to the same agent. Ask it to re-measure rather than taking your word.

## Length

**A skill file holds at most 1,500 words** — every `.md` in a skill's directory, counted with
`wc -w`. `README.md` and this file have no budget.

**`./check-length.sh` is this repo's linter**: `/ship-now`'s re-lint and `/review-loop`'s checks run
it, and a non-zero exit is a breach to fix before shipping.

**Files already over budget are on a ratchet.** `length-baseline.tsv` holds each one's figure. A
change may not leave such a file longer than its figure, so adding to one means cutting at least as
much from it. A cut lowers the figure in the same change: `./check-length.sh --update` does it. The
check fails until it does, so the slack cannot be spent later. **Figures only go down.** Raising
one, or adding a file to the baseline, fails the check against the default branch's copy and is a
review finding whatever the reason. A branch behind the default branch can read as a raise: merge
the default branch in, then re-run. A new file fits the budget from the start, and a renamed or
split file is a new file.

**What a skill keeps:** the instruction; the exact strings a session must reproduce (markers, yaml
keys, commands); what to do in each failure case; and the judgement calls that are not obvious.
**What it sheds:** the history of a rule and the reasoning behind it, and anything said twice. Those
go in the pull request or the commit, as measurements already do (*Say what was measured*).

**Cutting is its own pass.** Once a skill change is drafted, and before `/review-loop`, halve what
it added without losing an instruction, an exact string or a failure case.

**A cut is proved by behaviour, not by reading.** The pull request names the item or dry run the
shortened skill was run against, and what the session did there that shows it still does the right
thing.

**The reviewer holds the line.** `/review-loop` and `/plan-review`, run here, treat these as
findings: a failing `./check-length.sh`; a raised baseline figure; a cut that dropped an
instruction, exact string or failure case; and a skill change whose pull request names no run.
