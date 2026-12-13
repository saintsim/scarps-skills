#!/usr/bin/env bash
# Package every skill in this repo as an individual ZIP for upload to
# claude.ai (Settings -> Features -> Skills). Skills uploaded and enabled there
# are loaded automatically by every Claude Code cloud session — web, the Claude
# mobile app, the desktop app, and `claude --cloud` — across all repos.
#
# claude.ai expects one ZIP per skill, containing a single top-level directory
# with a SKILL.md inside it.
#
# Beside the ZIPs it writes dist/fingerprints.tsv — one line per skill packaged:
# name, content hash, UTC time. check-cloud.sh falls back to it when there is no
# synced copy of the account's skills on this machine to compare against.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIST_DIR="${REPO_DIR}/dist"
FINGERPRINTS="${DIST_DIR}/fingerprints.tsv"

# shellcheck source=skill-hash.sh
. "${REPO_DIR}/skill-hash.sh"

command -v zip >/dev/null 2>&1 || { echo "error: zip is not installed" >&2; exit 1; }

rm -rf "${DIST_DIR}"
mkdir -p "${DIST_DIR}"
packaged_at="$(date -u +%Y-%m-%dT%H:%MZ)"
printf 'name\tsha256\tpackaged_at\n' > "${FINGERPRINTS}"

count=0
for skill_md in "${REPO_DIR}"/*/SKILL.md; do
  [ -e "${skill_md}" ] || continue
  skill_dir="$(dirname "${skill_md}")"
  name="$(basename "${skill_dir}")"

  # Zip from the repo root so the archive contains "<name>/SKILL.md", not a
  # bare SKILL.md or an absolute path.
  (cd "${REPO_DIR}" && zip -q -r "${DIST_DIR}/${name}.zip" "${name}" -x '*.DS_Store')
  # The hash is of the folder, not the ZIP: a ZIP carries timestamps, so two
  # packagings of identical files would never match.
  # Hashed into a variable first so a failed hash stops the run under set -e,
  # rather than vanishing inside printf's arguments as an empty fingerprint.
  hash="$(skill_hash "${skill_dir}")"
  printf '%s\t%s\t%s\n' "${name}" "${hash}" "${packaged_at}" >> "${FINGERPRINTS}"
  echo "packaged ${name}.zip"
  count=$((count + 1))
done

echo "Done. ${count} skill(s) packaged into ${DIST_DIR}"
echo "Fingerprints written to ${FINGERPRINTS}"
echo "Upload each ZIP at claude.ai -> Settings -> Features -> Skills."
echo "Then ./check-cloud.sh names any skill whose claude.ai copy is stale."
