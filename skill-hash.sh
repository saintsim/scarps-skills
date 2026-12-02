# Sourced, never run: one definition of "a skill's contents" for package.sh and check-cloud.sh,
# so a fingerprint written at package time and a hash taken at check time can only disagree when
# the files do.
#
# The hash covers every regular file's relative path and bytes, and nothing else — not mode, not
# mtime, not symlinks — because that is what survives the trip through a ZIP to claude.ai and back
# down into ~/.claude/skills/synced/. `.DS_Store` is left out, as package.sh leaves it out of the ZIP.

# sha256 of stdin, as bare hex. macOS ships `shasum`; most Linux ships `sha256sum`.
_sha256() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum | cut -d' ' -f1
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 | cut -d' ' -f1
  else
    echo "error: neither sha256sum nor shasum is installed" >&2
    return 1
  fi
}

# skill_hash <dir> — one sha256 for the whole folder. Paths are sorted in the C locale so the
# order, and the hash, are the same on a Mac and on Linux.
skill_hash() {
  local dir="$1" rel
  [ -d "${dir}" ] || { echo "error: ${dir} is not a directory" >&2; return 1; }
  (
    cd "${dir}" || exit 1
    find . -type f ! -name '.DS_Store' | LC_ALL=C sort | while IFS= read -r rel; do
      printf '%s  %s\n' "$(_sha256 < "${rel}")" "${rel#./}"
    done
  ) | _sha256
}
