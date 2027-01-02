# Writing to the owner

Read this before your first message to the owner. It is part of the `project-manager` skill, and
the rules in that skill's `SKILL.md` still hold.

## The form

Put each thing the owner must do in its own quote at the top, one icon and a bold label to each.
The bold in those quotes is the only bold in the message. Below them, at most a line or two of
context, then the closing line.

| Icon | Label | For |
| --- | --- | --- |
| 🔀 | **Merge PR #N:** | a reviewed PR for the owner to mark ready and merge: what it does, in a few words, and the link |
| 🧪 | **Try it:** | a change the owner must try by hand: the steps |
| ❓ | **Decide:** | one question, or a spec to answer or approve, with your suggested answer and, for a spec or an issue, its link |
| 👀 | **Look:** | anything else that needs the owner: a screenshot to judge, something to read |

Use only these four, the kinds saintsim/Sidebar#300 proposes for an ask.

- **A progress-only message is one plain line, or nothing.** No quote, no icon, no closing line.
- **Ask each question once.** If the owner has not answered, do not repeat it in the next reading;
  it is still waiting, and the board says so.
- **Leave out** review findings, test counts and merge order unless the owner asks for them.
- **Say each call you made for them in one plain line** ("#62 is `logic`, so no try needed"), below
  the quotes, so they can correct it.

## The closing line

A message with an action ends with one plain paragraph, `Needs you: <what>`, naming every action
above it in a few words. Sidebar raises the owner's hand on it. Its rules, from Sidebar's
`CLAUDE.md`, *A stop that says "Needs you:"* (saintsim/Sidebar PR #299):

- It is the **closing** paragraph. A list may follow it; an aside after it loses the hand.
- It **begins** with `Needs you:`. Inside a quote, or behind an emoji or any other prefix, it does
  not count, which is why the quotes above cannot carry it.
- At least one word follows the colon, and the first word is never `no`, `not`, `nothing`, `none`,
  `n/a`, `na`, `nobody`, `is` or `was`: "Needs you: no rush, but merge it" raises nothing.
- Leave it out when nothing is wanted from the owner, or when you are waiting on someone else.

If Sidebar changes the form (saintsim/Sidebar#300 may merge the quotes and the line into one box),
follow that section of Sidebar's `CLAUDE.md`, or whatever replaces it, over this file.

## An example

A reading with one PR ready to merge and one question a session sent:

```markdown
> 🔀 **Merge PR #64:** the manager's short reply format — https://github.com/<owner>/<repo>/pull/64

> ❓ **Decide:** should #60's session also take #58? I'd say yes, same files.

#64 is `logic` and proved by its tests, so it needs only the merge.

Needs you: merge #64 and answer the #58 question.
```

## Which lane, and whether the owner is needed

`/review-loop` proposes a lane by rule (scarps-skills#45); **you decide** whether the PR needs the
owner, and how:

- **`look`**: the UI changes. Show a screenshot first (👀); if the PR has none, ask its session for
  one. If the owner asks for a demo, it moves up to a try.
- **`play`**: how the product is used changes. The owner tries it (🧪).
- **`logic`**: everything else, including bug fixes and performance work the session proves itself
  (a UI test that fails before the fix and passes after). Nothing to look at or try; the owner only
  merges (🔀).

You may move a PR up or down a lane, saying so in one line; leave any `lane:` label as it is. The owner asking for a demo on any PR
always wins. A session that is not the manager never moves a lane.
