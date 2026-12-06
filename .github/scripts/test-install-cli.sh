#!/usr/bin/env bash
# Check plugin/skills/xv-init/scripts/install-cli.sh against a published release.
# Run it from the root of the repository, with no xvoke on PATH and none in ~/.local/bin.
# It installs only into a new temporary directory, which it leaves behind. Needs go and network access.
#
# Usage: .github/scripts/test-install-cli.sh VERSION
#   VERSION   a released version without the leading "v", such as 0.0.3
set -euo pipefail

version="${1:?usage: test-install-cli.sh VERSION}"
script="$(pwd)/plugin/skills/xv-init/scripts/install-cli.sh"

fail() {
  echo "test-install-cli.sh: $*" >&2
  exit 1
}

# The cases without --dir would otherwise change an installation of the person who runs the test.
if command -v xvoke >/dev/null; then fail "xvoke is on PATH: $(command -v xvoke)"; fi

case "$(uname -s)" in
  MINGW* | MSYS*) exe=.exe ;;
  *) exe="" ;;
esac

work="$(mktemp -d "${TMPDIR:-/tmp}/xvoke-test.XXXXXX")"
echo "working in ${work}"

# expect STATUS COMMAND...: run the command, and check its exit status. The output is kept in ${out}.
expect() {
  local want="$1" got=0
  shift
  out="$("$@" 2>&1)" || got=$?
  printf '%s\n' "${out}"
  [ "${got}" -eq "${want}" ] || fail "exit status ${got}, want ${want}: $*"
}

check_version() {
  local got
  got="$("$1" version)"
  case "${got}" in
    *"\"$2\""*) ;;
    *) fail "$1 reports ${got}, want $2" ;;
  esac
}

# A command whose version differs: a build with no version, which reports "dev".
build_old() {
  mkdir -p "$1"
  go build -buildvcs=false -o "$1/xvoke${exe}" ./cmd/xvoke
}

echo "--- the version of the plugin is the one to install"
manifest_version="$(sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' plugin/.claude-plugin/plugin.json)"
build_old "${work}/manifest"
expect 3 bash "${script}" --dir "${work}/manifest"
case "${out}" in
  *"the version to install is ${manifest_version}."*) ;;
  *) fail "the output does not name the version ${manifest_version}" ;;
esac

export XVOKE_INSTALL_VERSION="${version}"

echo "--- a new installation"
expect 0 bash "${script}" --dir "${work}/new"
check_version "${work}/new/xvoke${exe}" "${version}"

echo "--- the same version is installed"
expect 0 bash "${script}" --dir "${work}/new"
case "${out}" in
  *"already installed"*) ;;
  *) fail "the script did not say that the version is already installed" ;;
esac
case "${out}" in
  *"is not on PATH"*) ;;
  *) fail "the script did not say that the directory is not on PATH" ;;
esac

echo "--- another version is installed"
build_old "${work}/old"
expect 3 bash "${script}" --dir "${work}/old"
check_version "${work}/old/xvoke${exe}" dev

echo "--- update"
expect 0 bash "${script}" --update --dir "${work}/old"
check_version "${work}/old/xvoke${exe}" "${version}"

echo "--- update the command that is on PATH"
build_old "${work}/path"
expect 0 env PATH="${work}/path:${PATH}" bash "${script}" --update
check_version "${work}/path/xvoke${exe}" "${version}"

echo "--- the default directory"
expect 0 env HOME="${work}/home" bash "${script}"
check_version "${work}/home/.local/bin/xvoke${exe}" "${version}"

echo "--- a version that is not released"
expect 1 env XVOKE_INSTALL_VERSION=0.0.0 bash "${script}" --dir "${work}/unreleased"

echo "--- a directory is in the way"
mkdir -p "${work}/blocked/xvoke${exe}"
expect 1 bash "${script}" --dir "${work}/blocked"

# Git Bash makes a copy instead of a link unless it is configured for links.
echo "--- the command is a symbolic link"
build_old "${work}/real"
mkdir -p "${work}/link"
ln -s "../real/xvoke${exe}" "${work}/link/xvoke${exe}"
if [ -L "${work}/link/xvoke${exe}" ]; then
  expect 3 bash "${script}" --dir "${work}/link"
  case "${out}" in
    *"is a symbolic link"*) ;;
    *) fail "the script did not say that the command is a symbolic link" ;;
  esac
  check_version "${work}/real/xvoke${exe}" dev
  expect 0 bash "${script}" --update --dir "${work}/link"
  [ -L "${work}/link/xvoke${exe}" ] || fail "the link is not kept"
  check_version "${work}/real/xvoke${exe}" "${version}"
else
  echo "skipped: no symbolic link here"
fi

echo "--- wrong usage"
expect 2 bash "${script}" --unknown

echo "OK"
