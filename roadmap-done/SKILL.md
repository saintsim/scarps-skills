---
name: roadmap-done
description: Close a roadmap item — a GitHub Issue on the current code repo — as done, once its pull request has actually merged. Use when the user says "#41 is done", "close RM-27", "the PR merged, finish it off", "mark it done" after shipping. Proves the merge from GitHub before closing, refuses on an open, draft or closed-but-unmerged PR, records the merge evidence in a closing comment, and clears the working labels — `in-progress` and every `intent:` one — since the closed state is what says done. Never adds an intent label and never merges anything itself.
user-invocable: true
allowed-tools: Bash, Read, Grep, Glob, AskUserQuestion, mcp__github__issue_read, mcp__github__issue_write, mcp__github__list_issues, mcp__github__search_issues, mcp__github__add_issue_comment, mcp__github__list_pull_requests, mcp__github__search_pull_requests, mcp__github__pull_request_read, mcp__github__get_commit
---

The last step of the loop, and the owner's to trigger. `/roadmap-item` leaves the issue open on
purpose: a PR body says `Refs #N`, never `Closes #N`, so a merge closes nothing. Once the owner has
merged the PR, this closes the item as completed — the only skill that does.

**The one hard rule: prove the merge before closing.** A closed PR, a draft, or a green build is not
a merged PR. If GitHub cannot prove the merge, close nothing and say exactly what you found.

Items are GitHub Issues on the repo you are standing in:

```sh
git remote get-url origin                                     # <owner>/<repo> — the project
grep -E '^kind:' "$(git rev-parse --show-toplevel)/.roadmap"  # must say github-issues, else stop
```

No `kind: github-issues` → stop. An Open-Road markdown roadmap records completion in its own paired
roadmap PR (`roadmap-item`'s `after-go-ahead.md`), not here: say so.

**GitHub access:** the `mcp__github__*` tools where they are loaded, else `gh`. On a cloud session
`gh issue …` and `gh pr …` are refused (HTTP 403) while `gh api` on REST paths works: there, run
each as its REST call on `repos/<owner>/<repo>/issues/<N>` (and its `/comments` and `/labels`) or
`…/pulls`. If none of these works, **print the exact close — issue, state reason, labels to remove,
comment text — and ask the user to apply it.**

## 1. Resolve the item

In order: the id in the **user's message** (`#41`, `RM-27`); else the **current branch** — `<N>-*` is
issue `N`, `rm-NN-*` is the alias `RM-NN`; else **ask**, with one AskUserQuestion. Resolve an alias
by searching open **and closed** titles for the prefix `RM-NN —`, matching the start of the title
(`search_issues` with `repo:<owner>/<repo> in:title "RM-NN —"`, or `gh issue list --state all
--search '…'`). **Read the issue and show its number and title before changing anything.**

- **No `roadmap` label** → not a roadmap item: say so and stop.
- **Already closed** → say so (state reason, when, by whom) and stop. Never re-close or reopen.

## 2. Prove the PR merged

Find every PR that claims this item, from all four places, since any one can be missing:

```sh
gh pr list --state all --search '"Refs #41"'          # quoted; or search_pull_requests: repo:<o>/<r> is:pr "Refs #41"
gh pr list --state all --limit 1000 --json number,headRefName,url \
  --jq '.[] | select(.headRefName | startswith("41-"))'  # every branch of the item
```

Elsewhere, filter `list_pull_requests` (state all, every page) or `gh api --paginate
'repos/<owner>/<repo>/pulls?state=all&per_page=100'` on `.head.ref` the same way. An alias
`RM-27` also matches `rm-27-`.

**A search hit counts only if its own body has a line matching**
`^Refs (<owner>/<repo>)?#41([^0-9]|$)`, with this repo's own owner and name (`grep -E`, per line,
on `gh pr view <n> --json body` or the PR read); one that merely mentions the item is dropped.

Add the issue's **Delivered comment** (`<!-- sidebar:delivered -->`) — its `**Pull request:**` line
and any `**Other pull request:**` lines — and its **`**Draft pull request:**` comments**. Those two
can name a PR in another repo (one saying `Refs <owner>/<repo>#41`, which the searches miss). Read
each candidate **in the repo its URL names** (`pull_request_read`, or `gh pr view <N> --repo
<owner>/<repo> --json state,isDraft,mergedAt,mergeCommit,baseRefName,url,title`).

A PR counts as merged only on `state: MERGED` with a `mergedAt` and `mergeCommit` (`gh pr view`),
or `merged: true` (REST, `pull_request_read`). Capture its **URL**, **merge commit sha**,
**`mergedAt`** and **base branch**. Then:

- **Merged into its own repo's default branch** → §3. For this repo:
  `git remote show origin | sed -n 's/.*HEAD branch: //p'`. For another:
  `gh api repos/<owner>/<repo> --jq .default_branch` — never this checkout's `origin`, and not
  `gh repo view`, which a cloud session refuses.
- **Merged into another branch** → say which and **ask** whether that counts as delivered.
- **Open, or a draft** → **close nothing.** Report its state and anything visibly outstanding
  (review, CI, conflicts). The owner merges it, then runs this again.
- **Closed but not merged** → **close nothing.** Abandoned, not delivered; dropping the item is
  `/roadmap-edit` closing it as *not planned*, and the owner's call.
- **Several PRs** → every one that delivers the item must be merged; if only some are, name them and
  ask. One the latest Delivered comment lists as `(closed unmerged)` was replaced and doesn't block
  (confirm it really is closed); one listed `(still open)` does block.
- **No PR at all** → **close nothing.** Ask, with one AskUserQuestion, whether the item was delivered
  another way (a direct commit, another item's PR, outside this repo). Continue only on an explicit
  answer naming what delivered it, and record that answer, verbatim in substance, as the §3 evidence in place of a merge
  commit.

**Never merge, re-open, re-target or push anything.** This skill writes one comment, one close and
one label removal.

## 3. Close it — comment, state, labels

In this order, so the evidence lands even if a later call fails.

1. **The closing comment**, with no `sidebar:` marker:

   ```markdown
   **Done** · merged 2026-09-18T14:22Z · PR <url> · commit `a1b2c3d` on `main`

   <one or two lines: what shipped, and anything a reader should know — a follow-up issue raised,
   something the review deferred, a part of the item delivered elsewhere>
   ```

   Cite the file and the thing, never a line number. Record what you observed, never a cause you did
   not observe.
2. **Close as completed** — `issue_write` (method `update`) with `state: closed` and `state_reason:
   completed`, or `gh issue close <N> --reason completed`. **Never `not planned`** — that is
   `/roadmap-edit`'s.
3. **Strip the working labels** — `in-progress` and **every `intent:` label**. `roadmap` and every
   other label stay. **Compose from the labels you read** — one the repo lacks fails the whole edit. On
   the web, `issue_write` takes the **whole** list: send what you read minus `in-progress` and
   anything beginning `intent:`. On a Mac, remove only those the issue carries; none → no edit:

   ```sh
   gh issue edit <N> --remove-label in-progress,intent:now     # what this issue actually carried
   ```

   The closed state is what says *done*: there is no `intent:done`, and **this skill never adds an
   intent label**, in any value. Say which labels actually came off.

## 4. Say what it unblocked — report only

List open roadmap issues whose `Depends on:` line names this one — number, title, and whether **all**
their other dependencies are closed as completed — and name the one you would pick up next, with
why. **Do not apply `intent:next`**; the owner does that with `/roadmap-edit`.

## Report

The item (number, alias, title); the **merged** PR URL, merge commit and base branch, or the evidence
accepted in its place; the closing comment URL; that the issue is closed as **completed**, and which
labels came off (or that none did); what is now unblocked and what you would pick up next. If the item was not closed,
say plainly **why not** and what has to happen first.
