#!/usr/bin/env bash
# YearOS installer for macOS.
#
#   curl -fsSL https://github.com/WGLewis0721/Graymattertechllc-/releases/latest/download/install.sh | bash
#
# Non-interactive and safe to re-run. Downloads the release zip over HTTPS, checks its
# SHA-256, installs YearOS.app into /Applications (or ~/Applications when /Applications
# isn't writable), clears the download quarantine flag and opens the app.
#
# Options (pass after `bash -s --` when piping):
#   --version TAG     Release tag to install, e.g. yearos-v1.0.0 (default: the tag this script shipped with,
#                     or "latest" to look up the newest YearOS release)
#   --dir PATH        Install folder (default: /Applications if writable, else ~/Applications)
#   --no-launch       Don't open the app after installing
#   --uninstall       Remove the app (your data in ~/Library/Containers is kept)
#   --quiet           Only print errors and the final result line
#
# The last line printed is machine-readable for agents:
#   YEAROS_INSTALL_RESULT status=ok version=... path=...
#   YEAROS_INSTALL_RESULT status=error reason=...
set -euo pipefail

# Everything runs inside main(), so a piped `curl | bash` is read in full before anything executes.
main() {

  REPO="WGLewis0721/Graymattertechllc-"
  APP_NAME="YearOS"
  ASSET="YearOS-macOS.zip"
  # Replaced with the release tag when the release is built.
  DEFAULT_VERSION="__YEAROS_RELEASE_TAG__"

  version=""
  dir=""
  launch=1
  uninstall=0
  quiet=0

  log() { [ "$quiet" -eq 1 ] || printf '%s\n' "$*"; }
  fail() {
    printf 'YearOS install failed: %s\n' "$1" >&2
    printf 'YEAROS_INSTALL_RESULT status=error reason=%s\n' "$(printf '%s' "$1" | tr ' ' '_')"
    exit 1
  }

  while [ $# -gt 0 ]; do
    case "$1" in
      --version) [ $# -ge 2 ] || fail "--version needs a value"; version="$2"; shift 2 ;;
      --dir) [ $# -ge 2 ] || fail "--dir needs a value"; dir="$2"; shift 2 ;;
      --no-launch) launch=0; shift ;;
      --uninstall) uninstall=1; shift ;;
      --quiet) quiet=1; shift ;;
      -h|--help) printf "See the header of install.sh for options.\n"; exit 0 ;;
      *) fail "unknown option $1" ;;
    esac
  done

  [ "$(uname -s)" = "Darwin" ] || fail "YearOS runs on macOS only"
  os_major="$(sw_vers -productVersion | cut -d. -f1)"
  [ "${os_major:-0}" -ge 14 ] || fail "YearOS needs macOS 14 Sonoma or later (this Mac runs $(sw_vers -productVersion))"

  if [ -z "${dir}" ]; then
    if [ -w /Applications ]; then dir="/Applications"; else dir="$HOME/Applications"; fi
  fi
  target="${dir}/${APP_NAME}.app"

  quit_running_app() {
    if pgrep -x "${APP_NAME}" >/dev/null 2>&1; then
      log "Quitting the running copy of ${APP_NAME}..."
      osascript -e "tell application \"${APP_NAME}\" to quit" >/dev/null 2>&1 || true
      for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -x "${APP_NAME}" >/dev/null 2>&1 || break; sleep 1; done
      pkill -x "${APP_NAME}" >/dev/null 2>&1 || true
    fi
  }

  if [ "$uninstall" -eq 1 ]; then
    quit_running_app
    removed=0
    for candidate in "${target}" "/Applications/${APP_NAME}.app" "$HOME/Applications/${APP_NAME}.app"; do
      if [ -d "${candidate}" ]; then rm -rf "${candidate}"; removed=1; log "Removed ${candidate}"; fi
    done
    [ "$removed" -eq 1 ] || log "${APP_NAME} isn't installed."
    printf 'YEAROS_INSTALL_RESULT status=ok action=uninstall\n'
    exit 0
  fi

  # Resolve which release to install.
  if [ -z "${version}" ]; then
    case "$DEFAULT_VERSION" in
      __*) version="latest" ;;
      *) version="$DEFAULT_VERSION" ;;
    esac
  fi
  if [ "${version}" = "latest" ] && [ -z "${YEAROS_DOWNLOAD_BASE:-}" ]; then
    log "Looking up the newest ${APP_NAME} release..."
    version="$(curl -fsSL --proto '=https' --tlsv1.2 "https://api.github.com/repos/${REPO}/releases?per_page=30" \
      | grep -o '"tag_name": *"yearos-v[^"]*"' | head -n 1 | sed -E 's/.*"(yearos-v[^"]*)"/\1/')" || true
    [ -n "${version}" ] || fail "couldn't find a YearOS release on GitHub"
  fi

  base="https://github.com/${REPO}/releases/download/${version}"
  protocols="=https"
  if [ -n "${YEAROS_DOWNLOAD_BASE:-}" ]; then
    # For testing a build before it's published, or for a mirror: a folder URL holding the zip and checksum.
    base="${YEAROS_DOWNLOAD_BASE%/}"
    protocols="=https,file"
  fi
  work="$(mktemp -d "${TMPDIR:-/tmp}/yearos-install.XXXXXX")"
  trap 'rm -rf "${work}"' EXIT

  log "Downloading ${APP_NAME} ${version}..."
  curl -fSL --proto "${protocols}" --tlsv1.2 --retry 3 -o "${work}/${ASSET}" "${base}/${ASSET}" 2>/dev/null \
    || fail "download failed from ${base}/${ASSET}"
  curl -fsSL --proto "${protocols}" --tlsv1.2 --retry 3 -o "${work}/${ASSET}.sha256" "${base}/${ASSET}.sha256" \
    || fail "checksum download failed"

  expected="$(awk '{print $1}' "${work}/${ASSET}.sha256")"
  actual="$(shasum -a 256 "${work}/${ASSET}" | awk '{print $1}')"
  [ -n "${expected}" ] && [ "${expected}" = "${actual}" ] || fail "checksum mismatch (expected ${expected}, got ${actual})"
  log "Checksum verified."

  ditto -x -k "${work}/${ASSET}" "${work}/unzipped" || fail "couldn't unzip the download"
  [ -d "${work}/unzipped/${APP_NAME}.app" ] || fail "the download doesn't contain ${APP_NAME}.app"
  codesign --verify --deep --strict "${work}/unzipped/${APP_NAME}.app" >/dev/null 2>&1 || fail "the app's code signature didn't verify"

  mkdir -p "${dir}" || fail "can't create ${dir}"
  [ -w "${dir}" ] || fail "can't write to ${dir} (try --dir \"\$HOME/Applications\")"
  quit_running_app
  rm -rf "${target}"
  ditto "${work}/unzipped/${APP_NAME}.app" "${target}" || fail "couldn't copy the app into ${dir}"
  # The release isn't notarized; clear the quarantine flag so macOS opens it without the warning.
  xattr -dr com.apple.quarantine "${target}" 2>/dev/null || true
  # Register with Launch Services so Spotlight, Launchpad and the widget gallery find it.
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "${target}" >/dev/null 2>&1 || true

  installed_version="$(defaults read "${target}/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo "${version}")"
  log "Installed ${APP_NAME} ${installed_version} at ${target}"

  if [ "$launch" -eq 1 ]; then
    open "${target}" || log "Installed, but couldn't open it automatically. Open ${target} yourself."
  fi

  printf 'YEAROS_INSTALL_RESULT status=ok version=%s path=%s\n' "${installed_version}" "${target}"
}

main "$@"
