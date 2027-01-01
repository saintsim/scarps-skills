#!/usr/bin/env bash
# Propose a pull request's lane and tier by rule, and optionally put them on it as labels.
#
#   bash lane-and-tier.sh [--apply <owner>/<repo> <pr>] <spec-lane> <spec-tier>
#
# <spec-lane> is the item spec's `lane` (logic|look|play) and <spec-tier> its `tier`
# (low|normal|high); pass `-` for either when there is no spec to give. Read by
# review-loop/SKILL.md (*Lane and tier*). The rules are the ones saintsim/scarps-skills#45's spec
# settled; the owner and the project's manager may change the labels afterwards, so this only
# ever proposes.
#
# The diff is the branch's own (`origin/<base>...HEAD`, from the merge-base), and the profile is
# read from the freshly fetched default branch's `.roadmap`, never the working tree, so a pull
# request cannot lower its own tier by editing the profile.
#
# Output: a first line `lane:<x> risk:<y>`, then one `reason: …` line per rule that decided
# something; with --apply, one `label: …` line per label action after that.
# Exit codes:
#   0  proposed (and, with --apply, every label write succeeded or was not needed)
#   2  usage error
#   3  proposed, but a label could not be read or written with --apply: see the `label:` lines
#   4  NO_BASE: no origin, no default branch resolved, or the fetch failed (nothing proposed)
set -uo pipefail

usage() { echo "usage: lane-and-tier.sh [--apply <owner>/<repo> <pr>] <spec-lane|-> <spec-tier|->" >&2; exit 2; }

apply_repo="" apply_pr=""
if [ "${1:-}" = "--apply" ]; then
  [ $# -eq 5 ] || usage
  apply_repo=$2 apply_pr=$3
  [[ $apply_pr =~ ^[0-9]+$ ]] || usage
  shift 3
fi
[ $# -eq 2 ] || usage
spec_lane=$1 spec_tier=$2
case "$spec_lane" in logic|look|play|-) ;; *) usage ;; esac
case "$spec_tier" in low|normal|high|-) ;; *) usage ;; esac

top=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "NO_BASE not inside a git checkout"; exit 4; }
cd "$top" || exit 4
base=$(git remote show origin 2>/dev/null | sed -n 's/.*HEAD branch: //p')
[ -n "$base" ] && [ "$base" != "(unknown)" ] || { echo "NO_BASE no default branch on origin"; exit 4; }
git fetch origin "$base" --quiet 2>/dev/null || { echo "NO_BASE fetch of origin/$base failed"; exit 4; }
mb=$(git merge-base "origin/$base" HEAD 2>/dev/null) || { echo "NO_BASE no merge-base with origin/$base"; exit 4; }

reasons=()
reason() { reasons+=("$1"); }

# Ranks make "raise, never lower" and "the highest list wins" one comparison each.
tier_rank() { case "$1" in low) echo 1 ;; normal) echo 2 ;; high) echo 3 ;; *) echo 0 ;; esac; }
lane_rank() { case "$1" in logic) echo 1 ;; look) echo 2 ;; play) echo 3 ;; *) echo 0 ;; esac; }

# --- The profile: YAML block lists under risky:, low: and normal:, read the way YAML would ------
risky=() low=() normal=() proves="" has_profile=0 unreadable=""
roadmap=$(git show "origin/$base:.roadmap" 2>/dev/null | tr -d '\r')
current=""
while IFS= read -r line; do
  # A list item belongs to the key above it, indented or not (YAML allows both).
  if [ -n "$current" ] && [[ $line =~ ^[[:space:]]*-([[:space:]]+(.*))?$ ]]; then
    item=$(sed -E "s/(^|[[:space:]]+)#.*\$//; s/[[:space:]]+\$//; s/^[\"']//; s/[\"']\$//" <<<"${BASH_REMATCH[2]}")
    [ -n "$item" ] || continue
    case "$current" in risky) risky+=("$item") ;; low) low+=("$item") ;; normal) normal+=("$item") ;; esac
    continue
  fi
  [[ $line =~ ^[[:space:]]*(#.*)?$ ]] && continue    # blank and comment lines keep a list open
  # Anything else indented under a profile key (a nested mapping, say) is never guessed at.
  if [ -n "$current" ] && [[ $line =~ ^[[:space:]] ]]; then
    unreadable="\`$current:\` holds something other than a list of globs"; continue
  fi
  # A key, bare or quoted, with or without a space before the colon — all the same key to YAML.
  if ! [[ $line =~ ^[\"\']?([A-Za-z_]+)[\"\']?[[:space:]]*:([[:space:]].*)?$ ]]; then
    [ -n "$current" ] && unreadable="\`$current:\` holds something other than a list of globs"
    current=""; continue
  fi
  current=""
  key=${BASH_REMATCH[1]} value=$(sed -E 's/^[[:space:]]+//' <<<"${BASH_REMATCH[2]}")
  lower=$(tr '[:upper:]' '[:lower:]' <<<"$key")
  case "$key" in
    risky|low|normal)
      has_profile=1
      if [[ $value =~ ^(#.*)?$ ]]; then current=$key
      else unreadable="\`$key:\` is not a block list"   # a flow list or a scalar: never guessed at
      fi ;;
    proves)
      proves=$(sed -E "s/(^|[[:space:]]+)#.*\$//; s/[[:space:]]+\$//; s/^[\"']//; s/[\"']\$//" <<<"$value") ;;
    *)
      # `Risky:` is a typo for a profile key, not another key: report it rather than ignore it.
      case "$lower" in risky|low|normal) has_profile=1 unreadable="key spelt \`$key:\`" ;; esac ;;
  esac
done <<<"$roadmap"

# A glob matches the whole path, and `*` crosses `/` — bash's own [[ == ]] matching.
matches_any() {
  local path=$1 glob; shift
  for glob in "$@"; do
    # shellcheck disable=SC2053  # the right-hand side is deliberately a pattern
    [[ $path == $glob ]] && return 0
  done
  return 1
}

is_test_file() {
  local path=$1 name=${1##*/}
  # A directory segment exactly test, tests, Tests, __tests__ or spec; a root-level file has none.
  if [ "$path" != "$name" ]; then
    case "/${path%/*}/" in */test/*|*/tests/*|*/Tests/*|*/__tests__/*|*/spec/*) return 0 ;; esac
  fi
  case "$name" in test_*|*_test.*|*.test.*|*_spec.*|*.spec.*|*Test.*|*Tests.*) return 0 ;; esac
  return 1
}

is_image_evidence() {
  local path=$1 lower ext
  lower=$(tr '[:upper:]' '[:lower:]' <<<"$path")
  ext=${lower##*.}
  case "$ext" in svg|png|jpg|jpeg|gif|webp) ;; *) return 1 ;; esac
  [[ $lower == docs/mockups/* ]] && return 0
  # A directory segment containing screenshot or snapshot; the file's own name does not count.
  [[ $lower == */* ]] || return 1
  [[ /${lower%/*}/ == */*screenshot*/* || /${lower%/*}/ == */*snapshot*/* ]] && return 0
  return 1
}

# --- The diff, from the merge-base ----------------------------------------------------------------
paths=() images=() edited_tests=()
# --numstat -z: "added<TAB>deleted<TAB>path\0", or for a rename "added<TAB>deleted<TAB>\0old\0new\0".
while IFS= read -r -d '' rec; do
  added=${rec%%$'\t'*}; rest=${rec#*$'\t'}; deleted=${rest%%$'\t'*}; path=${rest#*$'\t'}
  old=""
  if [ -z "$path" ]; then
    IFS= read -r -d '' old; IFS= read -r -d '' path
  fi
  paths+=("$path"); [ -n "$old" ] && paths+=("$old")
  # numstat prints `-` for a binary even when the rename changed nothing, so compare the blobs.
  if [ -n "$old" ] && [ "$(git rev-parse -q --verify "$mb:$old" 2>/dev/null)" = \
       "$(git rev-parse -q --verify "HEAD:$path" 2>/dev/null)" ]; then
    continue
  fi
  # A test file that existed at the merge-base and lost or changed a line.
  before=${old:-$path}
  if is_test_file "$before" && git cat-file -e "$mb:$before" 2>/dev/null &&
     { [ "$deleted" = "-" ] || [ "$deleted" -gt 0 ]; }; then
    edited_tests+=("$before")
  fi
  # Added or modified evidence, still present at the head.
  if is_image_evidence "$path" && git cat-file -e "HEAD:$path" 2>/dev/null; then
    images+=("$path")
  fi
done < <(git diff -M --numstat -z "$mb" HEAD)

# --- Lane: the spec's, and the diff may only raise logic to look ---------------------------------
if [ "$spec_lane" = "-" ]; then
  lane=logic
  reason "no spec: the lane comes from the diff alone, and is never play without one"
else
  lane=$spec_lane
  reason "the spec says lane $spec_lane"
fi
if [ "$lane" = "logic" ] && [ ${#images[@]} -gt 0 ]; then
  lane=look
  reason "raised to look: ${images[*]} changed"
fi

# --- Tier: high rules first, then the highest list matched, never below the spec's tier ---------
high=()
[ "$spec_tier" = "high" ] && high+=("the spec says tier high")
[ -n "$unreadable" ] && high+=("profile unreadable: $unreadable")
[ ${#edited_tests[@]} -gt 0 ] && high+=("an existing test file lost or changed lines: ${edited_tests[*]}")
best=0
for p in ${paths[@]+"${paths[@]}"}; do
  if [ ${#risky[@]} -gt 0 ] && matches_any "$p" "${risky[@]}"; then
    high+=("$p is on the risky list")
  elif [ $has_profile -eq 1 ] && [ -z "$unreadable" ]; then
    if [ ${#normal[@]} -gt 0 ] && matches_any "$p" "${normal[@]}"; then
      [ $best -lt 2 ] && best=2
    elif [ ${#low[@]} -gt 0 ] && matches_any "$p" "${low[@]}"; then
      [ $best -lt 1 ] && best=1
    else
      high+=("$p matches no profile list")
    fi
  fi
done

if [ ${#high[@]} -gt 0 ]; then
  tier=high
  for r in "${high[@]}"; do reason "high: $r"; done
elif [ $has_profile -eq 0 ]; then
  tier=normal
  reason "no profile: no risky, low or normal list in origin/$base:.roadmap"
else
  case $best in 2) tier=normal ;; 1) tier=low ;; *) tier=low ;; esac
  if [ ${#paths[@]} -eq 0 ]; then reason "no changed files"
  else reason "the changed paths match the profile's $tier list at most"
  fi
  if [ "$spec_tier" != "-" ] && [ "$(tier_rank "$spec_tier")" -gt "$(tier_rank "$tier")" ]; then
    tier=$spec_tier
    reason "raised to the spec's tier, $spec_tier"
  fi
fi
[ -n "$proves" ] && reason "the profile says proves: $proves"

echo "lane:$lane risk:$tier"
for r in "${reasons[@]}"; do echo "reason: $r"; done
[ -n "$apply_repo" ] || exit 0

# --- --apply: raise, never lower; an equal label is left alone; a higher one stays ------------------
status=0
colour() { case "$1" in risk:high) echo b60205 ;; risk:normal) echo fbca04 ;; risk:low) echo 0e8a16 ;; *) echo 5319e7 ;; esac; }

existing=$(gh api --paginate "repos/$apply_repo/issues/$apply_pr/labels" --jq '.[].name' 2>/dev/null) ||
  { echo "label: unreadable on $apply_repo#$apply_pr; add lane:$lane and risk:$tier by hand"; exit 3; }

propose() {   # family, proposed value, rank function
  local family=$1 value=$2 rankf=$3 want="$1:$2" have="" highest=0 name r
  while IFS= read -r name; do
    [[ $name == "$family:"* ]] || continue
    r=$($rankf "${name#"$family":}")
    if [ "$r" -eq 0 ]; then echo "label: left $name alone (not a $family value this script knows)"; continue; fi
    have="$have $name"; [ "$r" -gt "$highest" ] && highest=$r
  done <<<"$existing"
  local mine; mine=$($rankf "$value")
  if [ "$highest" -gt "$mine" ]; then
    echo "label: kept$have; proposed $want"; return
  fi
  if [[ " $have " == *" $want "* ]]; then
    # Already there; a lower label left by an earlier refused removal is still retried below.
    [ "$have" = " $want" ] && { echo "label: kept $want"; return; }
  else
    # The label has to exist before it can be added.
    if ! gh api "repos/$apply_repo/labels/$want" >/dev/null 2>&1; then
      gh api -X POST "repos/$apply_repo/labels" -f name="$want" -f color="$(colour "$want")" \
        -f description="proposed by /review-loop; the manager or the owner may change it" >/dev/null 2>&1 ||
        { echo "label: could not create $want; add it by hand"; status=3; return; }
    fi
    gh api -X POST "repos/$apply_repo/issues/$apply_pr/labels" -f "labels[]=$want" >/dev/null 2>&1 ||
      { echo "label: could not add $want; add it by hand"; status=3; return; }
    [ -z "$have" ] && { echo "label: added $want"; return; }
  fi
  for name in $have; do
    [ "$name" = "$want" ] && continue
    if gh api -X DELETE "repos/$apply_repo/issues/$apply_pr/labels/$name" >/dev/null 2>&1; then
      echo "label: raised $want over $name"
    else
      echo "label: raised $want, but could not remove $name; both are on the PR"; status=3
    fi
  done
}
propose lane "$lane" lane_rank
propose risk "$tier" tier_rank
exit $status
