# scarps-skills

Claude Code skills to use across my projects.

Each skill lives in its own directory with a `SKILL.md`. Install by symlinking each
skill directory into `~/.claude/skills/`, so this repo stays the source of truth and
every project picks the skills up automatically.

## Skills

| Skill | Invoke | What it does |
| --- | --- | --- |
| [`roadmap-item`](roadmap-item/SKILL.md) | `work on #41` / `work on RM-25` / `/roadmap-item #41` | Picks up a roadmap item by bare id and builds it in whichever code repo you're standing in. Reads the repo's `.roadmap` and follows one of two flows: **`kind: github-issues`** ([`issues.md`](roadmap-item/issues.md)) — the item is an issue on the code repo, a migrated one also answers to its old `RM-NN` alias, and the skill **posts a start comment, adds `in-progress` and sets `intent:now` the moment the item resolves** — before reading it in depth, before any question and before branching — so the pick-up is visible from any machine within its first minute and the board stops drawing work-in-hand as queued; or **Open-Road markdown** ([`markdown.md`](roadmap-item/markdown.md)) — resolves the project from the pointer (or a companion repo's remote against each item's `repos:`). Either way: read the item and its authorities, then — on the issues flow — **post a reviewed spec on the issue before any code** ([`spec.md`](roadmap-item/spec.md)), which **stops for you only when it asks a question, changes what you see, is high-tier or is L**, on every surface, and never builds on its defaults; on the markdown flow, ask only if the item is too thin. **Where the project has a manager session** (Sidebar names one, or `ListAgents` lists `<repo>-Mgr`), a question only you can answer goes to it with `SendMessage` rather than to you; the spec stop, Gate 2 and permission prompts stay in the session's own chat. Then branch off the freshly fetched default branch, implement, **build and run the unit tests**, stop for you to test — **on a Mac only**, posting a **`testing` stage comment** so the board reads *awaiting your verification*, and recording your go-ahead as a `verified`, `by: owner` stage: on claude.ai or the phone app there is nothing local to test, so it runs straight through and hands you a reviewed draft PR. On your go-ahead (or straight on, in the cloud): `/ship-now` (draft PR, `Refs #N`) → `/review-loop` over that PR, each round committed and pushed to the same branch as it ends → a **Delivered comment** on the issue (issues flow) or a paired **draft** Open-Road PR (markdown flow). On a **cloud** session in a repo whose default branch's `.roadmap` says `verify: ready-for-review`, the code PR ends **marked ready** instead, so the repo's check runs on it, and the Delivered comment says what the check reported. `intent:now` at pick-up is the only intent it writes — *work on #41* is the owner saying the item is current — and it never writes `next`, `later` or `idea`, and never closes an issue — `/roadmap-done` does that once you have merged the PR. Say "don't wait for me to test" to run straight through on a Mac, or "stop for me to test" to keep the gate in the cloud. |
| [`roadmap-checkin`](roadmap-checkin/SKILL.md) | `/roadmap-checkin` | For a session **already mid-way through an item** that never announced itself — a pick-up from before the roadmap moved to issues, one made by hand, or one **teleported down from the web**, where the issue still names claude.ai as the machine and links to a copy that has stopped moving. Works out the issue (an id you were given first, then the branch, then asks), gathers the real state from git and any PR, posts the start comment with that state, adds `in-progress` and sets `intent:now`. Builds nothing — and afterwards, only on your own words that you tested it, records a `verified`, `by: owner` stage comment. |
| [`roadmap-new`](roadmap-new/SKILL.md) | `/roadmap-new` | Creates a roadmap item as an issue on the current code repo: searches for duplicates first, composes *Why / Scope / Done when* with a `Depends on:` line only when there are dependencies, and labels it `roadmap` plus an intent set from what is actually happening: **`intent:now` when this session is already building the thing the item describes**, and it then hands off to `/roadmap-checkin` to post the start comment and add `in-progress`; `intent:idea` when you say park it; `intent:later` otherwise. Raising an item for work already under way no longer files it as though nobody had started. |
| [`roadmap-edit`](roadmap-edit/SKILL.md) | `/roadmap-edit` | Changes one item exactly as you instruct — retitle, rewrite a section, change `Depends on:`, set intent (`make #41 next`), close as done or not planned. One named edit per change, echoed back. Intent is never inferred from a merged PR, a green build or a Delivered comment. |
| [`roadmap-done`](roadmap-done/SKILL.md) | `/roadmap-done` | Closes a delivered item — **after you have merged its PR**. Finds every PR that claims the item (the `Refs #N` search, the branch, the Delivered comment, the *Draft pull request* comments) and closes **only** when GitHub says the PR merged (`state: MERGED` from `gh pr view`, `merged: true` from REST): an open PR, a draft, or one closed without merging closes nothing and gets reported instead. Then a closing comment carrying the merge commit and date, `state_reason: completed`, and the working labels off — `in-progress` and the `intent:` one, since the closed state is what says *done* and a finished item needs neither. Never adds an intent label, never merges anything, and names what it unblocked without promoting one. |
| [`roadmap-triage`](roadmap-triage/SKILL.md) | `/roadmap-triage` | Sweeps the current repo's **`deferred` issues** — the findings `review-loop` parked — and checks each against the freshly fetched default branch: **still true**, **fixed in passing** (naming the commit or PR), **superseded** (naming what replaced it) or **cannot tell**, each with its evidence and never guessed. Shows the whole list, then takes you through it **one decision at a time**: promote (`deferred` off, `roadmap` plus the intent you name), keep deferred, or close as not planned. Each decision is applied through `/roadmap-edit`, read back from GitHub, and recorded in a `**Triaged** ·` comment that the next sweep shows beside the item. Decides nothing itself, never batch-closes (a blanket instruction is expanded to its issue numbers and confirmed first), and sweeps one repo per run. |
| [`review-loop`](review-loop/SKILL.md) | `/review-loop [scope]` | Loops an **independent Fable sub-agent** code review + fix cycle until Fable judges the changes clean and good to ship. Usually run over an already-pushed **draft PR**, whose diff is the scope and whose branch each round's fixes are committed and pushed to as that round ends — so nothing is lost if the session dies, and the PR shows the loop converging. Fable reviews only; you fix every finding; the same Fable sub-agent re-reviews; repeat until clean. Before each round it merges in the latest default branch if the branch is behind (a merge, never a rebase), so the reviewer reads the diff that would merge. Each round also updates the PR's spec checklist with the evidence it added. Then it puts the reviewed code on a draft PR **without asking** — pushing to the PR it reviewed, or running `/ship-now` when there was none. **Only on a cloud session, in a repo opted in with `verify: ready-for-review`** in its default branch's `.roadmap`, and only once a `ready_for_review` workflow is confirmed there ([`ready-check-opt-in.sh`](review-loop/ready-check-opt-in.sh)), it then marks the PR ready, waits up to 60 minutes for the check ([`watch-check.sh`](review-loop/watch-check.sh)), and gives a red check **one** fix (re-reviewed, pushed, re-triggered) before putting the PR back to draft. On a Mac the PR stays a draft, verified locally as before. Never merges. Findings too big to fix now are **recorded, never silently ignored** — as a `deferred`-labelled issue on the repo where the roadmap is its own issues (promotion to an item is then one `/roadmap-edit`), else in the project's markdown deferred-review log wherever its conventions put it. Once the reviewed code is on the PR it posts a **`reviewed` stage comment** on the PR's item, where the roadmap is issues — whether `roadmap-item` called it or you did. The reviewer also holds the diff to the item's spec, quoting it, and at the end the PR is labelled with a proposed **lane and tier** by rule ([`lane-and-tier.sh`](review-loop/lane-and-tier.sh); *Lane and tier*, below). Runs unattended. |
| [`plan-review`](plan-review/SKILL.md) | `/plan-review [scope]` | The plans counterpart of `review-loop`, for **intent-only repos** (e.g. Open-Road). Same independent Fable loop, but reviewing markdown plans against the repo's schema and conventions: frontmatter validity, repo invariants, dangling references, spec/item consistency, ambiguity an implementer would diverge on, sequencing, and evidence discipline. Owner-only fixes (intent, ordering, renumbering) are recorded, never made. Runs unattended. **Spec mode** (`/plan-review spec #N <comment URL> <file>`) reviews one spec comment for `roadmap-item`'s Gate 1 and posts the verdict as the issue's `spec` stage. |
| [`swift-verify`](swift-verify/SKILL.md) | `/swift-verify` | **Swift/Xcode projects, locally.** Runs the fixed ladder — **SwiftLint → `build` → `build-for-testing` → the unit (non-UI) tests** — fixing failures and re-running until green. Usual entry is straight after a `/teleport` from a web session, where nothing has been compiled by a real toolchain yet. Scheme, test targets and simulator are discovered at run time, and a repo that pins a particular runtime in its own docs gets honoured. Never gets green by weakening the check (no skipped, disabled or loosened tests), never commits, never launches the app. Records the run in `.git/swift-verify-state.json` so the UI skill can pick up from it, and — on a clean tree whose branch resolves to a roadmap issue — posts a **`verified`, `by: swift-verify` stage comment** on it, unless `swift-verify-ui` called it. |
| [`swift-verify-ui`](swift-verify-ui/SKILL.md) | `/swift-verify-ui` | The **UI-test** counterpart. Run it straight after `/swift-verify` and it runs **only the UI suites** — it checks the recorded run against `HEAD` plus a working-tree fingerprint, so an untouched tree skips the ladder and any edit since re-runs it. Pulls failure screenshots and the UI hierarchy out of the result bundle before theorising, distinguishes "the app is broken" from "the test is looking in the wrong place", names flakes instead of re-running until one passes, and re-runs the unit suites when a fix touched app code. Posts the run's one **`verified`, `by: swift-verify` stage** — `failed` as soon as a UI suite goes red on a clean tree — and tells a `/swift-verify` it calls not to post its own. |
| [`ship-now`](ship-now/SKILL.md) | `/ship-now` | Ships the current changes on **GitHub**; in the roadmap loop it runs **before** `/review-loop`, so the review reads a pushed draft PR (it never reviews anything itself, and an existing PR on the branch is updated rather than duplicated). Re-lints if a linter exists, ensures repo docs are up to date, branches off the default branch, commits, pushes, and opens a **draft** PR with a title + description. On a repo whose roadmap is issues it resolves the item — from the branch, an id it was given, or a start comment it posted — and writes **`Refs #N`** in the body (`Refs <owner>/<repo>#N` for an item in another repo), never `Closes`; that line is the only thing attaching the PR to the item, since a board cannot ask GitHub which issue a PR is for. It copies the item's newest spec comment into the body as a **criterion-by-criterion evidence checklist**, which `/review-loop` updates as each round pushes, or says in one line that no spec was written. When it opens a PR for an item, or finds one the issue does not yet name, it also posts one unmarked **`Draft pull request: <url> — <title>`** comment on the issue, so the issue leads to its PR through however long a review loop takes. Then hands on to **`/review-loop`** over the draft PR unless it has already run over this change (or a calling skill runs it next — `/roadmap-item`, or `/review-loop` itself, which invokes `/ship-now` at its own end), and **never watches CI** — there is no GitHub CI on opening or pushing, so it subscribes to nothing, polls nothing and schedules no check-ins; an opted-in repo's ready-for-review check is `review-loop`'s to trigger and read, on a cloud session. Never marks ready-for-review itself and never merges — human stays in the loop. |
| [`move-raise-feedback`](move-raise-feedback/SKILL.md) | `/move-raise-feedback` | **MoveIt** — from a client repo (iOS/web-desk), composes the client's backend feedback and delivers it into the `MoveIt-API` inbox via a **draft PR**. |
| [`move-apply-feedback`](move-apply-feedback/SKILL.md) | `/move-apply-feedback` | **MoveIt** — from a client repo, pulls the backend's latest reply, implements the changes it enables, updates the scoreboard, drafts a reply back. |
| [`move-answer-feedback`](move-answer-feedback/SKILL.md) | `/move-answer-feedback` | **MoveIt** — from `MoveIt-API`, addresses the clients' inbound feedback and writes dated `backend-response-<client>` replies with a status table. |
| [`project-manager`](project-manager/SKILL.md) | `/project-manager <owner>/<repo>` | Briefs a session as **the manager of one project** — what Sidebar's native app sends when it makes or starts a manager (saintsim/Sidebar#241). Reads the project's `CLAUDE.md`, then watches its sessions (Sidebar's board, else `claude agents --json`, since `ListAgents` names no directory), its roadmap items and its open PRs, and reports what waits on you. Talks to other sessions with `ListAgents` and `SendMessage` (loading the deferred `SendMessage` through `ToolSearch` first). Questions other sessions send it, and Sidebar's permission-prompt notices, are handled by [`session-questions.md`](project-manager/session-questions.md) (saintsim/Sidebar#291): it answers what it can as its own call, telling you in one line, and brings you only what needs you — never a spec approval, a verification or a permission. Its messages to you follow [`replies.md`](project-manager/replies.md): each thing you must do in its own quote at the top, with an icon, and a closing `Needs you:` line that raises Sidebar's hand. Builds nothing, never marks a PR ready or merges one, and never writes intent. |
| [`setup`](setup/SKILL.md) | `/setup` | Installs every skill in this repo onto the current machine by symlinking each skill directory into `~/.claude/skills/`. Idempotent — safe to re-run after pulling new skills. |

### Local verification after a teleport

Web and cloud sessions have no Xcode and no simulator, so code written there is *unverified* by
definition — it has never been compiled by the toolchain that ships it. `/teleport` brings that work
down to the Mac; `swift-verify` is what proves it:

```
/teleport  →  /swift-verify      lint → build → build-for-testing → unit tests → fix → green
           →  /swift-verify-ui   (UI suites only, if the tree hasn't changed since)
```

The pair is deliberately split because the UI suites cost minutes the unit suites don't, and most
runs don't need them. Running them back to back does not repeat work: `swift-verify` records the
run in `.git/swift-verify-state.json` — HEAD, a working-tree fingerprint, and what each stage did —
and `swift-verify-ui` reuses it when the tree is untouched, or re-runs the whole ladder when it
isn't. The fingerprint is the safety catch: one edit in between and the earlier pass no longer
counts, which is exactly how a run would otherwise declare green over code nobody compiled.

Both need Xcode and a simulator, so they only do anything on a Mac — there is no point uploading
them to claude.ai for cloud sessions. Neither commits, pushes or opens a PR — `/ship-now` does that
when you ask for it.

### Which machine has it — the three marks

**The question a phone is actually asking is *where is this session, so I can go to it*.** One
standard answers it, and it is the only thing a board reads. A session announcing that it holds an
item writes exactly three things on the issue:

| Mark | Says |
| --- | --- |
| **`<!-- sidebar:start -->` comment** | **which machine**, and how to reach it — `surface`, `session`, `link`, `host` |
| **`in-progress` label** | **somebody has it**, making no claim about where |
| **`intent:now` label** | **this is current work**, not queued work — it goes on at pick-up and stays through delivery, so the owner's close is what settles it |

The machine lives in `surface` and `host`, and there are exactly three shapes:

```yaml
surface: web      # claude.ai
host: claude.ai
```
```yaml
surface: local    # the Mac mini
host: Simons-Mac-mini
```
```yaml
surface: local    # the MacBook Air
host: <that machine's own `hostname -s`>
```

**`host` is `hostname -s`, verbatim** — never a friendly name, never with `.local` on the end, never
invented. A board keys the machine on that exact string, so one session writing `Simons-Mac-mini`
and another writing `mac-mini` puts the same Mac on the phone twice, under two names, with the
filter treating them as two machines.

**Remote Control changes nothing here.** A local session with `/rc` on is still running on that Mac —
claude.ai is a second keyboard on it, not a second machine — so `surface` stays `local` and `host`
stays the hostname. The `remote_control:` key records the one thing it does add: that the session is
reachable from the phone as well as at the desk.

**Nothing else counts.** Not GitHub's Assignee field — it holds a GitHub *user*, and every session
posts with the owner's token, so it can only ever say the owner's login on a Mac and on claude.ai
alike. Not a free-text comment, a project column or a title prefix. If it is not one of the three
marks above, a phone cannot see it, and the work reads as though nobody had started.

**And none of it is inferred.** The marks are written deliberately or not at all — a branch that
exists, a green build, a merged PR and a passing review say nothing about who is at which keyboard.

### Where it is in between — the stage comment

The three marks say an item is **in hand**; the Delivered comment and the close say it is
**finished**. The middle — waiting for you to test, reviewed clean, verified on the Mac — is one more
comment kind, `<!-- sidebar:stage -->`, in the shape Sidebar's
[`docs/item-flow.md`](https://github.com/saintsim/Sidebar/blob/main/docs/item-flow.md) settles:

````markdown
<!-- sidebar:stage -->
**Reviewed** · round 3 · clean

```yaml
stage: reviewed      # testing | reviewed | verified
verdict: clean       # reviewed: clean | findings | failed — verified: clean | failed
round: 3             # reviewed only
sha: 4f2a9c1         # the commit this was measured at — required
branch: 41-issues-roadmap
session: https://claude.ai/code/session_017wSwKg7FYMenuCMUTo5Grw
```

Fable returned CLEAN after three rounds.
````

| `stage` | Written by | When |
| --- | --- | --- |
| `testing` | `roadmap-item` | Gate 2, as it hands back for you to test — only when the gate runs: a Mac, or a cloud session asked to stop |
| `reviewed` | `review-loop` | once the reviewed code is on a PR whose item resolves — inside `roadmap-item` or run by hand |
| `verified`, `by: swift-verify` | `swift-verify`, `swift-verify-ui` | the end of a run, or `swift-verify-ui`'s first red UI suite, on a clean tree |
| `verified`, `by: owner` | the session you tell — `roadmap-item`, `review-loop` or `roadmap-checkin` | your saying you tested it and it is good (`clean`), or reporting a problem (`failed`) |

**`by: owner` is written only on your words** — the go-ahead at Gate 2, or "tested it, it's good"
in any session on the item later. Verification is yours, like intent: a green build, a clean
review, a passing `swift-verify`, a green ready-for-review check or a skipped Gate 2 never writes
it.

**Every stage carries its `sha`, and nothing is ever posted to say *back to building*.** The board
derives **awaiting your verification** — the state where the ball is in your court — from the latest
stage and that SHA, and a push past it reads as *changed since …*, so a second round on a new idea
shows up without anyone remembering to say so. A writer that cannot resolve a roadmap issue (no
`.roadmap` with `kind: github-issues`, no `<N>-` branch or `Refs #N`, an unlabelled issue) posts
nothing and says so in its report.

`./check-examples.sh` feeds every marked start, stage, spec and Delivered example in this repo's
markdown, this README's included, to Sidebar's own parsers, read from a Sidebar checkout's
`origin/main` (`--sidebar DIR`, `$SIDEBAR_DIR`, or a clone beside this one). It exits 1 on any
example Sidebar would drop; with no checkout or no Python 3.11+ — a cloud session — it checks
nothing and exits 2.

### Roadmap loop

A code repo says where its roadmap lives with a `.roadmap` file at its root, and there are two
kinds. **GitHub Issues on the code repo itself** (`kind: github-issues`) — the issue number is the
id, intent is an `intent:` label or the closed state, `Depends on:` is a body line, and every
pick-up leaves the **three marks** above — a start comment naming its surface (web or a Mac) with a
link back, `in-progress`, and `intent:now` — so a board such as Sidebar or SidePocket can show who
has what in hand — and a session moved between the two, by
`claude --teleport` or otherwise, leaves a second one rather than editing the first, so the latest
comment is always the machine the work is on now. Or **Open-Road markdown** — [Open-Road](https://github.com/saintsim/Open-Road)
holds intent, one folder per project, and the pointer names the folder. `roadmap-item` reads the
pointer and follows the matching flow; the five `roadmap-*` companions — `checkin`, `new`, `edit`,
`done`, `triage` — are issues-only.

```
issues:   work on #41   → resolve issue
                        → start comment + in-progress + intent:now   ← the three marks, first
                        → read issue + deps + CLAUDE.md + the code it touches
                        → spec comment → /plan-review spec → STOP if it needs you
                        → branch 41-<slug> → implement → build + test
                        → stage: testing → STOP, you test (a Mac only)
          (go-ahead)    → stage: verified, by: owner (only after that stop)
                        → /ship-now (draft PR, Refs #41; the PR named on the issue)
                        → /review-loop over that PR → each round committed + pushed
                        → stage: reviewed
                        → marked ready + its check read (verify: ready-for-review repos only)
                        → Delivered comment, the PR on its own line
                        → in-progress off; intent:now stays; the issue stays open
          you merge     → /roadmap-done → proves the merge → closed as completed
                        → intent:now cleared; the state is what says done

markdown: work on RM-25 → resolve project (.roadmap, else repos:) → read item + conventions
                        → branch rm-25-<slug> → implement → build + test → STOP, you test (a Mac only)
          (go-ahead)    → /ship-now (draft code PR) → /review-loop over that PR
                        → Open-Road draft PR: intent done, evidence, README row, next item
```

**The `roadmap` label is what makes an issue an item.** Most repos' trackers already hold ordinary
bugs and feature requests — the board reads only labelled issues, so the two can share one tracker
without the backlog appearing on the roadmap. `roadmap-new` applies it at creation; `/roadmap-edit`
is how an existing bug report gets promoted into an item, or demoted back out.

Ids are **per project**, not global — two projects can each carry an `RM-25`, and they're
unrelated items — so the project is always resolved from the repo you're in. `intent` is
hand-owned in both flows, with exactly one exception: **`intent:now` at pick-up on the issues
flow**, because being told *work on #41* is the owner saying the item is current. Nothing else is
ever inferred — not from a green build, a merged PR or a passing review — and a PR body says
`Refs #N`, never `Closes`.

**A repo with a ready-for-review check opts in with one more `.roadmap` line**,
`verify: ready-for-review`, read from its default branch. Its workflow builds and tests a PR on a
self-hosted runner when the PR is marked ready — never on opening or a push — so on a **cloud**
session `/review-loop` marks the reviewed PR ready after the final push, reads the check within 60
minutes, and gives a red one a single fix before putting the PR back to draft. A Mac session leaves
the PR a draft and verifies locally (`/swift-verify`) as before: the runner stands in for the Mac a
cloud session lacks. A line rather than detecting the workflow, because a session marking its own
PRs ready is your decision about the repo, and it lets you roll it out one repo at a time; the skill
still confirms a `ready_for_review` workflow exists before relying on it. Without the line, PRs stay
drafts. Either way, only you merge.

**Lane and tier — two labels `/review-loop` proposes.** At its final verdict it labels the PR
`lane:logic`, `lane:look` or `lane:play`, and `risk:low`, `risk:normal` or `risk:high` — the names in
saintsim/Sidebar's `plans/fred` — by rule ([`lane-and-tier.sh`](review-loop/lane-and-tier.sh)), and
gives its reasons in its report and the Delivered comment. **`look`** is a UI change: you are shown a
screenshot first. **`play`** changes how the app is used: you try it. **`logic`** is everything else,
including a bug fix or performance work the session proves itself, such as a UI test that fails
before the fix and passes after. The lane is the spec's, raised from `logic` to `look` when a mockup
or screenshot image changed. The tier is `high` when the spec says so, a changed path is on the risky
list or matches no list, or an existing test file lost or changed a line; otherwise it is the highest
list the paths match, never below the spec's tier. A later run raises a label, never lowers one, and
says when it did. The labels are a proposal: the project's manager makes the final call, and asking
for a demo always wins.

The rules read a **profile** in `.roadmap`, from the default branch, so a PR cannot change its own:

```yaml
risky:            # any change here is risk:high, whatever else is true
  - ".roadmap"
  - "src/auth/*"
low:              # paths whose changes alone are risk:low
  - README.md
  - "docs/*"
normal:           # ordinary source: list it, or every change to it is risk:high
  - "src/*"
proves: mac-mini  # hosted-ci | mac-mini | none: how the repo proves a PR, read by the approver
```

A glob matches the whole path, and `*` crosses `/`. Quote a glob that starts with `*`, which YAML
otherwise reads as an alias. A flow list (`risky: [a]`) or a mis-cased key (`Risky:`) makes every PR
`risk:high`, with the reason "profile unreadable". With none of `risky`, `low` or `normal`, the tier
is `risk:normal`, with the reason "no profile". Two rules deliberately mark many PRs high — any
change to an existing test file's lines, and any path a profile leaves unlisted — so list a repo's
ordinary source under `normal` before the tiers mean much.

**At the other end, the closed state is what says *done* — not a label.** `intent:now` stays on
through delivery, and the close clears it: intent records what you mean to *do* with an item, and a
closed one has nothing pending. There is no `intent:done`, deliberately — a fifth value would
duplicate the state, need creating in every repo, and drift out of step with it the first time the
two disagreed. That close is its own step, and yours: **`/roadmap-done`**, after you merge, and it
refuses until GitHub says the PR merged.

### MoveIt feedback loop

The three `move-*-feedback` skills automate the cross-repo feedback dance between the
`MoveIt-API` backend and its two clients (iOS `MoveIt`, standalone `web-desk`). They
assume the clean **3-repo layout** (web already split out of the backend). Round trip:

```
client:  /move-raise-feedback   → draft PR delivers feedback to MoveIt-API inbox
backend: /move-answer-feedback  → makes changes, writes backend-response-<client>.md
client:  /move-apply-feedback   → consumes the reply, updates scoreboard, drafts reply-back
```

Each skill does the docs/correspondence movement; code changes still ship via `/ship-now`. The
backend checkout is resolved via `$MOVEIT_API_DIR`, a sibling checkout, or by remote.

## Keeping skills short

```sh
./check-length.sh            # every skill file's words against its limit; non-zero on a breach
./check-length.sh --update   # after a cut: lower the baseline figures to match (never raises one)
```

Each `.md` in a skill holds at most 1,500 words. Files already over that are listed in
`length-baseline.tsv` and may shrink but never grow, and a figure there only ever goes down. The
check compares it against the default branch's copy. `CLAUDE.md` (*Length*) says what a skill keeps
and what it sheds.

## Install

There are two places these skills need to be installed, because local Claude Code and
cloud sessions load skills from different sources.

| Where you work | Install route | Picks up `git pull` automatically |
| --- | --- | --- |
| Local Claude Code (terminal, desktop) | `./install.sh` — symlinks into `~/.claude/skills/` | Yes |
| Cloud sessions (Claude Code on the web, Claude mobile app, `claude --cloud`) | `./package.sh`, then upload the ZIPs to claude.ai | No — re-upload after edits; `./check-cloud.sh` names which |

### Local machines

```sh
git clone https://github.com/saintsim/scarps-skills.git
cd scarps-skills
./install.sh
```

After that, just run **`/setup`** from any project to (re)install everything — handy
after pulling new skills. Or re-run `./install.sh` directly.

Both symlink every skill directory in this repo into `~/.claude/skills/`, refreshing
existing symlinks and leaving any real (non-symlink) entries untouched — they warn
instead of clobbering them. Because they're symlinks, a `git pull` updates every
installed skill with no reinstall.

#### Let the loops push without asking

`review-loop` commits and pushes **every round**, and it is meant to run unattended — but on a
machine in the default permission mode each of those pushes stops for approval, so a six-round
review waits for you six times. One allowlist entry, once per machine, fixes it for every project:

```jsonc
// ~/.claude/settings.json — user scope, so it applies in every repo
{
  "permissions": {
    "allow": ["Bash(git push:*)", "Bash(git commit:*)"]
  }
}
```

Nothing here is widened by that beyond what the skills already do openly: they never force-push,
never merge, never mark a PR ready outside a cloud session in a repo that opts in (*Roadmap loop*,
above), and only ever push the branch they are working on. Sessions already running in a permissive
mode — cloud sessions usually are — need no change.

### Cloud sessions

Cloud sessions run on a fresh VM that clones only the repo you're working in, so
`~/.claude/skills/` from your laptop never reaches them. What *does* reach them is
[skills you upload and enable on claude.ai](https://code.claude.com/docs/en/cloud-environments#what-carries-over-from-your-setup)
— those load automatically in every cloud session, in every repo, on every surface
(web, the Claude mobile app, the desktop app, `claude --cloud`).

Build one ZIP per skill:

```sh
./package.sh
```

This writes `dist/<skill>.zip` for each skill, each containing a single top-level
directory with its `SKILL.md` — the layout claude.ai expects. Then upload each ZIP at
**claude.ai → Settings → Features → Skills** and toggle it on. Requires code execution
enabled; custom skills are per-user and can't be managed org-wide.

`dist/` is gitignored — the ZIPs are build output, not source.

> **Re-upload after changes.** Unlike the local symlinks, an uploaded ZIP is a snapshot.
> Edit a `SKILL.md` and push, and cloud sessions keep running the old copy until you
> re-run `./package.sh` and upload again.

#### Which ZIPs need re-uploading

```sh
./check-cloud.sh
```

It names the skills whose copy on claude.ai differs from this repo. What claude.ai actually has is
read from `~/.claude/skills/synced/`, where Claude Code (v2.1.273 or later, signed in with the same
claude.ai account) downloads the account's skills; each repo skill is hashed — every file's path
and bytes — and compared with its synced counterpart. Three lists:

| List | Means |
| --- | --- |
| **Needs re-upload** | a synced copy exists and its contents differ — run `./package.sh` and upload that ZIP |
| **Cannot tell** | no synced copy — turned off on claude.ai, or never uploaded. Never counted as needing re-upload on that alone |
| **Up to date** | the contents match |

It exits `0` when nothing needs re-uploading, `1` when something does, and `2` when it could not
run. The synced copies are only as fresh as Claude Code's last sync, which the check prints, so a
ZIP you have just uploaded keeps showing as stale until Claude Code syncs again.

**With no synced folder on the machine** — sync turned off, or Claude Code never signed in there —
it falls back to `dist/fingerprints.tsv`, which `./package.sh` writes beside the ZIPs: one line per
skill packaged, with its hash and the time. Edit a skill after packaging and the check names it.
This is weaker evidence: it knows what was zipped, not what was uploaded, so package and upload
together. `--fingerprints` forces this route; `--synced <dir>` points the check at another synced
folder.

The synced folder is `~/.claude/skills/synced/`, or the same path under `$CLAUDE_CONFIG_DIR` when
that is set. Its layout — a `<uuid>_<uuid>` folder holding a `manifest.json` and one folder per
skill, with an empty `.bucket-<uuid>_<uuid>` file beside it — was observed once, on 2026-12-02 on
Claude Code 2.1.334 in a claude.ai cloud session, not yet on a Mac. That the folder is per account
and the marker names the one in use are inferences from that one sample, so if several such folders
are there and no marker picks one, the check stops and asks for `--synced` rather than comparing
against the wrong account. A `--synced` folder with no synced skills in it is an error, not a
reason to fall back.

It uploads nothing (Claude Code only ever downloads synced skills, so the upload stays manual) and
ignores local copies, which `./install.sh` and `/setup` already own.

Two routes that look like alternatives but aren't worth using here:

- **Cloud environment setup scripts** run once and are then filesystem-cached for
  roughly seven days, so a `git clone` in one serves a stale copy of these skills long
  after you've pushed changes.
- **Committing `.claude/skills/` into a project** works and stays fresh, but only for
  that one repo — which defeats the purpose for the `move-*-feedback` skills, since
  they're meant to run from `shipworthy-api`, `MoveIt`, and `web-desk` alike.
