---
name: roadmap-new
description: Create a new roadmap item as a GitHub Issue on the current code repo. Use when the user says "add an item", "new roadmap item", "raise an item for …", "park an idea", or describes work that belongs on the roadmap but has no issue yet. Searches for duplicates first, then sets the item's intent at creation — `intent:later` for work nobody has started, `intent:now` plus a start comment when this session is already building the thing the item describes.
user-invocable: true
allowed-tools: Bash, Read, Grep, Glob, AskUserQuestion, Skill, mcp__github__issue_read, mcp__github__issue_write, mcp__github__list_issues, mcp__github__search_issues, mcp__github__add_issue_comment, mcp__github__list_pull_requests, mcp__github__search_pull_requests
---

An item is a GitHub Issue on the repo you are standing in (`git remote get-url origin`); the
`.roadmap` file must carry `kind: github-issues`, else say the repo is not on issues yet and stop.

**GitHub access:** the `mcp__github__*` tools where they are loaded, else `gh`. On a cloud session
`gh issue …` and `gh pr …` are refused (HTTP 403) while `gh api` on REST paths works: there, run
each as its REST call on `repos/<owner>/<repo>/issues/<N>` (and its `/comments` and `/labels`) or
`…/pulls`. If none of these works, **print the exact title, body and labels and ask the user to
create it.**

## 1. Search for duplicates first

```sh
gh issue list --state all --search '<key words from the request>' --limit 10
```

Or `search_issues` with `repo:<owner>/<repo> <key words>`. **Show near matches** — number, title,
state — before creating anything. If one plainly covers the request, do not create a second item:

- **This session already checked it in** — the latest `<!-- sidebar:start -->` comment's
  `session:` is yours (`CLAUDE_CODE_SESSION_ID` on a Mac; cloud: `session_<id>` from
  `CLAUDE_CODE_REMOTE_SESSION_ID=cse_<id>`), with `in-progress` and `intent:now` on → say so, write
  nothing. No id to compare, or another session's start → the next bullet.
- **This session is already building it** (the `now` test in §2) → invoke `/roadmap-checkin` with
  that issue number, so the work gets its three marks. If `/roadmap-checkin` is not installed, §5's
  fallback applies: add `in-progress` and `intent:now` to the existing issue, and print the comment
  rather than improvising it.
- **Otherwise** → offer `/roadmap-edit` on it and stop unless the user says otherwise.

## 2. Compose the issue

- **Title** — a short noun phrase for the work. **No `RM-` prefix**: a new item's id is its number.
- **Body** — this template, in this order. The `Depends on:` line is the **first line of the body**
  and present **only when there are dependencies**; check each issue number with `issue_read` /
  `gh issue view` before writing it.

  ```markdown
  Depends on: #12, #15

  ## Why

  <the problem, in the user's terms — what is wrong or missing today, and for whom>

  ## Scope

  <what is built, and what is deliberately not>

  ## Done when

  <checkable conditions — a reader can say yes or no to each>
  ```

- **Labels** — **always `roadmap`** (without it the board cannot see the item), plus exactly one
  intent:
  - **`intent:now`** when this session is **already building the thing this item describes** — the
    user asked for the work first and the item second, or said "raise an item for what you're
    doing". §5 then announces it.
  - **`intent:idea`** when the user says *park it*, *idea*, *someday*, or equivalent.
  - **`intent:later`** otherwise — work noticed in passing, anything nobody is on.

  Never `intent:next`: sequencing is the owner's, via `/roadmap-edit`.

  **The `now` test is the work, not the files, and not how busy the session is.** Ask: *do the
  changes already made implement part of this item's Scope?* Yes is `now`. A session deep in #41
  that has edited `GitHubClient.swift` all afternoon, asked to raise an item for retry and backoff in
  that network layer, has touched the item's file but implemented **none** of its Scope — so
  `later`. If it is still genuinely unclear, **ask**, in the same AskUserQuestion as below: a wrong
  `later` drops all three marks, and a wrong `now` invents a pick-up that only the owner can clear.
- **Milestone** — none, unless the user names a phase (`Phase 0` … `Phase 4`).

If *Why* or *Done when* cannot be written from what the user said, ask once, with one
AskUserQuestion, rather than inventing them.

## 3. Make sure the labels exist

`gh issue create` fails outright on a label that does not exist, so create `roadmap` and **the
intent this item is about to carry** — `intent:later` or `intent:idea` below; each command is a no-op
when the label exists:

```sh
gh label create roadmap --color 5319e7 --description 'a roadmap item, not an ordinary issue' 2>/dev/null || true
gh label create intent:later --color 8b949e --description 'intent: later — queued, hand-owned' 2>/dev/null || true
gh label create intent:idea --color fbca04 --description 'intent: idea — parked, hand-owned' 2>/dev/null || true
```

On the `now` path, `in-progress` and `intent:now` go on at creation, so create those too:

```sh
gh label create intent:now --color d93f0b --description 'intent: now — in hand, hand-owned' 2>/dev/null || true
gh label create in-progress --color 0e8a16 --description 'a session has this item in hand' 2>/dev/null || true
```

The web MCP server has no label-create call; on a cloud session use REST:
`gh api repos/<owner>/<repo>/labels -f name=<label> -f color=<hex> -f description=<text>`. If the
create still fails for a missing label, say so and ask the user to add it — never drop the label.

## 4. Create it

**One** `issue_write` (method `create`) with title, body and labels — or the call below. On the
`now` path add `--label in-progress` to this same call; a second command mints a second item.

```sh
# ONE call. The label list is the only thing that varies between the three paths.
gh issue create --title '<title>' --body-file <file> \
  --label roadmap --label intent:<now|later|idea> [--milestone '<phase>']
```

## 5. If you are already on it, announce it

When §2 filed the item `intent:now`, invoke **`/roadmap-checkin`** with the new issue number (the
**Skill** tool) and let it run to its report. It posts the start comment, adds `in-progress`, and
confirms `intent:now`. It is the only writer of that comment's shape, which Sidebar and SidePocket
parse.

**If `/roadmap-checkin` is not available**, `intent:now` and `in-progress` are already on from §4,
so only the comment is missing. **Do not improvise it**: read its shape from the repo checkout or
`~/.claude/skills/roadmap-checkin/SKILL.md`, and **if neither is there, say so and ask the user
rather than writing an approximation** — a comment with a wrong marker or key is dropped whole by
the phone. Then print the exact comment for the user to post, saying plainly that the item is
labelled but nothing yet names the machine.

On the `later` and `idea` paths: no start comment and no `in-progress`.

## Report

The issue **number, title and URL**, the label set, the milestone if any, and the `Depends on:` line
as written. On the `now` path, also the start comment URL and that `in-progress` is on. Say which
intent it got and why, in one line — that is the call the user is most likely to correct. Nothing
else changes: no branch, no other issue.
