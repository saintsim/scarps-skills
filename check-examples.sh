#!/usr/bin/env bash
# Feed every marked example in the skills to Sidebar's own parsers, so an edit to an example that
# Sidebar would drop is caught here rather than on the board.
#
# An example is a fenced block with a line of its own reading one of the four markers:
#   <!-- sidebar:start -->      → parse_start_comment
#   <!-- sidebar:stage -->      → parse_spec_stage when it says `stage: spec`, else parse_stage_comment
#   <!-- sidebar:spec -->       → parse_spec_comment
#   <!-- sidebar:delivered -->  → parse_delivered_comment, which must also read the branch, and the
#                                 PR when the `**Pull request:**` line names a real one
# Every tracked .md in this repo is searched, the README included. A marker quoted inline in prose
# is not an example and is skipped.
#
# The parsers come from a Sidebar checkout's origin/main, exported with `git archive` — never its
# working tree, which may hold someone's half-finished change. The checkout is --sidebar DIR, else
# $SIDEBAR_DIR, else a Sidebar clone beside this repo's main checkout. It is fetched first unless
# --no-fetch; a failed fetch warns and uses the origin/main it already has.
#
# Sidebar is private, and its parser needs Python 3.11 or later (datetime.UTC). Where either is
# missing — a cloud session, typically, which has no Sidebar checkout — the check does not run,
# says so, and exits 2. Nothing is verified then: it is a skipped check, never a passing one.
#
# Usage: ./check-examples.sh [--sidebar DIR] [--no-fetch]
# Exit: 0 every example parses, 1 one or more do not (or none were found), 2 the check could not run.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
sidebar_dir="${SIDEBAR_DIR:-}"
fetch=yes

die() { echo "error: $*" >&2; exit 2; }
# The one message every "cannot run" path ends with, so a reader never mistakes a skip for a pass.
skip() { echo "error: $*" >&2; echo "The examples were NOT checked." >&2; exit 2; }

while [ $# -gt 0 ]; do
  case "$1" in
    --sidebar) [ $# -ge 2 ] || die "--sidebar needs a directory"; sidebar_dir="$2"; shift 2 ;;
    --no-fetch) fetch=no; shift ;;
    -h|--help) sed -n '2,/^set -euo/{/^set -euo/d;s/^# \{0,1\}//;p;}' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) die "unknown argument: $1 (try --help)" ;;
  esac
done

# Beside the main checkout rather than beside REPO_DIR: run from a worktree under
# .claude/worktrees/, REPO_DIR's parent is not where the owner's clones live.
if [ -z "${sidebar_dir}" ]; then
  common="$(git -C "${REPO_DIR}" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" \
    || die "${REPO_DIR} is not a git checkout"
  sidebar_dir="$(dirname "$(dirname "${common}")")/Sidebar"
fi
git -C "${sidebar_dir}" rev-parse --git-dir >/dev/null 2>&1 \
  || skip "no Sidebar checkout at ${sidebar_dir} — Sidebar is private, so a cloud session has none; name one with --sidebar DIR or \$SIDEBAR_DIR"

if [ "${fetch}" = yes ] && ! git -C "${sidebar_dir}" fetch --quiet origin main 2>/dev/null; then
  echo "warning: could not fetch ${sidebar_dir}; using the origin/main it already has" >&2
fi
sha="$(git -C "${sidebar_dir}" rev-parse --short origin/main 2>/dev/null)" \
  || skip "${sidebar_dir} has no origin/main"

python=""
for candidate in python3.13 python3.12 python3.11 python3; do
  if command -v "${candidate}" >/dev/null 2>&1 \
    && "${candidate}" -c 'import sys; sys.exit(sys.version_info < (3, 11))' 2>/dev/null; then
    python="${candidate}"; break
  fi
done
[ -n "${python}" ] || skip "no Python 3.11 or later on PATH — Sidebar's parser needs datetime.UTC"

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT
git -C "${sidebar_dir}" archive origin/main sidebar | tar -x -C "${tmp}" \
  || skip "could not export sidebar/ from ${sidebar_dir} origin/main"

echo "Checking the examples against Sidebar origin/main ${sha} (${sidebar_dir})"
echo

# The script itself arrives on stdin, so the file list goes through a file. -I keeps the
# interpreter from importing anything out of the current directory; the exported package is put on
# the path explicitly instead.
git -C "${REPO_DIR}" ls-files -z '*.md' >"${tmp}/files"
"${python}" -I - "${tmp}" "${REPO_DIR}" "${tmp}/files" <<'PY'
import re
import sys
from pathlib import Path

sidebar, repo, listing = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
sys.path.insert(0, sidebar)
from sidebar import issues  # noqa: E402

FENCE = re.compile(r"^(?P<indent> *)(?P<ticks>`{3,})(?P<info>[^`]*)$")
PR_LINE = re.compile(r"\*\*Pull request:\*\*\s+(?P<url>https://github\.com/[\w.-]+/[\w.-]+/pull/\d+)")
# Sidebar's own order for a comment carrying two markers (issues._marker_kind).
MARKERS = [issues.START_MARKER, issues.STAGE_MARKER, issues.DELIVERED_MARKER, issues.SPEC_MARKER]
CONTEXT = dict(
    created_at="2026-01-01T00:00:00Z",
    html_url="https://github.com/owner/repo/issues/1#issuecomment-1",
    slug="owner/repo",
    project="repo",
    item_id="#1",
)


def examples(text):
    """Yield (the marker's line number, body) for each fenced block holding a marker on a line of
    its own.

    Only the outermost fence is tracked: a ```yaml inside a ````markdown example is content. A
    fence closes on a bare run of at least as many backticks, as CommonMark has it, and its
    indentation is taken off every line, as a list item's example is indented."""
    lines = text.splitlines()
    i = 0
    while i < len(lines):
        opener = FENCE.match(lines[i])
        if not opener:
            i += 1
            continue
        indent, ticks = len(opener["indent"]), len(opener["ticks"])
        body, j = [], i + 1
        while j < len(lines):
            close = FENCE.match(lines[j])
            if close and len(close["ticks"]) >= ticks and not close["info"].strip():
                break
            line = lines[j]
            body.append(line[min(indent, len(line) - len(line.lstrip(" "))):])
            j += 1
        at = next((k for k, line in enumerate(body) if line.strip() in MARKERS), None)
        if at is not None:
            yield i + 2 + at, "\n".join(body)
        i = j + 1


def check(body):
    """What the parser made of one example: (kind, None) when it reads, else (kind, reason)."""
    own = {line.strip() for line in body.splitlines()}
    marker = next(m for m in MARKERS if m in own)
    if marker == issues.START_MARKER:
        return "start", None if issues.parse_start_comment(body, **CONTEXT) else "dropped by parse_start_comment"
    if marker == issues.SPEC_MARKER:
        return "spec", None if issues.parse_spec_comment(body, **CONTEXT) else "dropped by parse_spec_comment"
    if marker == issues.STAGE_MARKER:
        if issues.parse_spec_stage(body, **CONTEXT):
            return "spec stage", None
        if issues.parse_stage_comment(body, **CONTEXT):
            return "stage", None
        return "stage", "dropped by parse_stage_comment and parse_spec_stage"
    delivered = issues.parse_delivered_comment(body, **CONTEXT)
    if not delivered:
        return "delivered", "dropped by parse_delivered_comment"
    if not delivered.branch:
        return "delivered", "no branch `…` read off the heading"
    named = PR_LINE.search(body)
    if named and delivered.pr_url != named["url"]:
        return "delivered", f"read PR {delivered.pr_url or '(none)'}, but the Pull request line names {named['url']}"
    return "delivered", None


paths = sorted(p for p in listing.read_text(encoding="utf-8").split("\0") if p)
checked = failed = 0
for rel in paths:
    for line, body in examples((repo / rel).read_text(encoding="utf-8")):
        kind, reason = check(body)
        checked += 1
        if reason:
            failed += 1
            print(f"FAIL  {rel}:{line}  {kind} — {reason}")
        else:
            print(f"ok    {rel}:{line}  {kind}")

print()
if not checked:
    print("No marked examples found — the search itself is broken, or the markers moved.")
    sys.exit(1)
print(f"{checked} examples, {failed} failing.")
sys.exit(1 if failed else 0)
PY
