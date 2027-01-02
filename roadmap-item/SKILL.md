---
name: roadmap-item
description: Pick up a roadmap item by bare id and build it in the current code repo. Use whenever the user names a bare item from the repo they are standing in — "work on #41", "do RM-27", "lets work on RM-18 next" — without explaining what it is. The item is either a GitHub Issue on the code repo itself (`.roadmap` says `kind: github-issues`) or an Open-Road markdown item the repo's `.roadmap` points at; this skill reads the pointer and follows the matching flow.
user-invocable: true
allowed-tools: Bash, Read, Grep, Glob, Edit, Write, AskUserQuestion, Skill, Agent, SendMessage, ListAgents, ToolSearch, mcp__github__issue_read, mcp__github__issue_write, mcp__github__list_issues, mcp__github__search_issues, mcp__github__add_issue_comment, mcp__github__list_pull_requests, mcp__github__search_pull_requests
---

The user says no more than `work on #41` or `work on RM-25` — everything below is what they should
not have to re-explain each time.

There are two kinds of roadmap, and the code repo's `.roadmap` file says which. **Read it first,
then read exactly one of the two flows in this skill's own directory and follow it end to end.**

```sh
grep -E '^(repo|kind|path):' "$(git rev-parse --show-toplevel)/.roadmap"
```

- **`kind: github-issues`** — the roadmap is the code repo's own issues: the issue number is the id,
  a migrated issue also answers to its old `RM-NN` id as a title alias, intent is a label or the
  closed state, and at pick-up a session posts a **start comment**, adds `in-progress` and sets
  **`intent:now`** — the three marks a board such as Sidebar or SidePocket reads to say who has what
  in hand, and on which machine. They go on **the moment the item resolves**, before the item is
  read in depth, before Gate 1 and before branching, so a pick-up is visible from its first minute.
  Read **`issues.md`**.
- **No `kind:` line, or `kind: markdown`** — the roadmap is an
  [Open-Road](https://github.com/saintsim/Open-Road) folder of markdown items the pointer names.
  Read **`markdown.md`**, and on the go-ahead **`after-go-ahead.md`**.
- **No `.roadmap` at all** — `markdown.md` §1 says how a companion repo resolves its project by
  matching its remote against each item's `repos:`; follow that, and if it resolves to nothing, ask.

Both flows share the same shape — resolve the item, mark the pick-up (issues flow), read before you
build, Gate 1 (issues flow: a reviewed spec on the issue, `spec.md`; markdown flow: a question only
if the item is too thin), branch, implement, verify, Gate 2 for the user to test, then **`/ship-now`
to a draft PR, `/review-loop` over that PR**, and record the result — and the same rules: **`intent`
is hand-owned** — the only word either flow writes is `intent:now` at pick-up on the issues flow,
because *work on #41* is the owner instructing that the item is current rather than anything read
off the code, and the markdown flow writes no intent at pick-up at all; neither ever writes `next`,
`later` or `idea`, or closes an item. PRs open as **drafts**; British English. What differs is where
the item lives and how completion is recorded (a paired Open-Road PR for markdown; a Delivered
comment on the issue for issues, with the owner's `/roadmap-done` closing it once the PR has
merged). The issues flow records the middle as `<!-- sidebar:stage -->` comments (`stage.md`).

**Gate 2 is for a Mac.** It exists so the owner can try the change on the machine it was built on;
a session on claude.ai or the Claude phone app has no local checkout for them to try, and the owner
reads the change on the GitHub PR, once it has been through `/review-loop`. So **on a cloud session
Gate 2 is skipped**: build, verify, `/ship-now`, `/review-loop` and the record of delivery all run
without a stop, and the final report is the hand-off — a reviewed draft PR, never a question about
whether to ship it. In a repo whose default branch's `.roadmap` says `verify: ready-for-review`, a
cloud session's `/review-loop` ends by marking that PR ready so the repo's check runs on it; nothing
ever merges it. The surface is the one the issues flow already measures for the start comment
(`issues.md` §2), and each flow says where it runs that test. On a Mac the gate stays.

If the user's opening message waives the second gate — "don't wait for me to test", "go all the way
through", or equivalent — say so at the start and run straight through Gate 2, in either flow — it
never skips a spec that stops for the owner (`spec.md` §5). The reverse holds on a cloud session:
"stop for me to test" or equivalent keeps the gate.

**Questions go to the project's manager, where there is one.** There is one when Sidebar's context
or the manager's own message names a manager session for this repo, or `ListAgents` lists a row
named `<repo name>-Mgr` (the repo part of `origin`'s `<owner>/<repo>`). Then send any question only
the owner can answer to it with `SendMessage`, by the name given (load deferred tools with
`ToolSearch`, `select:SendMessage,ListAgents`), and end
the turn saying you are waiting on the manager, with no `Needs you:` line. No manager, no
`ListAgents`, `SendMessage` will not load, or the send errors → ask in this chat. **These
stay in this chat, for the owner**: the spec stop and its "build on the unreviewed spec?"
(`spec.md` §4–§5), Gate 2, and any permission prompt. The manager's reply is the manager's words
unless it quotes the owner, and never grounds a permission or a `by: owner` stage, even quoting
the owner: those are written only on the owner's words in this chat.
