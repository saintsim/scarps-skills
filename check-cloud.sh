#!/usr/bin/env bash
# Name the skills whose claude.ai copy is stale — the ZIPs that need re-uploading.
#
# What claude.ai actually has is read from ~/.claude/skills/synced/ (under $CLAUDE_CONFIG_DIR
# instead of ~/.claude when that is set), where Claude Code, signed in with the same claude.ai
# account, downloads the account's skills. Each repo skill is hashed and compared with its synced
# counterpart:
#   needs re-upload  — a synced copy exists and its contents differ
#   cannot tell      — no synced copy: turned off on claude.ai, or never uploaded. Never reported
#                      as needing re-upload on that evidence alone.
#   up to date       — the contents match
#
# With no synced folder on this machine, it falls back to dist/fingerprints.tsv, which package.sh
# writes, and compares against what was last packaged instead. That is weaker evidence: it knows
# what was zipped, not what was uploaded.
#
# It uploads nothing — Claude Code only ever downloads synced skills, so the upload stays manual.
# Local copies are not its business either: install.sh and /setup own the symlinks.
#
# Usage: ./check-cloud.sh [--synced DIR | --fingerprints]
#   --synced DIR     compare against this folder instead of the default synced location; unlike
#                    the default, a DIR with no synced skills in it is an error, not a fallback
#   --fingerprints   skip the synced folder and compare against dist/fingerprints.tsv
# Exit: 0 nothing needs re-uploading, 1 something does, 2 the check could not run.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FINGERPRINTS="${REPO_DIR}/dist/fingerprints.tsv"
SYNCED_ROOT="${CLAUDE_CONFIG_DIR:-${HOME}/.claude}/skills/synced"
mode=synced
explicit_synced=no

# shellcheck source=skill-hash.sh
. "${REPO_DIR}/skill-hash.sh"

die() { echo "error: $*" >&2; exit 2; }

while [ $# -gt 0 ]; do
  case "$1" in
    --synced) [ $# -ge 2 ] || die "--synced needs a directory"; SYNCED_ROOT="$2"; explicit_synced=yes; shift 2 ;;
    --fingerprints) mode=fingerprints; shift ;;
    -h|--help) sed -n '2,/^set -euo/{/^set -euo/d;s/^# \{0,1\}//;p;}' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) die "unknown argument: $1 (try --help)" ;;
  esac
done

# The synced folder, as observed once — 2026-12-02, Claude Code 2.1.334, a claude.ai cloud
# session; not yet on a Mac:
#   synced/.bucket-<uuid>_<uuid>          an empty file
#   synced/<uuid>_<uuid>/manifest.json
#   synced/<uuid>_<uuid>/<skill>/SKILL.md
# That the folder is one per account, and that the marker names the one in use, are inferences
# from that single sample. So a folder is accepted as the account folder when it holds
# manifest.json or skills directly (which lets --synced name either level); otherwise the marked
# folder, else the only subfolder holding a manifest.json. Returns 1 when there is nothing synced,
# 2 when it is ambiguous — the caller runs it in a subshell, so an exit here would only end that.
resolve_bucket() {
  local root="$1" marker name candidates=() d
  [ -d "${root}" ] || return 1
  if [ -f "${root}/manifest.json" ] || ls "${root}"/*/SKILL.md >/dev/null 2>&1; then
    echo "${root}"; return 0
  fi
  for marker in "${root}"/.bucket-*; do
    [ -e "${marker}" ] || continue
    name="${marker##*/.bucket-}"
    [ -d "${root}/${name}" ] && candidates+=("${root}/${name}")
  done
  if [ ${#candidates[@]} -eq 0 ]; then
    for d in "${root}"/*/; do
      [ -f "${d}manifest.json" ] && candidates+=("${d%/}")
    done
  fi
  case ${#candidates[@]} in
    0) return 1 ;;
    1) echo "${candidates[0]}" ;;
    # Several accounts and nothing saying which is in use: guessing would compare against the
    # wrong account's skills, so stop and let the owner name it.
    *) { echo "error: more than one synced account folder in ${root}, and nothing says which is in use:"
         printf '  %s\n' "${candidates[@]}"
         echo "Name one with --synced <dir>."; } >&2
       return 2 ;;
  esac
}

# manifest.json's lastUpdated (ms since the epoch), read as when Claude Code last refreshed the
# synced copies — an inference: on 2026-12-02 it matched the folder's mtime to the minute. A
# re-upload only shows here once Claude Code has synced again, so the date matters.
manifest_date() {
  local ms secs
  ms="$(grep -o '"lastUpdated"[[:space:]]*:[[:space:]]*[0-9]*' "$1/manifest.json" 2>/dev/null | grep -o '[0-9]*$' || true)"
  [ -n "${ms}" ] || { echo "unknown"; return; }
  secs=$((ms / 1000))
  # BSD date first: GNU date reads -r as a file and fails, so the fallback is reached.
  date -u -r "${secs}" +%Y-%m-%dT%H:%MZ 2>/dev/null \
    || date -u -d "@${secs}" +%Y-%m-%dT%H:%MZ 2>/dev/null \
    || echo "${ms} ms since the epoch"
}

stale=() unknown=() current=()

if [ "${mode}" = synced ]; then
  status=0
  bucket="$(resolve_bucket "${SYNCED_ROOT}")" || status=$?
  [ "${status}" -ne 2 ] || exit 2
  if [ "${status}" -ne 0 ] && [ "${explicit_synced}" = yes ]; then
    die "no synced skills in ${SYNCED_ROOT} — check the path, or drop --synced to use the default"
  fi
  if [ "${status}" -eq 0 ]; then
    echo "Comparing against the synced copies in ${bucket}"
    echo "(Claude Code last synced them $(manifest_date "${bucket}"); a re-upload shows here only after it syncs again.)"
  else
    echo "No synced copy of the account's skills in ${SYNCED_ROOT}"
    echo "(sync off, or Claude Code never signed in here) — falling back to the package fingerprints."
    mode=fingerprints
  fi
fi

if [ "${mode}" = fingerprints ]; then
  [ -f "${FINGERPRINTS}" ] || die "no ${FINGERPRINTS} either — run ./package.sh, upload the ZIPs, then check again"
  echo "Comparing against the fingerprints in ${FINGERPRINTS}"
  echo "(what was last packaged — this cannot see whether it was uploaded.)"
fi
echo

for skill_md in "${REPO_DIR}"/*/SKILL.md; do
  [ -e "${skill_md}" ] || continue
  skill_dir="$(dirname "${skill_md}")"
  name="$(basename "${skill_dir}")"
  here="$(skill_hash "${skill_dir}")" || die "could not hash ${skill_dir}"

  if [ "${mode}" = synced ]; then
    if [ -d "${bucket}/${name}" ]; then
      there="$(skill_hash "${bucket}/${name}")" || die "could not hash ${bucket}/${name}"
      note=""
    else
      unknown+=("${name}"); continue
    fi
  else
    line="$(awk -F'\t' -v n="${name}" 'NR > 1 && $1 == n { print $2 "\t" $3; exit }' "${FINGERPRINTS}")"
    if [ -z "${line}" ]; then unknown+=("${name}"); continue; fi
    IFS="$(printf '\t')" read -r there packaged_at <<EOF_LINE
${line}
EOF_LINE
    note=" (packaged ${packaged_at})"
  fi

  if [ "${here}" = "${there}" ]; then
    current+=("${name}")
  else
    stale+=("${name}${note}")
  fi
done

report() {
  local title="$1"; shift
  echo "${title} ($#):"
  if [ $# -eq 0 ]; then echo "  none"; else printf '  %s\n' "$@"; fi
}

if [ "${mode}" = synced ]; then
  unknown_title="Cannot tell — no synced copy (turned off on claude.ai, or never uploaded)"
else
  unknown_title="Cannot tell — never packaged"
fi

report "Needs re-upload" ${stale[@]+"${stale[@]}"}
report "${unknown_title}" ${unknown[@]+"${unknown[@]}"}
report "Up to date" ${current[@]+"${current[@]}"}

if [ ${#stale[@]} -gt 0 ]; then
  echo
  echo "Run ./package.sh and upload those ZIPs at claude.ai -> Settings -> Features -> Skills."
  exit 1
fi
