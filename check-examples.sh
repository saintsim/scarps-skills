#!/usr/bin/env bash
# Feed every marked example in the skills to Sidebar's own parsers, so an edit to an example that
# Sidebar would drop is caught here rather than on the board.
#
# An example is a fenced block (``` or ~~~) with a line of its own reading one of the four markers:
#   <!-- sidebar:start -->      → parse_start_comment
#   <!-- sidebar:stage -->      → parse_spec_stage when it says `stage: spec`, else parse_stage_comment
#   <!-- sidebar:spec -->       → parse_spec_comment
#   <!-- sidebar:delivered -->  → parse_delivered_comment, which must also read a branch, and the
#                                 PR when the `**Pull request:**` line names a real one
# Every .md in this checkout is searched — tracked or new, the README included. A marker quoted
# inline in prose is not an example and is skipped. A line holding something like a marker that is
# not the marker line of a checked example — a typo, no fence, a blockquote, text around it —
# fails, as does a fence holding two markers: either would otherwise go unchecked without a word.
# That includes an untracked scratch file, a spec draft say, left in the checkout: move it out.
#
# The parsers come from a Sidebar checkout's origin/main, exported with `git archive` — never its
# working tree, which may hold someone's half-finished change. The checkout is --sidebar DIR, else
# $SIDEBAR_DIR, else a Sidebar clone beside this repo's main checkout. It is fetched first unless
# --no-fetch; a failed fetch warns and uses the origin/main it already has.
#
# Sidebar is private, and its parser needs Python 3.11 or later (datetime.UTC). Where either is
# missing — a cloud session, typically, which has no Sidebar checkout — or Sidebar's parsers are not
# the ones this script calls, the check does not run, says so, and exits 2. Nothing is verified
# then: it is a skipped check, never a passing one.
#
# Usage: ./check-examples.sh [--sidebar DIR] [--no-fetch]
# Exit: 0 every example parses, 1 one or more do not (or none were found), 2 the check could not run.
set -euo pipefail

# Follow symlinks to the script itself, so a link to it elsewhere still finds this checkout.
src="${BASH_SOURCE[0]}"
while [ -L "${src}" ]; do
  dir="$(cd -P "$(dirname "${src}")" && pwd)"
  src="$(readlink "${src}")"
  case "${src}" in /*) ;; *) src="${dir}/${src}" ;; esac
done
REPO_DIR="$(cd -P "$(dirname "${src}")" && pwd)"
sidebar_dir="${SIDEBAR_DIR:-}"
fetch=yes

die() { echo "error: $*" >&2; exit 2; }
# The one message every "cannot run" path ends with, so a reader never mistakes a skip for a pass.
skip() { echo "error: $*" >&2; echo "The examples were NOT checked." >&2; exit 2; }

while [ $# -gt 0 ]; do
  case "$1" in
    --sidebar) [ $# -ge 2 ] || die "--sidebar needs a directory"; sidebar_dir="$2"; shift 2 ;;
    --no-fetch) fetch=no; shift ;;
    -h|--help) sed -n '2,/^set -euo/{/^set -euo/d;s/^# \{0,1\}//;p;}' "${src}"; exit 0 ;;
    *) die "unknown argument: $1 (try --help)" ;;
  esac
done

common="$(git -C "${REPO_DIR}" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" \
  || skip "${REPO_DIR} is not a git checkout"

# Beside the main checkout rather than beside REPO_DIR: run from a worktree under
# .claude/worktrees/, REPO_DIR's parent is not where the owner's clones live.
[ -n "${sidebar_dir}" ] || sidebar_dir="$(dirname "$(dirname "${common}")")/Sidebar"
git -C "${sidebar_dir}" rev-parse --git-dir >/dev/null 2>&1 \
  || skip "no Sidebar checkout at ${sidebar_dir} — Sidebar is private, so a cloud session has none; name one with --sidebar DIR or \$SIDEBAR_DIR"

# No terminal prompt: a fetch needing credentials fails at once into the warning instead of hanging.
if [ "${fetch}" = yes ] && ! GIT_TERMINAL_PROMPT=0 git -C "${sidebar_dir}" fetch --quiet origin main 2>/dev/null; then
  echo "warning: could not fetch ${sidebar_dir}; using the origin/main it already has" >&2
fi
sha="$(git -C "${sidebar_dir}" rev-parse --short origin/main 2>/dev/null)" \
  || skip "${sidebar_dir} has no origin/main"

# Newest first; the plain python3 last, since on a Mac it is often the system's 3.9.
python=""
for candidate in $(for minor in $(seq 20 -1 11); do echo "python3.${minor}"; done) python3; do
  if command -v "${candidate}" >/dev/null 2>&1 \
    && "${candidate}" -c 'import sys; sys.exit(sys.version_info < (3, 11))' 2>/dev/null; then
    python="${candidate}"; break
  fi
done
[ -n "${python}" ] || skip "no Python 3.11 or later on PATH — Sidebar's parser needs datetime.UTC"

tmp="$(mktemp -d)" || skip "could not make a temporary directory"
trap 'rm -rf "${tmp}"' EXIT
git -C "${sidebar_dir}" archive origin/main sidebar | tar -x -C "${tmp}" \
  || skip "could not export sidebar/ from ${sidebar_dir} origin/main"
git -C "${REPO_DIR}" ls-files -z --cached --others --exclude-standard '*.md' >"${tmp}/files" \
  || skip "could not list the .md files in ${REPO_DIR}"

echo "Checking the examples against Sidebar origin/main ${sha} (${sidebar_dir})"
echo

# The script itself arrives on stdin, so the file list goes through a file. -I keeps the
# interpreter from importing anything out of the current directory; the exported package is put on
# the path explicitly instead.
"${python}" -I - "${tmp}" "${REPO_DIR}" "${tmp}/files" <<'PY'
import re
import sys
from pathlib import Path

sidebar, repo, listing = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
sys.path.insert(0, sidebar)


def cannot_run(reason):
    """Exit 2 — a skip, not a failure: nothing about the examples was learnt."""
    print(f"error: {reason}", file=sys.stderr)
    print("The examples were NOT checked.", file=sys.stderr)
    sys.exit(2)


PARSERS = ("parse_start_comment", "parse_stage_comment", "parse_spec_stage",
           "parse_spec_comment", "parse_delivered_comment")
try:
    from sidebar import issues
except Exception as error:  # an import that fails at all means nothing below can be trusted
    cannot_run(f"could not import Sidebar's sidebar/issues.py: {error!r}")
# A renamed parser is drift in Sidebar, not a broken example, so it is a skip and says which.
missing = [name for name in PARSERS if not callable(getattr(issues, name, None))]
if missing:
    cannot_run(f"Sidebar's sidebar/issues.py has no {', '.join(missing)} — its parsers changed")

FENCE = re.compile(r"^(?P<indent> *)(?P<run>`{3,}|~{3,})(?P<info>.*)$")
# Anything like a marker, whatever its spelling and wherever on the line, once inline code spans
# (a marker quoted in prose) are taken out — Sidebar finds its markers by substring.
MARKER_LIKE = re.compile(r"<!--\s*sidebar", re.I)
CODE_SPAN = re.compile(r"(`+).*?\1")
PR_LINE = re.compile(r"\*\*Pull request:\*\*\s+(?P<url>https://github\.com/[\w.-]+/[\w.-]+/pull/\d+)")
# Only names a failure; the parsers themselves decide what reads. Quoted or capitalised, as Sidebar
# reads it.
SPEC_STAGE = re.compile(r"""^\s*stage:\s*["']?spec["']?\s*(#.*)?$""", re.M | re.I)
# Sidebar's own order for a comment carrying two markers (issues._marker_kind).
MARKERS = [issues.START_MARKER, issues.STAGE_MARKER, issues.DELIVERED_MARKER, issues.SPEC_MARKER]
CONTEXT = dict(
    created_at="2026-01-01T00:00:00Z",
    html_url="https://github.com/owner/repo/issues/1#issuecomment-1",
    slug="owner/repo",
    project="repo",
    item_id="#1",
)


def is_fence_close(line, run):
    """A bare run of the opener's character, at least as long, as CommonMark has it."""
    close = FENCE.match(line)
    return bool(close and close["run"][0] == run[0] and len(close["run"]) >= len(run)
                and not close["info"].strip())


def examples(lines):
    """Yield (marker line numbers, body) for each fenced block holding a marker on a line of its own.

    Only the outermost fence is tracked: a ```yaml inside a ````markdown example is content. The
    opener's indentation is taken off every line, as a list item's example is indented. An
    unclosed fence runs to the end of the file, as it renders."""
    i = 0
    while i < len(lines):
        opener = FENCE.match(lines[i])
        # A backtick fence's info string may not hold a backtick; that line is inline code.
        if not opener or (opener["run"][0] == "`" and "`" in opener["info"]):
            i += 1
            continue
        indent, run = len(opener["indent"]), opener["run"]
        body, j = [], i + 1
        while j < len(lines) and not is_fence_close(lines[j], run):
            line = lines[j]
            body.append(line[min(indent, len(line) - len(line.lstrip(" "))):])
            j += 1
        at = [i + 2 + k for k, line in enumerate(body) if line.strip() in MARKERS]
        if at:
            yield at, "\n".join(body)
        i = j + 1


def parse(body):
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
        # Both dropped it: name the failure for the parser the block was written for.
        if SPEC_STAGE.search(body):
            return "spec stage", "dropped by parse_spec_stage"
        return "stage", "dropped by parse_stage_comment"
    delivered = issues.parse_delivered_comment(body, **CONTEXT)
    if not delivered:
        return "delivered", "dropped by parse_delivered_comment"
    if not delivered.branch:
        return "delivered", "no branch `…` read after the marker"
    named = PR_LINE.search(body)
    if named and delivered.pr_url != named["url"]:
        return "delivered", f"read PR {delivered.pr_url or '(none)'}, but the Pull request line names {named['url']}"
    return "delivered", None


def check(lines):
    """Yield (ok, line, kind, reason) for every example in one file, then every stray marker."""
    checked = set()
    for at, body in examples(lines):
        checked.update(at)
        if len(at) > 1:
            yield False, at[1], "example", f"a second marker in one fence (the first is line {at[0]})"
            continue
        try:
            kind, reason = parse(body)
        except TypeError as error:  # a parser's signature changed: drift in Sidebar, not the example
            cannot_run(f"a Sidebar parser no longer takes the arguments this script passes: {error}")
        except Exception as error:  # a parser crashing on an example is that example failing
            kind, reason = "example", f"the parser raised {error!r}"
        yield reason is None, at[0], kind, reason
    for number, line in enumerate(lines, 1):
        if number not in checked and MARKER_LIKE.search(CODE_SPAN.sub("", line)):
            yield False, number, "marker", "a marker-like line that is not the marker line of a fenced example"


paths = sorted({p for p in listing.read_text(encoding="utf-8").split("\0") if p})
# Gathered first and printed at the end, so a run that stops as cannot-run part way prints no "ok"
# lines that would read as a partial pass.
report, failed = [], 0
for rel in paths:
    path = repo / rel
    if not path.is_file():  # tracked but deleted in this working tree: nothing left to ship
        continue
    try:
        lines = path.read_text(encoding="utf-8").splitlines()
    except (OSError, UnicodeDecodeError) as error:
        cannot_run(f"could not read {rel}: {error}")
    for ok, line, kind, reason in check(lines):
        failed += not ok
        report.append(f"ok    {rel}:{line}  {kind}" if ok else f"FAIL  {rel}:{line}  {kind} — {reason}")

checked = len(report)
if report:
    print("\n".join(report))
    print()
if not checked:
    print("No marked examples found — the search itself is broken, or the markers moved.")
    sys.exit(1)
print(f"{checked} checked, {failed} failing.")
sys.exit(1 if failed else 0)
PY
