#!/usr/bin/env bash
# Hold every skill file to a word budget, and the files already over it to a ratchet.
#
# A skill file is any .md inside a skill's directory (one holding a SKILL.md), counted with wc -w.
# A symlinked .md is not followed, and a renamed or split file is a new file, so it has no allowance.
#   under budget   — at most BUDGET words and not in the baseline: fine.
#   at baseline    — over budget, listed in length-baseline.tsv, and exactly its figure: fine.
#   over budget    — over BUDGET with no baseline entry: a breach. New files get no allowance.
#   over baseline  — longer than its baseline figure: a breach. Cut as much as was added.
#   baseline stale — shorter than its figure, or back under budget, or gone: a breach until the
#                    figure is lowered, so the slack a cut made cannot be spent again. --update does it.
#
# The baseline only moves down. Each figure is also compared with the default branch's copy of
# length-baseline.tsv: a raised figure, or a file added to the baseline, is a breach. A branch that
# is merely behind the default branch reads as a raise too, and merging the default branch in
# clears it. A ref that cannot be read stops the check; a ref with no baseline yet is noted and
# skipped, which is only ever true before the baseline first lands.
#
# Usage: ./check-length.sh [--update] [--against REF]
#   --update       lower each baseline figure to the file's current count and drop the entries for
#                  files back under budget or gone. It never raises a figure and never adds an entry.
#   --against REF  compare the baseline with REF's copy instead of origin's default branch
# Exit: 0 every file within its limit, 1 a breach, 2 the check could not run.
set -euo pipefail

BUDGET=1500
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASELINE_NAME="length-baseline.tsv"
BASELINE="${REPO_DIR}/${BASELINE_NAME}"
update=no
against=""

die() { echo "error: $*" >&2; exit 2; }

while [ $# -gt 0 ]; do
  case "$1" in
    --update) update=yes; shift ;;
    --against) [ $# -ge 2 ] || die "--against needs a git ref"; against="$2"; shift 2 ;;
    -h|--help) sed -n '2,/^set -euo/{/^set -euo/d;s/^# \{0,1\}//;p;}' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) die "unknown argument: $1 (try --help)" ;;
  esac
done

[ -f "${BASELINE}" ] || die "no ${BASELINE_NAME} — the baseline is committed beside this script"

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

# Reads a baseline into "path<TAB>words" rows, refusing anything else: a malformed row would
# otherwise turn into an orphan entry, and --update would silently drop the real one.
parse_baseline() {
  local source="$1" label="$2"
  tr -d '\r' < "${source}" | awk -v label="${label}" '
    /^[[:space:]]*(#|$)/ { next }
    !/^[^\t ]([^\t]*[^\t ])?\t[0-9]+$/ {
      printf "error: %s line %d is not path<TAB>words: %s\n", label, NR, $0 > "/dev/stderr"; exit 2
    }
    {
      split($0, f, "\t")
      if (f[1] in seen) { printf "error: %s lists %s twice\n", label, f[1] > "/dev/stderr"; exit 2 }
      seen[f[1]] = 1; print
    }
  ' || die "cannot use ${label}"
}

# Current counts, one "path<TAB>words" line per skill file, paths relative to the repo. The count
# is taken into a variable so an unreadable file stops the check instead of counting as 0 words.
list_skill_files() {
  local skill_md
  for skill_md in */SKILL.md; do
    [ -e "${skill_md}" ] || continue
    find "$(dirname "${skill_md}")" -type f -name '*.md' || return 1
  done
}
cd "${REPO_DIR}"
list_skill_files > "${work}/files.raw" || die "cannot list the skill files — see find's error above"
LC_ALL=C sort "${work}/files.raw" > "${work}/files"
: > "${work}/current"
while IFS= read -r f; do
  words="$(wc -w < "${f}")" || die "cannot read ${f}"
  printf '%s\t%s\n' "${f}" "${words//[[:space:]]/}" >> "${work}/current"
done < "${work}/files"
[ -s "${work}/current" ] || die "no skill files found under ${REPO_DIR}"

parse_baseline "${BASELINE}" "${BASELINE_NAME}" > "${work}/baseline"

# The default branch's baseline, for the only-moves-down rule. Never guess the branch's name, and
# never let an unreadable ref quietly turn the comparison off.
if [ -z "${against}" ]; then
  against="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)" \
    || die "cannot tell origin's default branch — run: git remote set-head origin --auto, or pass --against REF"
fi
git rev-parse --verify --quiet "${against}^{commit}" > /dev/null \
  || die "${against} is not a commit here — fetch it, or name another with --against"
compare=yes
if git show "${against}:${BASELINE_NAME}" > "${work}/theirs.raw" 2>/dev/null; then
  parse_baseline "${work}/theirs.raw" "${against}:${BASELINE_NAME}" > "${work}/theirs"
else
  compare=no
  : > "${work}/theirs"
fi

if [ "${update}" = yes ]; then
  # Lower, never raise: keep min(figure, count) for files still over budget; drop the rest.
  {
    tr -d '\r' < "${BASELINE}" | grep -E '^[[:space:]]*#' || true
    awk -F'\t' -v OFS='\t' -v budget="${BUDGET}" '
      NR == FNR { cur[$1] = $2 + 0; next }
      ($1 in cur) && cur[$1] > budget { print $1, (cur[$1] < $2 + 0 ? cur[$1] : $2 + 0) }
    ' "${work}/current" "${work}/baseline"
  } > "${work}/updated"
  # Compare the parsed rows, not the bytes, so normalised line endings alone report nothing.
  if { grep -Ev '^[[:space:]]*#' "${work}/updated" || true; } | cmp -s - "${work}/baseline"; then
    echo "Nothing to lower in ${BASELINE_NAME}."
  else
    cp "${work}/updated" "${BASELINE}"
    echo "Lowered ${BASELINE_NAME} where files have shrunk; no figure was raised."
  fi
  echo
  parse_baseline "${BASELINE}" "${BASELINE_NAME}" > "${work}/baseline"
fi

echo "Skill files against a ${BUDGET}-word budget; over-budget files against ${BASELINE_NAME}."
if [ "${compare}" = yes ]; then
  echo "Baseline compared with ${against}'s copy: a figure may only go down."
else
  echo "Baseline not compared: ${against} has no ${BASELINE_NAME} yet."
fi
echo

# One pass joins the three inputs and prints a row per file, then per orphan baseline entry, then
# the advice for each kind of breach found. It exits 1 on a breach; anything above 1 is awk failing.
set +e
awk -F'\t' -v budget="${BUDGET}" -v compare="${compare}" -v ref="${against}" '
  BEGIN { fmt = "%7s %7s  %-45s %s\n"; printf fmt, "words", "limit", "status", "file" }
  FILENAME == ARGV[1] { theirs[$1] = $2 + 0; next }
  FILENAME == ARGV[2] { base[$1] = $2 + 0; next }
  {
    path = $1; words = $2 + 0; seen[path] = 1
    if (path in base) {
      limit = base[path]
      if (words > limit)        status = "OVER BASELINE by " (words - limit)
      else if (words <= budget) status = "BASELINE STALE: under budget, run --update"
      else if (words < limit)   status = "BASELINE STALE: cut to " words ", run --update"
      else                      status = "at baseline"
    } else {
      limit = budget
      status = (words > budget) ? "OVER BUDGET by " (words - budget) : "under budget"
    }
    row(words, limit, status, path)
  }
  END {
    for (p in base) {
      if (!(p in seen)) row("-", base[p], "BASELINE STALE: no such file, run --update", p)
      if (compare == "yes") {
        if (!(p in theirs))         row("-", base[p], "BASELINE ADDED: not in " ref "'"'"'s baseline", p)
        else if (base[p] > theirs[p]) row("-", base[p], "BASELINE RAISED from " theirs[p] " on " ref, p)
      }
    }
    printf "\n%d file(s) checked, %d breach(es).\n", checked, breaches
    if (over)   print "OVER: cut the file back to its limit. CLAUDE.md (*Length*) says what a skill keeps and sheds."
    if (stale)  print "STALE: run ./check-length.sh --update and commit the lowered baseline."
    if (raised) print "RAISED or ADDED: restore " ref "'"'"'s figure; never raise one. If this branch is behind " ref ", merge it in first: the difference may be a cut made there."
    exit (breaches > 0 ? 1 : 0)
  }
  function row(w, l, s, p) {
    if (w != "-") checked++
    if (s ~ /^OVER/) { breaches++; over = 1 }
    else if (s ~ /^BASELINE STALE/) { breaches++; stale = 1 }
    else if (s ~ /^BASELINE (RAISED|ADDED)/) { breaches++; raised = 1 }
    printf fmt, w, l, s, p
  }
' "${work}/theirs" "${work}/baseline" "${work}/current"
status=$?
set -e

[ "${status}" -le 1 ] || die "awk failed (exit ${status}) — the check did not run"
exit "${status}"
