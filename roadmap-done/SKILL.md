---
name: roadmap-done
description: Close a roadmap item — a GitHub Issue on the current code repo — as done, once its pull request has actually merged. Use when the user says "#41 is done", "close RM-27", "the PR merged, finish it off", "mark it done" after shipping. Proves the merge from GitHub before closing, refuses on an open, draft or closed-but-unmerged PR, records the merge evidence in a closing comment, and clears the working labels — `in-progress` and every `intent:` one — since the closed state is what says done. Never adds an intent label and never merges anything itself.
user-invocable: true
allowed-tools: Bash, Read, Grep, Glob, AskUserQuestion, mcp__github__issue_read, mcp__github__issue_write, mcp__github__list_issues, mcp__github__search_issues, mcp__github__add_issue_comment, mcp__github__list_pull_requests, mcp__github__search_pull_requests, mcp__github__pull_request_read, mcp__github__get_commit
---

The last step of the loop, and the owner's to trigger: `/roadmap-item` ships a **draft** PR (marked
ready after review on a cloud session, in a repo that opts in to a ready-for-review check) and
leaves the issue open on purpose, because a PR body says `Refs #N` and never `Closes #N` — a
merge must not write intent.
Once the owner has merged it, this closes the item.

**It is the one skill that closes an item as completed**, and it does so only when told to and only
against a merge it has proved. `/roadmap-item` and `/roadmap-checkin` put `intent:now` on at
pick-up; this is where it comes off again, because intent describes work still to come and a closed
item has none.

**The one hard rule: prove the merge before closing.** A closed PR is not a merged PR, a draft is
not a merged PR, and "the build was green" is not a merged PR. If the merge cannot be proved from
GitHub, this skill closes nothing and says exactly what it found.

Items are GitHub Issues on the repo you are standing in; `.roadmap` must carry `kind: github-issues`:

```sh
git remote get-url origin                                     # <owner>/<repo> — the project
grep -E '^kind:' "$(git rev-parse --show-toplevel)/.roadmap"  # must say github-issues, else stop
```

A repo whose roadmap is Open-Road markdown records completion in its own paired roadmap PR
(`roadmap-item`'s `after-go-ahead.md`), not here — say so and stop.

**GitHub access:** the `mcp__github__*` tools where they are loaded, else `gh`. On a cloud session
`gh issue …` and `gh pr …` go through GraphQL and are refused with HTTP 403 (`gh issue list`
measured 2026-12-03, with no `mcp__github__*` tools loaded), while `gh api` on REST paths
works: there, run each `gh issue` or `gh pr` command below as its REST call on
`repos/<owner>/<repo>/issues/<N>` (and its `/comments` and `/labels`) or `…/pulls`. If none of these
works, **print the exact close — issue, state reason, label to remove, comment text — and ask the
user to apply it.**

## 1. Resolve the item

In order: the id in the **user's message** (`#41`, `RM-27`); else the **current branch** — `<N>-*` is
issue `N`, `rm-NN-*` is the alias `RM-NN`; else **ask**, with one AskUserQuestion. Resolve an alias
by searching open **and closed** titles for the prefix `RM-NN —` and matching the start of the title
(`search_issues` with `repo:<owner>/<repo> in:title "RM-NN —"`, or `gh issue list --state all
--search '…'`). **Read the issue and show its number and title before changing anything** — closing
the wrong issue is silent and the board will believe it.

**An issue without the `roadmap` label is not a roadmap item** — say so and stop rather than closing
it; ordinary bugs in the same tracker are not this skill's to finish.

**Already closed?** Say so — state reason, when, and by whom — and stop. Do not re-close, and never
reopen to tidy anything up.

## 2. Prove the PR merged — the whole point of this skill

Find every PR that claims this item, from all four places, because any one of them can be missing:

```sh
gh pr list --state all --search 'Refs #41'            # or search_pull_requests: repo:<o>/<r> is:pr "Refs #41"
gh pr list --state all --head 41-<slug>               # or list_pull_requests with the branch
```

the issue's own **Delivered comment** (`<!-- sidebar:delivered -->`), whose `**Pull request:**`
line names the PR from the item's own branch and whose `**Other pull request:**` lines name the
rest; and the issue's **`**Draft pull request:**` comments**, one per PR `/ship-now` opened, which
name a PR even when its review never finished. These two can name a PR in another repo: an item's
work can need one, and that PR says `Refs <owner>/<repo>#41`, which neither search above finds.
Read each candidate **in the repo its URL names** (`pull_request_read` with that owner and repo,
or `gh pr view <N> --repo <owner>/<repo> --json
state,isDraft,merged,mergedAt,mergeCommit,baseRefName,url,title`).

A PR counts as merged only when GitHub says **`merged: true`**. Capture its **URL**, **merge commit
sha**, **`mergedAt`** and **base branch**. Then:

- **Merged into its repo's default branch** → go on to §3. That is **the PR's own repo's**
  default branch: `git remote show origin | sed -n 's/.*HEAD branch: //p'` for this one, and
  `gh api repos/<owner>/<repo> --jq .default_branch` for a PR in another repo, never this
  checkout's `origin`. REST, not `gh repo view --json`: that one is GraphQL, which a cloud
  session's `gh` refuses (measured 2026-10-18: HTTP 403; `gh api` worked in the same session).
- **Merged into some other branch** → say which, and **ask** whether that counts as delivered here;
  a merge into a release or feature branch may mean the work has not reached the trunk yet.
- **Open, or a draft** → **close nothing.** Report its state, whether it is still a draft, and what
  is outstanding (review, CI, conflicts) if that is visible. The owner merges it, then runs this
  again.
- **Closed but not merged** → **close nothing.** That is work abandoned, not delivered: if the item
  really is dropped, that is `/roadmap-edit` closing it as *not planned*, which is a different
  decision and the owner's to say out loud.
- **Several PRs** → every one that delivers the item must be merged. If some are merged and others
  are not, name them and ask. A PR the latest Delivered comment lists as `(closed unmerged)` on an
  `**Other pull request:**` line was replaced, not abandoned: it delivers nothing, so it doesn't
  block. Confirm with GitHub that it really is closed. One it lists as `(still open)` does block,
  as it would anywhere else.
- **No PR at all** → **close nothing.** Ask, with one AskUserQuestion, whether the item was
  delivered another way (a direct commit, work folded into another item's PR, or delivered outside
  this repo) and only continue on an explicit answer naming what delivered it — record that answer,
  verbatim in substance, as the evidence in §3 in place of a merge commit.

**Never merge, re-open, re-target or push anything to get to a mergeable state.** This skill reads
GitHub and writes one comment, one close and one label removal. Nothing else.

## 3. Close it — comment, state, label

In this order, so the evidence lands even if a later call fails.

1. **The closing comment**, naming what proved the merge. No new `sidebar:` marker — the board reads
   the closed state for *done*; this comment is the audit trail for a reader a year from now.

   ```markdown
   **Done** · merged 2026-09-18T14:22Z · PR <url> · commit `a1b2c3d` on `main`

   <one or two lines: what shipped, and anything a reader should know — a follow-up issue raised,
   something the review deferred, a part of the item delivered elsewhere>
   ```

   Cite the file and the thing, never a line number. Record what you observed, never a cause you
   did not observe.
2. **Close as completed** — `issue_write` (method `update`) with `state: closed` and `state_reason:
   completed`, or `gh issue close <N> --reason completed`. **`completed`, never `not planned`**:
   dropping an item is a different decision and lives in `/roadmap-edit`.
3. **Strip the working labels** — `in-progress` if it is still on, **and every `intent:` label**.
   `roadmap` stays, because the issue is still a roadmap item, just a finished one; so does every
   other label the repo puts on issues.

   On the web, `issue_write` takes the **whole** list, so compose it from the labels you read: keep
   everything, drop `in-progress` and anything beginning `intent:`. On a Mac, a blind remove list is
   fine — `gh` ignores labels the issue does not carry:

   ```sh
   gh issue edit <N> --remove-label in-progress,intent:now,intent:next,intent:later,intent:idea
   ```

   Say in the report which labels actually came off.

**Why intent is cleared rather than set to `done`.** Intent records what the owner *means to do*
with an item, and a closed item has nothing pending — the field has no value left to hold:

- **The closed state is what says *done*.** A board reads the state, so a finished item needs no
  label to say so. That is why there is no `intent:done` and this skill does not invent one: a fifth
  value would duplicate the state, have to be created in every repo these skills touch, and be wrong
  the first time the two disagreed.
- **Leaving `intent:now` on is the failure this step prevents**, and it is what the item will be
  carrying: the pick-up put it there and delivery leaves it on deliberately, because until the close
  the item really is the current work. After the close it is finished work still claiming to be in
  hand, and every `label:intent:now` search keeps returning it.
- **`later` or `next` would be a lie of a different kind**, filing delivered work behind work nobody
  has started.

**Never *add* an intent label here**, in any value. An open item with no intent is a validation
finding — but that is about open items; if the owner reopens this one, they give it an intent again
with one `/roadmap-edit`.

## 4. Say what it unblocked — report only, change nothing

Open roadmap issues whose `Depends on:` line names this one may now be unblocked. List them —
number, title, and whether **all** their other dependencies are closed as completed too — and name
the one you would pick up next, in a line, with why.

**Do not apply `intent:next`.** The owner does that themselves, with one word to `/roadmap-edit`.

## Report

The item (number, alias, title); the **merged** PR URL, merge commit and base branch, or the
evidence accepted in its place; the closing comment URL; that the issue is closed as **completed**,
and which labels came off (`in-progress`, the `intent:` one, or nothing if it carried neither); what is now unblocked and what you would pick up next. If the item was not
closed, say plainly **why not** and what has to happen first — never leave a run ambiguous about
whether the board moved.
