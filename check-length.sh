#!/usr/bin/env bash
# Hold every skill file to a word budget, and the files already over it to a ratchet.
#
# A skill file is any .md inside a skill's directory (one holding a SKILL.md), counted with wc -w.
#   under budget   — at most BUDGET words and not in the baseline: fine.
#   at baseline    — over budget, listed in length-baseline.tsv, and exactly its figure: fine.
#   over budget    — over BUDGET with no baseline entry: a breach. New files get no allowance.
#   over baseline  — longer than its baseline figure: a breach. Cut as much as was added.
#   baseline stale — shorter than its figure, or back under budget: a breach until the figure is
#                    lowered, so the slack a cut made cannot be spent again later. --update does it.
#
# The baseline only moves down. Each figure is also compared with the default branch's copy of
# length-baseline.tsv: a raised figure, or a file added to the baseline, is a breach. When there is
# no copy there yet, or the ref cannot be read, that comparison is skipped and says so.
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

# Current counts, one "path<TAB>words" line per skill file, paths relative to the repo.
cd "${REPO_DIR}"
for skill_md in */SKILL.md; do
  [ -e "${skill_md}" ] || continue
  find "$(dirname "${skill_md}")" -type f -name '*.md' | LC_ALL=C sort | while IFS= read -r f; do
    printf '%s\t%s\n' "${f}" "$(wc -w < "${f}" | tr -d ' ')"
  done
done > "${work}/current"
[ -s "${work}/current" ] || die "no skill files found under ${REPO_DIR}"

# Baseline entries without their comment lines.
grep -v '^#' "${BASELINE}" | grep -v '^[[:space:]]*$' > "${work}/baseline" || true

if [ "${update}" = yes ]; then
  # Lower, never raise: keep min(figure, count) for files still over budget; drop the rest.
  {
    grep '^#' "${BASELINE}" || true
    awk -F'\t' -v OFS='\t' -v budget="${BUDGET}" '
      NR == FNR { cur[$1] = $2; next }
      ($1 in cur) && cur[$1] > budget { print $1, (cur[$1] < $2 ? cur[$1] : $2) }
    ' "${work}/current" "${work}/baseline"
  } > "${work}/updated"
  cp "${work}/updated" "${BASELINE}"
  echo "Lowered ${BASELINE_NAME} where files have shrunk; no figure was raised."
  echo
  grep -v '^#' "${BASELINE}" | grep -v '^[[:space:]]*$' > "${work}/baseline" || true
fi

# The default branch's baseline, for the only-moves-down rule.
if [ -z "${against}" ]; then
  against="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || echo origin/main)"
fi
compare=yes
if git show "${against}:${BASELINE_NAME}" > "${work}/theirs.raw" 2>/dev/null; then
  grep -v '^#' "${work}/theirs.raw" | grep -v '^[[:space:]]*$' > "${work}/theirs" || true
else
  compare=no
  : > "${work}/theirs"
fi

echo "Skill files against a ${BUDGET}-word budget; over-budget files against ${BASELINE_NAME}."
if [ "${compare}" = yes ]; then
  echo "Baseline compared with ${against}'s copy: a figure may only go down."
else
  echo "Baseline not compared: ${against} has no ${BASELINE_NAME} (new baseline, or ref not fetched)."
fi
echo

# One pass joins the three inputs and prints a row per file, then per orphan baseline entry.
# Its exit status is the breach count, capped, so the shell can turn it into 0 or 1.
set +e
awk -F'\t' -v budget="${BUDGET}" -v compare="${compare}" -v ref="${against}" '
  FILENAME == ARGV[1] { theirs[$1] = $2; next }
  FILENAME == ARGV[2] { base[$1] = $2; next }
  {
    path = $1; words = $2 + 0; seen[path] = 1
    if (path in base) {
      limit = base[path] + 0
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
        if (!(p in theirs))
          row("-", base[p], "BASELINE ADDED: not in " ref "'"'"'s baseline", p)
        else if (base[p] + 0 > theirs[p] + 0)
          row("-", base[p], "BASELINE RAISED from " theirs[p] " on " ref, p)
      }
    }
    printf "\n%d file(s) checked, %d breach(es).\n", checked, breaches
    exit (breaches > 0 ? 1 : 0)
  }
  function row(w, l, s, p) {
    if (w != "-") checked++
    if (s ~ /^(OVER|BASELINE)/) breaches++
    printf "%7s %7s  %-45s %s\n", w, l, s, p
  }
  BEGIN { printf "%7s %7s  %-45s %s\n", "words", "limit", "status", "file" }
' "${work}/theirs" "${work}/baseline" "${work}/current"
status=$?
set -e

if [ "${status}" -ne 0 ]; then
  echo
  echo "Cut the file back to its limit (CLAUDE.md, *Length*). Never raise a figure in ${BASELINE_NAME}."
fi
exit "${status}"
