---
name: roadmap-triage
description: Sweep the current code repo's `deferred` issues — findings `/review-loop` parked — checking each against today's code (still true, fixed in passing, superseded, or cannot tell, with evidence), then take the owner through them one decision at a time — promote, keep deferred, or close as not planned — applied through `/roadmap-edit` and read back. Use when the user says "triage the deferred items", "sweep the backlog", or asks which parked findings still matter. Never decides for the owner, never batch-closes, one repo per run.
user-invocable: true
allowed-tools: Bash, Read, Grep, Glob, Agent, AskUserQuestion, Skill, mcp__github__issue_read, mcp__github__list_issues, mcp__github__search_issues, mcp__github__add_issue_comment, mcp__github__search_pull_requests
---

`/review-loop` parks a finding it cannot fix now as an issue labelled `deferred`. This skill checks
each against the code as it stands and puts it to the owner. **It decides nothing**: the verdict is
measured, the decision is the owner's.

## 1. Resolve the repo

Only the repo the session stands in; another repo is swept from its own checkout.

```sh
git remote get-url origin                                       # <owner>/<repo>
grep -E '^kind:' "$(git rev-parse --show-toplevel)/.roadmap"    # must say github-issues
git fetch --quiet origin && git remote show origin | sed -n 's/.*HEAD branch: //p'
git rev-parse --short "origin/<default-branch>"                 # the SHA every verdict is measured at
```

**Stop and say why** when:
- `origin` is missing or not a GitHub `<owner>/<repo>` URL;
- `.roadmap` has no `kind: github-issues` — a markdown deferred-review log is not this skill's;
- `git fetch` fails — never give a verdict against a tree that was not fetched;
- the listing in §2 fails — say it failed; never report that there are no deferred items;
- no `deferred` issue is open.

**GitHub access:** the `mcp__github__*` tools where they are loaded, else `gh`. On a cloud session
`gh issue …` and `gh pr …` are refused (HTTP 403) while `gh api` on REST paths works: there, run
each as its REST call on `repos/<owner>/<repo>/issues/<N>` (and its `/comments` and `/labels`), and
each search on `search/issues?q=repo:<owner>/<repo>+<qualifiers>`. If none of these works, **print
the exact edit or comment text and ask the owner to apply it** — never skip a write silently.

## 2. List every open `deferred` issue

```sh
gh issue list --label deferred --state open --limit 500 --json number,title,labels,body,createdAt
```

REST instead, dropping every entry that carries a `pull_request` key — the issues endpoint returns
pull requests too:
`gh api --paginate 'repos/<owner>/<repo>/issues?labels=deferred&state=open&per_page=100'`.
Never stop at the first page.

An issue labelled **`roadmap` as well** is already an item: list it, flagged, with no verdict,
decision or comment. Read each issue's comments (`gh api --paginate
repos/<owner>/<repo>/issues/<N>/comments`): the newest comment that opens with `**Triaged** ·` (§5)
is the last sweep — show its date and verdict beside the item.

## 3. Check each item against the code

Read the finding, then look at **`origin/<default-branch>`, never the working tree**: `git show
origin/<default-branch>:<path>`, `git grep <pattern> origin/<default-branch>`, `git log
origin/<default-branch> --since=<createdAt> -- <path>`, and `git log -S'<string>'
origin/<default-branch>` to find when a line changed. For superseding work, search what closed since
the finding was filed: `gh search issues --repo <owner>/<repo> --closed '>=<date>' --limit 200` and
`gh pr list --state merged --search 'merged:>=<date>' --limit 200` (REST qualifiers, on §1's
search path: `is:issue+closed:>=<date>`, `is:pr+is:merged+merged:>=<date>`). Where neither search
runs, the evidence says so: *superseded* has not been ruled out. Judge the defect the finding
describes, not its literal lines: if the lines survive but the harm is covered elsewhere, say so in
the evidence and let the owner weigh it.

Give **exactly one** verdict:

| Verdict | When | Must name |
| --- | --- | --- |
| **still true** | the defect is there as described | where it still is |
| **fixed in passing** | the code it is about still exists, and the defect is gone | the commit or PR that removed it |
| **superseded** | the code or rule it is about no longer exists, replaced or dropped | the issue, PR or commit that did it |
| **cannot tell** | the evidence does not settle it | what was checked, and what would settle it |

**Evidence** is the file, the line or symbol, and what was observed there at the measured SHA; for
a finding about something absent, the search run and what it returned — produced in the same turn
as the sentence citing it. **Never guess**: a finding too vague to locate, or code moved past
matching, is *cannot tell*. Many items may be checked in parallel by sub-agents given the SHA and
this section; a verdict returned without evidence is *cannot tell*.

## 4. Take the owner through it, one decision at a time

First show the whole list — number, title, verdict, evidence, last triage. Then ask about **one
item at a time**, in list order, with AskUserQuestion where available (else a plain question, ending
the turn):

- **Promote** — `deferred` off; `roadmap` and the intent the owner names (`now`, `next`, `later`,
  `idea`) on. None named → ask which; never pick one.
- **Keep deferred** — no label or state change.
- **Close as not planned** — for *fixed in passing* and *superseded* too; never as *completed*.
- **Skip** — nothing is written.

**A decision is the owner's own words**: typed or chosen in answer here, or quoted verbatim for that
issue by a session relaying them and saying they are the owner's. A relaying session's own view,
summary or recommendation is not one. **Never answer a decision yourself or infer one from a
verdict.** With nobody to ask, show the list and stop. A skipped or unreached item gets no edit and
no comment.

**No batch-closing.** A blanket instruction — "close every fixed one", "keep the rest" — is expanded
to the issue numbers it covers, echoed, and applied one item at a time only once the owner confirms
that list. Declined → nothing is applied, and the items go back to one at a time. An answer
covering only the items just asked about ("later for both") names them and needs no confirmation;
anything that selects by category or remainder does. A session relaying for the owner may carry
several items in one question, each with its verdict and evidence.

## 5. Apply, read back, record

**Promote and close go through `/roadmap-edit`**, invoked with the Skill tool, naming the issue and
quoting the owner's words (or naming the option they chose) — its *Promote a deferred finding* edit,
or *Close* as `not_planned`. Not installed → print the exact edit (labels added and removed, or
state and reason) and ask the owner to apply it. Nothing else here changes labels or state.

**Labels first**: `roadmap-edit` creates none, and an edit naming a missing label fails. Before a
promote, run the `roadmap` line and the chosen intent's (no-ops when they exist):

```sh
gh label create roadmap --color 5319e7 --description 'a roadmap item, not an ordinary issue' 2>/dev/null || true
gh label create intent:now --color d93f0b --description 'intent: now — in hand, hand-owned' 2>/dev/null || true
gh label create intent:next --color 1d76db --description 'intent: next — queued, hand-owned' 2>/dev/null || true
gh label create intent:later --color 8b949e --description 'intent: later — queued, hand-owned' 2>/dev/null || true
gh label create intent:idea --color fbca04 --description 'intent: idea — parked, hand-owned' 2>/dev/null || true
```

On a cloud session use REST: `gh api repos/<owner>/<repo>/labels -f name=<label> -f color=<hex> -f
description=<text>`; a 422 `already_exists` is the no-op. If a missing label still cannot be
created, name it and ask the owner to add it.

**Read it back** from GitHub — `gh issue view <N> --json state,stateReason,labels`, or the REST
issue — and echo the labels and state it reports. Not what was asked → say so; never report an
edit GitHub does not show.

**Then record it**, keep included: one comment on the issue, in this shape.

```markdown
**Triaged** · <YYYY-MM-DD> · <verdict> → <decision>

<the evidence from §3>

Checked at `<sha>` (`origin/<default-branch>`).
```

Date and SHA are measured, never copied. The decision reads `promoted, intent:<value>`,
`kept deferred` or `closed as not planned`. Post it with `gh issue comment <N> --body-file <file>`,
else the REST or MCP comment call; none works → print it and ask the owner to post it.

## Report

Per item: number, title, verdict and evidence, the owner's decision (quoted), the labels and state
read back, and the triage comment's URL — or that it was skipped or not reached. Then the counts:
checked, each verdict, and promoted, kept, closed and left. Promoted items are the owner's to
sequence; this skill picks none up.
