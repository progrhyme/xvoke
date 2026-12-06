#!/usr/bin/env bash
# Install the xvoke command of the same version as the plugin, from the GitHub Release.
# The script asks nothing: when the installed version differs, it changes nothing without --update.
#
# Usage: install-cli.sh [--update] [--dir DIR]
#   --update    replace an installed xvoke whose version differs
#   --dir DIR   install into DIR, and look for an installed xvoke only there
#
# Without --dir, the script replaces the xvoke that "command -v" or ~/.local/bin has,
# and installs into ~/.local/bin when there is none.
# When that xvoke is a symbolic link, the script keeps the link, and replaces the file that it points to.
#
# Exit status:
#   0  xvoke of the version is installed, now or before
#   1  failure
#   2  wrong usage
#   3  the installed version differs, and --update is not given
#
# Needs curl or wget, sha256sum or shasum, and tar (on Windows, the tar.exe of Windows).
# Runs on bash 3.2, which macOS has.
#
# XVOKE_INSTALL_VERSION overrides the version to install. It is for testing only.
set -euo pipefail

releases="https://github.com/progrhyme/xvoke/releases/download"

die() {
  echo "install-cli.sh: $*" >&2
  exit 1
}

usage() {
  echo "usage: install-cli.sh [--update] [--dir DIR]" >&2
  exit 2
}

# Print the version that an xvoke command reports, or "unknown".
reported_version() {
  local out
  out="$("$1" version 2>/dev/null)" || out=""
  out="$(printf '%s\n' "${out}" | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
  echo "${out:-unknown}"
}

download() {
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL -o "$2" "$1"
  elif command -v wget >/dev/null 2>&1; then
    wget -q -O "$2" "$1"
  else
    die "curl or wget is required"
  fi || die "cannot download $1 (the release v${version} may not be published yet)"
}

# Print the file that a path points to, following symbolic links. readlink -f is not on every macOS.
follow_links() {
  local path="$1" link count=0
  while [ -L "${path}" ]; do
    [ "${count}" -lt 40 ] || die "too many levels of symbolic links: $1"
    link="$(readlink "${path}")"
    case "${link}" in
      /*) path="${link}" ;;
      *) path="$(dirname "${path}")/${link}" ;;
    esac
    count=$((count + 1))
  done
  echo "${path}"
}

# Say so when the directory is not on PATH.
check_path() {
  case ":${PATH}:" in
    *":$1:"* | *":$1/:"*) ;;
    *) echo "$1 is not on PATH. Add it to PATH to run xvoke by name." ;;
  esac
}

update=0
dir=""
while [ $# -gt 0 ]; do
  case "$1" in
    --update) update=1 ;;
    --dir)
      if [ $# -lt 2 ] || [ -z "$2" ]; then usage; fi
      dir="$2"
      shift
      ;;
    *) usage ;;
  esac
  shift
done

# The platform.
exe=""
case "$(uname -s)" in
  Linux) os=linux ;;
  Darwin) os=darwin ;;
  MINGW* | MSYS*)
    os=windows
    exe=.exe
    ;;
  *) die "unsupported OS: $(uname -s)" ;;
esac
case "$(uname -m)" in
  x86_64) arch=amd64 ;;
  arm64 | aarch64) arch=arm64 ;;
  *) die "unsupported architecture: $(uname -m)" ;;
esac
case "${os}_${arch}" in
  linux_amd64 | darwin_amd64 | darwin_arm64 | windows_amd64) ;;
  *) die "no build of xvoke is released for ${os}/${arch}" ;;
esac

# The version to install.
version="${XVOKE_INSTALL_VERSION:-}"
if [ -z "${version}" ]; then
  manifest="$(dirname "$0")/../../../.claude-plugin/plugin.json"
  [ -f "${manifest}" ] || die "the plugin manifest is not found: ${manifest}"
  version="$(sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "${manifest}")"
  [ -n "${version}" ] || die "the plugin manifest has no version: ${manifest}"
fi

# The installed command, if any.
if [ -z "${dir}" ]; then
  found="$(command -v xvoke || true)"
  if [ -n "${found}" ]; then
    dir="$(dirname "${found}")"
  else
    dir="${HOME}/.local/bin"
  fi
fi
target="${dir}/xvoke${exe}"
# The file to write, which differs from the target when the target is a symbolic link.
dest="$(follow_links "${target}")"
[ ! -d "${dest}" ] || die "${dest} is a directory"

# A symbolic link counts as installed even when it points to nothing, so that nothing changes without --update.
if [ -f "${target}" ] || [ -L "${target}" ]; then
  current="$(reported_version "${target}")"
  if [ "${current}" = "${version}" ]; then
    echo "xvoke ${version} is already installed: ${target}"
    check_path "${dir}"
    exit 0
  fi
  if [ "${update}" -eq 0 ]; then
    echo "xvoke ${current} is installed at ${target}, but the version to install is ${version}."
    if [ -L "${target}" ]; then
      echo "${target} is a symbolic link. --update keeps the link, and replaces the file ${dest}."
    fi
    echo "Nothing is changed. Run with --update to replace it."
    exit 3
  fi
fi

# Fail before downloading when the destination is not usable.
mkdir -p "${dir}" || die "cannot create the directory: ${dir}"
dest_dir="$(dirname "${dest}")"
mkdir -p "${dest_dir}" || die "cannot create the directory: ${dest_dir}"
[ -w "${dest_dir}" ] || die "no permission to write to ${dest_dir}"

package="xvoke_${version}_${os}_${arch}"
if [ "${os}" = windows ]; then
  archive="${package}.zip"
else
  archive="${package}.tar.gz"
fi
checksums="xvoke_${version}_checksums.txt"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/xvoke-install.XXXXXX")"
staged=""
# Remove only the files that this script knows, without a recursive removal.
cleanup() {
  if [ -n "${staged}" ]; then rm -f "${staged}"; fi
  rm -f "${tmp}/${archive}" "${tmp}/${checksums}" "${tmp}/${package}/xvoke${exe}" "${tmp}/${package}/LICENSE"
  rmdir "${tmp}/${package}" "${tmp}" 2>/dev/null || true
}
trap cleanup EXIT

download "${releases}/v${version}/${archive}" "${tmp}/${archive}"
download "${releases}/v${version}/${checksums}" "${tmp}/${checksums}"

# The work on the downloaded files uses relative names, which every tool accepts.
(
  cd "${tmp}"

  expected="$(tr -d '\r' <"${checksums}" | awk -v name="${archive}" '$2 == name || $2 == "*" name { print $1 }')"
  [ -n "${expected}" ] || die "${checksums} has no checksum of ${archive}"
  if command -v sha256sum >/dev/null 2>&1; then
    actual="$(sha256sum "${archive}" | awk '{ print $1 }')"
  elif command -v shasum >/dev/null 2>&1; then
    actual="$(shasum -a 256 "${archive}" | awk '{ print $1 }')"
  else
    die "sha256sum or shasum is required"
  fi
  [ "${actual}" = "${expected}" ] || die "the checksum of ${archive} does not match"

  if [ "${os}" = windows ]; then
    # GNU tar of Git Bash cannot extract a .zip, and the tar.exe of Windows can.
    "$(cygpath -u "${SYSTEMROOT}")/System32/tar.exe" -xf "${archive}" || die "cannot extract ${archive}"
  else
    tar -xzf "${archive}" || die "cannot extract ${archive}"
  fi
)

# Replace by renaming, so that the command is never left half written.
staged="${dest_dir}/.xvoke.$$${exe}"
cp "${tmp}/${package}/xvoke${exe}" "${staged}"
chmod 755 "${staged}"
# Check before replacing, so that a command that does not work leaves the installed one as it is.
reported="$(reported_version "${staged}")"
[ "${reported}" = "${version}" ] || die "the downloaded command reports the version ${reported}, want ${version}"
mv -f "${staged}" "${dest}"
staged=""
echo "Installed xvoke ${version}: ${dest}"
if [ -L "${target}" ]; then
  echo "${target} is a symbolic link to it, and is kept."
fi
check_path "$(CDPATH="" cd "${dir}" && pwd)"
