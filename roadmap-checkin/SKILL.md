---
name: roadmap-checkin
description: Announce that this session has a roadmap item in hand — post its start comment, add `in-progress`, set `intent:now` — for work ALREADY under way that was never announced: a pick-up that predates the move to GitHub Issues, one made by hand, one raised by `/roadmap-new` for work already going on, or one pulled down from the web with `claude --teleport` so the board still names claude.ai as the machine. Use when the user says "check in", "mark this as started", "post the start comment", "I teleported this", or asks why the board does not show this work as in hand, or shows it on the wrong machine. Afterwards records the owner's `verified` stage, only on their words. Never writes `next`, `later` or `idea`, and never closes an issue.
user-invocable: true
allowed-tools: Bash, Read, Grep, Glob, AskUserQuestion, mcp__github__issue_read, mcp__github__issue_write, mcp__github__list_issues, mcp__github__search_issues, mcp__github__add_issue_comment, mcp__github__list_pull_requests, mcp__github__search_pull_requests
---

A session that has an item in hand but never announced it — a pick-up made by hand, one raised by
`/roadmap-new` for work already going on, or one teleported to a Mac — posts its start comment here,
once, with the real state of the work as its paragraph, and marks the item. It does **not** build
anything; `/roadmap-item` does that.

**GitHub access:** the `mcp__github__*` tools where they are loaded, else `gh`. On a cloud session
`gh issue …` and `gh pr …` are refused (HTTP 403) while `gh api` on REST paths works: there, run
each as its REST call on `repos/<owner>/<repo>/issues/<N>` (and its `/comments` and `/labels`) or
`…/pulls`. If none of these works, **print the exact comment text and ask the user to post it.**

## 1. Work out the item

```sh
git remote get-url origin                                    # <owner>/<repo> — the project
grep -E '^kind:' "$(git rev-parse --show-toplevel)/.roadmap"  # must say github-issues, else stop
git branch --show-current
```

In order: **an id you were given** — in the user's message (`#41`, `RM-27`) or by the skill that
invoked you (`/roadmap-new`); else the **current branch** — `rm-NN-*` is the alias `RM-NN`, `<N>-*`
is issue `N`; else **ask**, with one AskUserQuestion. **A named id outranks the branch**: a session
on `41-board-and-auth` that has just raised #58 checks in against #58.

Resolve an alias by searching open and closed titles for the prefix `RM-NN —`, matching the start of
the title (`search_issues` with `repo:<owner>/<repo> in:title "RM-NN —"`, or `gh issue list --state
all --search '…'`). **Confirm the issue exists and show its number and title.**

**An issue without the `roadmap` label is not a roadmap item**: say so and stop (`/roadmap-edit`
promotes one).

## 2. Gather the state — three to six lines

```sh
git status --short --branch
git log --oneline @{upstream}..HEAD 2>/dev/null || git log --oneline origin/HEAD..HEAD   # unpushed
gh pr list --head "$(git branch --show-current)" --state all       # or list_pull_requests / search_pull_requests
```

What is built, what remains, what is uncommitted or unpushed, and whether a PR exists and its URL.
Read the repo, not memory.

## 3. Post the start comment, then add `in-progress` and `intent:now`

**Measure the surface first — never assume:**

```sh
uname -s                                    # Darwin = a Mac. First test, and it wins.
echo "${CLAUDE_CODE_REMOTE:-}"              # true on a cloud (CCR) session
echo "${CLAUDE_CODE_ENTRYPOINT:-}"          # remote, remote_mobile, cli, local-agent, or unset
```

Take the **first** that matches:

1. **`uname -s` is `Darwin` → `surface: local`.** Nothing overrides it.
   `host` is `hostname -s`; `link` is `http://<host>.local:8787/session/<uuid>`. The uuid is
   `CLAUDE_CODE_SESSION_ID`, or — when that is empty — the newest `*.jsonl` under
   `~/.claude/projects/` modified in the last minute, saying in the paragraph that it was inferred.
2. **`CLAUDE_CODE_REMOTE` is `true`, or `CLAUDE_CODE_ENTRYPOINT` *starts with* `remote` →
   `surface: web`, `host: claude.ai`.** *Starts with*, not equals: `remote_mobile`, `remote_desktop`
   and `remote_trigger` all count. The session id is `CLAUDE_CODE_REMOTE_SESSION_ID=cse_<id>` and the
   URL is `https://claude.ai/code/session_<id>` with the same `<id>`. **Prefer the URL the harness
   supplied** in your system prompt (an attribution line naming `https://claude.ai/code/session_…`);
   only if absent, derive it by replacing `cse_` with `session_`, and say in the paragraph that the
   link was derived.
3. **Neither → stop and ask** which machine this is, spelled as its own `hostname -s` gives it, or
   whether it is a cloud session. There are **exactly three** shapes — `claude.ai`, and one per Mac;
   never guess a fourth for a container, devcontainer or CI. Put the answer in the paragraph.

**`CLAUDE_CODE_SESSION_ID` identifies nothing on its own** — cloud sessions set it too.

**A start with no `session:` value is never posted, on either surface** — the phone drops it whole.
If the id cannot be established (the Mac uuid is not discoverable, or a cloud session has no
`CLAUDE_CODE_REMOTE_SESSION_ID` and the harness supplied no URL), post nothing, add the two labels,
and say plainly that the session could not be identified. That applies to every start comment,
including one printed for the user to post by hand.

**`host` is `hostname -s` verbatim** — never a friendly name, never with `.local` appended, never
invented; a board keys the machine on that exact string. The web's `host` is always `claude.ai`.

**Never mark the pick-up anywhere else** — not GitHub's Assignee field, not a plain comment, not the
title. `surface` and `host` in the block below are the only place a machine is recorded.

**Remote Control changes neither.** With `/rc` on, `surface` stays `local` and `host` the hostname;
`remote_control:` records that the session is reachable from a phone:

```sh
env | grep -i 'remote.control' || true          # a URL or id here, or nothing
```

Write it only when Remote Control is on for this session: a URL if one is there, else
`remote_control: enabled`. **Never ask the user to paste the URL**, and omit the key entirely
when `/rc` is off.

Timestamp UTC ISO 8601 to the minute (`date -u +%Y-%m-%dT%H:%MZ`). Marker, yaml fence and keys
**verbatim** — Sidebar parses them. The heading names the machine (`claude.ai`, or the hostname),
never the author:

````markdown
<!-- sidebar:start -->
**Started** on **claude.ai** · 2026-09-09T12:04Z

```yaml
surface: web            # web | local
session: session_017wSwKg7FYMenuCMUTo5Grw
link: https://claude.ai/code/session_017wSwKg7FYMenuCMUTo5Grw
host: claude.ai
branch: 41-issues-roadmap
```

<the state from §2>
````

For local: `surface: local`, `session: <uuid>`, `link: http://<host>.local:8787/session/<uuid>`,
`host: <hostname>`. **Never edit an earlier start comment** — if one already exists, this is a
resume and still posts a new one.

**`branch:` names the item's own branch, or is omitted entirely.** When the work is still on the
default branch — usual for the `/roadmap-new` hand-off — **leave the key out**; never `branch: main`.

**Teleported with `claude --teleport`?** Say in the paragraph that it came from the web session.

Then the labels, in **one** edit. **Compose the target set from the labels you actually read** —
everything the issue carries, minus any `intent:` label it carries, plus `in-progress` and
`intent:now`. On a Mac, put the issue's own `intent:` labels in the remove list, and when it carries
none, **drop the `--remove-label` flag entirely**:

```
gh issue edit <N> --add-label in-progress,intent:now --remove-label intent:later
gh issue edit <N> --add-label in-progress,intent:now            # carried no intent label
```

**Never name a label the issue does not carry** — it can fail the whole command and lose both marks.
On the web, `issue_write` takes the whole label list: build it from the labels read.

**A label that does not exist cannot be added either**, so create the two first on a Mac — both are
no-ops when they are already there:

```sh
gh label create intent:now --color d93f0b --description 'intent: now — in hand, hand-owned' 2>/dev/null || true
gh label create in-progress --color 0e8a16 --description 'a session has this item in hand' 2>/dev/null || true
```

On a cloud session create a missing label over REST (`gh api repos/<owner>/<repo>/labels -f name=<label> -f color=<hex> -f description=<text>`).
If the edit then still fails for a missing label, **say which one and ask the user to add it** —
never drop it. An item already carrying both `intent:now` and `in-progress` needs no edit; say so
rather than claiming one. Missing only `in-progress` → add just that.

**`intent:now` is the only intent written here.** **Never write `intent:next`, `intent:later` or `intent:idea`, and never close the issue.**

## 4. Afterwards — the owner's verdict

Only when the owner says, in their own words, that they tested it and it is good (`clean`) or
reports a problem (`failed`) — never on a green build, `/swift-verify`, a review or silence — post a stage at the
commit they tested (`git rev-parse --short HEAD`; ask if unsure). Shape: Sidebar's `docs/item-flow.md`, keys verbatim:

````markdown
<!-- sidebar:stage -->
**Verified** · by the owner · clean

```yaml
stage: verified
verdict: clean
by: owner
sha: 4f2a9c1
```

Tested on the Mac: good.
````

Add `session` from §3 if established. Post per *GitHub access*; no other stage.

## Report

Say which issue (number, alias, title), that the start comment was posted, its **URL**, and that
`in-progress` and `intent:now` are on — naming any intent it replaced. If a step could not
run, say which and what the user has to post or set by hand.
