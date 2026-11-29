#!/usr/bin/env bash
# Print the description of a release pull request, as docs/develop/release.md defines it.
# The description has the sections "What", "Pull requests in this release", and "Next".
# The pull requests are the ones merged into main since the previous tag, found from the merge commits.
# The script only reads: it does not change the repository, and it calls no API that writes.
#
# Usage: scripts/release-pr-body.sh VERSION [PREV]
#   VERSION   the version to release, without the leading "v", such as 0.0.4
#   PREV      the previous tag, such as v0.0.3 (default: the latest tag reachable from main)
#
# Needs git, and gh (with the credentials of the person who runs the script) for the titles.
set -euo pipefail

if [ $# -lt 1 ] || [ $# -gt 2 ]; then
  echo "usage: release-pr-body.sh VERSION [PREV]" >&2
  exit 1
fi
version="$1"
if ! [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "release-pr-body.sh: VERSION must be like 0.0.4, without the leading v: ${version}" >&2
  exit 1
fi

prev="${2-}"
if [ -z "${prev}" ]; then
  prev="$(git describe --tags --abbrev=0 main 2>/dev/null)" || {
    echo "release-pr-body.sh: no tag is reachable from main; give PREV" >&2
    exit 1
  }
fi
if ! git rev-parse --verify --quiet "${prev}^{commit}" >/dev/null; then
  echo "release-pr-body.sh: PREV does not exist: ${prev}" >&2
  exit 1
fi

numbers="$(
  git log "${prev}..main" --merges --reverse --format=%s |
    sed -n 's/^Merge pull request #\([0-9][0-9]*\) from .*/\1/p'
)"

cat <<EOF
## What

- Set the version in \`plugin/.claude-plugin/plugin.json\` to ${version}.
- Move the entries under \`[Unreleased]\` in \`CHANGELOG.md\` to \`[${version}]\`, and update the comparison links.

## Pull requests in this release

The pull requests merged since ${prev}:

EOF

if [ -z "${numbers}" ]; then
  echo "(none)"
else
  for number in ${numbers}; do
    title="$(gh pr view "${number}" --json title --jq .title)"
    echo "- #${number} ${title}"
  done
fi

cat <<EOF

## Next

After this pull request is merged, tag the merge commit as \`v${version}\`. The release workflow builds the binaries and creates the GitHub Release.
EOF
