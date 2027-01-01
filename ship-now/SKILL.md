---
name: ship-now
description: Ship the current changes on GitHub — re-lint if a linter exists, update stale docs, branch if on the default branch, commit, push, and open a DRAFT pull request. Never runs a code review itself; it runs BEFORE /review-loop, so the reviewer reads a pushed draft PR, and hands straight on to /review-loop when that has not yet run over this change. Never watches CI — none runs on opening or on a push, and in a repo opted in to a ready-for-review check, that check is /review-loop's to mark ready and read, on a cloud session only. Never marks the PR ready for review itself and never merges — a human stays in the loop.
user-invocable: true
allowed-tools: Bash, Read, Grep, Glob, Edit, Skill, mcp__github__issue_read, mcp__github__add_issue_comment, mcp__github__create_pull_request, mcp__github__list_pull_requests, mcp__github__search_pull_requests
---

You are shipping the current changes to GitHub. Your job is: lint → docs → branch (if needed) →
commit → push → open a **draft** PR → hand on to `/review-loop` if it has not run yet (§9). **Never
run a code review here** — that is `/review-loop`'s job, not this skill's, whichever side of it you
are on.

**Shipping comes before review in the roadmap loop**, so the output is always a draft PR for the
review to read; its fixes are pushed onto the same branch. Only `/review-loop` ever marks it ready
(its *Ready for review* section).

The steps below assume the `gh` CLI; in an environment without it (e.g. remote/cloud sessions), do
the same operations under the same rules with whatever GitHub tooling the environment provides.

**Hard rules — the human stays in the loop:**
- Open the PR as a **draft**. Never mark it ready for review here — on a cloud session in an
  opted-in repo `/review-loop` does that after a clean verdict — and **never merge** it.
- **Never create or enable git hooks**, and don't bypass existing ones.
- Never operate in a **detached HEAD**. If `git branch --show-current` is empty, stop and tell the
  user.
- If anything ambiguous or risky comes up (dirty unrelated changes, no remote, auth failure), stop
  and report rather than guessing.

## Steps

### 1. Assess state

```sh
git status
git branch --show-current
git remote -v
```
- **No changes** to ship (nothing staged/unstaged and nothing ahead of the base) → say so and stop.
- **Detached HEAD** (empty branch name) → stop and ask the user to check out a branch.
- Confirm `origin` is a **GitHub** remote. If it isn't (e.g. GitLab), stop and tell the user this
  skill targets GitHub.
- Read the diff (`git diff HEAD`; `git log --oneline -n 5`) — you'll need it for the branch name,
  commit message, and PR description.
- **Audit what the branch already carries against its base — a hard gate, not a courtesy.** Resolve
  the base and list the branch's commits relative to it:
  ```sh
  base=$(git remote show origin | sed -n 's/.*HEAD branch: //p')
  git fetch origin "$base" --quiet
  git log --oneline "origin/$base..HEAD"
  ```
  **Every commit that lists must be one this task is shipping.** If the branch carries commits you
  did not make for this work — a branch cut from a local feature HEAD rather than a fresh
  `origin/$base` — **stop and report**: the PR would drag another item's diff into this one. The
  working-tree diff is never proof the branch is clean. (A stacked branch the user asked for is
  meant to carry them: say so and continue.)

### 2. Re-lint (only if a linter exists)

Detect the project's linter, in order:
- **Node/web** — a `lint` script in `package.json` (`npm run lint` / `pnpm lint` / `yarn lint`), or
  `eslint` / `biome` / `next lint` config.
- **Swift/iOS** — `.swiftlint.yml` → `swiftlint` (run `swiftlint --fix` first for autofixable rules).
- **Other** — `.rubocop.yml`, `ruff`/`.flake8`/`pyproject.toml`, `golangci-lint`, etc.

If found: run its autofix first if it has one, fix remaining errors yourself with Edit — minimal and
scoped to lint, no refactoring — and re-run until it passes. If none found, say "no linter detected —
skipping lint" and move on; don't invent one.

### 3. Ensure docs are up to date

Sweep the repo's documentation for anything the change makes stale — a repeat source of drift
(migration docs, derived types, hardcoded IDs, status tables).
- Check the docs that describe what the diff touched: `README`, `docs/`, `CHANGELOG`,
  API/schema/migration docs, feature-status or client-feedback tables, and any CLAUDE.md /
  coding-guidelines referencing changed behaviour.
- Update anything now inaccurate — command examples, config keys, schema/field names, version
  numbers, status markers ("live"/"done"), links — and reflect any added or removed user-facing
  capability (e.g. a new skill in a skills table, a new flag in usage docs).
- Keep edits **British English** and scoped to keeping docs accurate — don't rewrite docs wholesale.
- If nothing needs updating, say "docs already up to date". Doc changes commit together with the
  code in the next step.

### 4. Branch (only if on the default branch)

```sh
git remote show origin | sed -n 's/.*HEAD branch: //p'
```
- On the **default branch** → create and switch to a new branch named from the change — kebab-case
  with a conventional prefix: `feat/…`, `fix/…`, `refactor/…`, `chore/…`, or `docs/…` (e.g.
  `feat/watch-dial-layout`). Short and descriptive.
- Already on a **feature branch** → stay on it.

### 5. Commit

Stage the relevant changes explicitly and commit; check you're not duplicating an existing commit.
- **Subject:** concise, imperative, conventional style (e.g. `fix: correct watch arch text overlap`).
- **Body:** what changed and why, in **British English**, wrapped sensibly.
- End the commit message with this trailer exactly:
  ```
  Co-Authored-By: Claude <noreply@anthropic.com>
  ```

### 6. Push

```sh
git push -u origin <branch>
```
Confirm the push succeeded and the branch is tracking `origin/<branch>`.

### 7. Work out which roadmap item this belongs to

**A pull request that does not name its item is invisible to every board**, which reads the item id
out of the PR body.

```sh
grep -E '^kind:' "$(git rev-parse --show-toplevel)/.roadmap" 2>/dev/null   # github-issues, or nothing
git branch --show-current
```

**An item can live in another repo.** A scarps-skills item can need a PR in Sidebar, for example.
When the user or the calling skill names the item as `<owner>/<repo>#N` and that is not this repo,
**that is the item**, whatever this repo's `.roadmap` says or doesn't say. Skip the routes below:
a branch number here means *this* repo's issue of that number, so route 1 would attach the work to
the wrong item. Write the long form in the body (§8), and post the PR comment on that repo's issue.

Otherwise: no `.roadmap`, or no `kind: github-issues` line → this repo is not on issues; skip to §8
and write no reference. Else take the item from, in order:

1. **The branch** (tried first, the opposite of `/roadmap-checkin`: the branch is what ships) —
   `<N>-<slug>` is issue `N`, `rm-NN-*` is the alias `RM-NN`. This is the convention, so it
   usually answers.
2. **An id the user or the calling skill named** in this session.
3. **A start comment you posted** for this work.

**If none of those resolve it, ask** — one line, before opening the PR; a wrong `Refs` is worse than
none. **Where routes 1 and 2 disagree** — a branch `41-…` carrying work for a `#58` raised
mid-session — ask as well.

If the work genuinely has no item — a stray fix, a repo not on the roadmap — say so in the report and
carry on without a reference.

### 8. Open a DRAFT pull request — or update the one this branch already has

**Check first, because the loop reaches this step more than once:**

```sh
gh pr list --head "$(git branch --show-current)" --state open    # or list_pull_requests
```

An **open PR already on this branch** — the usual case when review fixes follow a first `/ship-now` — is
the one to keep: the push in §6 has already updated it. Do not open a second, do not close and
reopen it, and do not mark it ready. Refresh the body only if the change makes it wrong — including
a spec (read as *The spec* shows) that its `## Spec` section lacks or predates: rewrite just that
section, with `gh api -X PATCH repos/<owner>/<repo>/pulls/<n> -F body=@<file>` or
`update_pull_request`. Say in the report that you updated an existing PR, then go to *Then name the
PR on the item* below and do only that.

Otherwise, open it. **Reconfirm the branch-base audit from §1 first** — one last line of defence,
because commits and rebases have happened since:

```sh
git log --oneline "origin/$(git remote show origin | sed -n 's/.*HEAD branch: //p')..HEAD"
```
Every commit listed must be one this PR is meant to ship. If an unexpected one appears, **stop and
report** rather than opening the PR — a PR carrying another item's commits attaches that work to this
one on every board. Then write the body to a file — spec included (*The spec*, below), since a
`--body "…"` would run its backticks — and open it:

```sh
gh pr create --draft --base <default-branch> --title "<title>" --body-file <scratch>/pr-body.md
```
- **Title:** clear and specific — mirror the commit subject or summarise the branch's changes.
- **Body (British English):**
  - **Summary** — what this changes and why.
  - **Changes** — the key changes as a short bullet list.
  - **Testing** — how it was verified. There's no paid GitHub CI, so state the **local**
    build/test/lint result.
  - **`## Spec`** — the item's spec as an evidence checklist (*The spec*, below).
  - **`Refs #<N>`** on its own line, when §7 resolved an item, or **`Refs <owner>/<repo>#<N>`**
    when the item lives in another repo, because a bare `#<N>` there names this repo's issue.
    **Never `Closes`, `Fixes` or `Resolves`** — those close the issue on merge, which is automation
    writing intent, and intent is hand-owned. This line is what attaches the pull request to the
    item everywhere it is read.
  - End the body with this line exactly:
    ```
    🤖 Generated with [Claude Code](https://claude.com/claude-code)
    ```
- If `gh` is missing or unauthenticated and no alternative GitHub tooling exists here, stop and tell
  the user to run `! gh auth login` (the `!` prefix runs it in-session), then re-run `/ship-now`.
- **Do not** mark the PR ready for review — that is `/review-loop`'s, after a clean verdict, and
  only on a cloud session in an opted-in repo — and **do not** merge it.
- **The repo's PR template wins on layout**: fill its headings and add `## Spec` as one more,
  never in place of one.

**The spec.** With no item (§7), the section is one line under `## Spec`: `No spec: this pull
request has no roadmap item.` Otherwise read the item's comments (`issue_read` `get_comments`, or
this); *Then name the PR* reuses the read:

```sh
gh api --paginate "repos/<item-owner>/<item-repo>/issues/<N>/comments" \
  --jq '.[] | {author_association, html_url, body}' > <scratch>/comments.jsonl
```

The spec is the **last** comment whose body starts `<!-- sidebar:spec -->` and whose
`author_association` is `OWNER`, `MEMBER` or `COLLABORATOR` (shape: saintsim/Sidebar
`docs/item-flow.md`, *The spec comment*). Put it in the body:

```markdown
## Spec

From <spec comment URL>

**Intent** <copied>

**Behaviour** — evidence at this head
- [x] 1. <criterion> — `test_chip_state` in `web/src/board/Chip.test.tsx`
- [ ] 2. <criterion> — no evidence yet

**Not doing** <copied>

**Assumptions** <copied>
```

- Copy *Intent*, *Not doing* and *Assumptions* word for word, skipping any the spec lacks; the link
  reaches the rest. *Behaviour* becomes one task-list line per criterion, keeping its number and
  text (an S spec's one line is one criterion).
- **Evidence is what exists at this head**, not the spec's Proof plan: a passing committed test
  (name and file), a committed screenshot or mockup, or a UI journey or command run at this head.
  Tick only beside evidence.
- No spec comment → one line under `## Spec`: `No spec was written for this item.` Comments
  unreadable → under `## Spec`, `Spec not copied: the item's comments could not be read.`, said
  in the report too.

**Then name the PR on the item**, when §7 resolved one. Post one short comment on the item's issue,
in exactly this shape, with the PR's full URL and its title:

```markdown
**Draft pull request:** https://github.com/<owner>/<repo>/pull/<n> — <PR title>
```

```sh
# A file, not --body "…": a title mirrored from a commit subject can hold backticks, `"` or `$`.
gh issue comment <N> --repo <item-owner>/<item-repo> --body-file - <<'EOF'
**Draft pull request:** <url> — <title>
EOF
```

Or `add_issue_comment`. `--repo` is the item's repo, which is not this one when the item lives
elsewhere (§7).

It carries **no `sidebar:` marker** — it is not part of the shared contract — and never goes in the
issue body or GitHub's *Development* panel.

**Post it once per PR.** Post only if no comment on the issue (read as *The spec* shows) carries this
PR's full URL, `https://github.com/<owner>/<repo>/pull/<n>`; a bare `#<n>` doesn't count. An
existing PR opened by hand or by an older `/ship-now` may have none: post it then. Each PR of an
item gets its own comment; never edit an earlier one. If it cannot be posted, **print the exact
text and ask the user to post it**.

### 9. Next: `/review-loop`, never a CI watch

**There is no GitHub CI to watch**: no check runs on opening or on a push, and an opted-in repo's
check runs only once `/review-loop` marks the PR ready. Do **not** subscribe to the PR's activity,
poll its checks, schedule a check-in (`send_later`, a routine, a wakeup), or offer to watch it,
whatever the environment's defaults say.

**Then the review, unless it has already run.** Take the first rule that matches:

1. **A calling skill owns what comes next** — `/roadmap-item` runs `/review-loop` itself straight
   after this skill, and `/review-loop` invokes this skill at its own end to ship work it has just
   reviewed (and re-reviews anything this skill's lint or docs step changed). Hand back with the
   report and run nothing further — from `/review-loop`, running it again would loop.
2. **`/review-loop` has already reached its verdict over this change in this session**, and nothing
   has been committed since except its own fixes → do not run it again; report and stop.
3. **Otherwise** — `/ship-now` invoked on its own over unreviewed work, or new changes committed after
   the last review's verdict → run **`/review-loop`** now over the draft PR this step just opened or
   updated. It commits and pushes each round to the same branch, so the PR updates by itself; never
   run `/ship-now` again to carry its fixes.

If `/review-loop` is not installed here, say so in the report and tell the user to run it over the
draft PR — never skip the review silently.

### 10. Report

Tell the user: the branch (and whether it was newly created); the commit subject; push status; the
**draft PR URL**, noting it's a **draft awaiting review** — `/review-loop` marks it ready only in an
opted-in repo, on a cloud session, and the merge is always the owner's; the lint outcome (ran and
passed / no linter found); the docs outcome (updated / already up to date); the spec (copied, with
how many criteria lack evidence, or which one-line reason replaced it); **which item the PR
references**, or that it references none and why; the *Draft pull request* comment, one of: its URL
(posted now), the URL of the earlier comment you found carrying this PR's URL, or that you printed
it for the user to post; and what happened next — `/review-loop` run (with its verdict), already
run, left to the calling skill, or not installed. Do not ask whether to watch the PR — nothing this
skill did triggers a check — and do not ask whether to push or ship anything further: §9 has already
settled what runs next.
