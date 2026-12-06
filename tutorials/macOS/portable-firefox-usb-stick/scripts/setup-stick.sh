#!/usr/bin/env bash
# setup-stick.sh - prepare a portable-Firefox USB stick from a Mac.
#
#   bash setup-stick.sh [--homepage URL] /Volumes/MYSTICK FIREFOX_TARBALL AGE_TARBALL
#   bash setup-stick.sh /Volumes/MYSTICK        update the scripts on a stick that's already set up
#
# FIREFOX_TARBALL: Firefox for Linux 64-bit from mozilla.org (firefox-*.tar.xz)
# AGE_TARBALL:     age-*-linux-amd64.tar.gz from github.com/FiloSottile/age/releases
# Both are the LINUX builds: they run on the computers you plug the stick into, not on the Mac.
#
# Creates linux/ on the stick with Firefox, age and the scripts. It never touches vault/:
# the vault is created the first time you run the launcher on a Linux computer.
# Safe to run again: Firefox and age are skipped if present, and an edited user.js is kept.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
HOMEPAGE=""
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
usage() { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --homepage) [ $# -ge 2 ] || die "--homepage needs a URL"; HOMEPAGE="$2"; shift 2 ;;
    -h|--help)  usage 0 ;;
    -*)         die "Unknown option: $1" ;;
    *)          break ;;
  esac
done
[ $# -eq 1 ] || [ $# -eq 3 ] || usage 1
case "$HOMEPAGE" in
  "") ;;
  *'"'*|*'\'*|*'|'*) die "The start page URL can't contain quotes, backslashes or |." ;;
  http://*|https://*) ;;
  *) die "The start page must start with https:// (or http://)." ;;
esac

STICK="${1%/}"
DEST="$STICK/linux"
FF_TAR="${2:-}"
AGE_TAR="${3:-}"

[ -d "$STICK" ] || die "$STICK not found. Is the stick plugged in? (ls /Volumes)"
[ -w "$STICK" ] || die "$STICK is not writable."
case "$STICK" in /|/System*|"$HOME"|/Users) die "$STICK doesn't look like a USB stick." ;; esac
for f in start-firefox.sh perform-leak-check.sh user.js README-stick.md; do
  [ -f "$HERE/$f" ] || die "Missing $HERE/$f (run this from the tutorial's scripts/ folder)"
done

if command -v diskutil >/dev/null; then
  fs="$(diskutil info "$STICK" 2>/dev/null | awk -F: '/File System Personality/ {gsub(/^ +/,"",$2); print $2}' || true)"
  case "$fs" in
    *ExFAT*|*exfat*|"") ;;
    *) echo "Warning: $STICK is formatted as '$fs', not exFAT. Linux computers may not be able to write to it." ;;
  esac
fi

mkdir -p "$DEST/bin" "$DEST/Downloads"

# ---------- Firefox ----------
if [ -f "$DEST/firefox/firefox" ]; then
  echo "Firefox: already on the stick (it updates itself; delete linux/firefox to reinstall)."
else
  [ -n "$FF_TAR" ] || die "No Firefox on the stick yet: give the Firefox tarball."
  [ -f "$FF_TAR" ] || die "$FF_TAR not found."
  case "$(basename "$FF_TAR")" in
    firefox-*.tar*) ;;
    *.dmg) die "That's the Mac version. Download 'Linux 64-bit' from mozilla.org/firefox/all/" ;;
    *) die "$FF_TAR doesn't look like Firefox's Linux tarball (firefox-*.tar.xz)." ;;
  esac
  echo "Firefox: unpacking (a minute or two on a slow stick)..."
  tar -xf "$FF_TAR" -C "$DEST"
  [ -f "$DEST/firefox/firefox" ] || die "Unpacked, but linux/firefox/firefox is missing. Wrong file?"
fi

# ---------- age ----------
if [ -f "$DEST/bin/age" ] && [ -f "$DEST/bin/age-keygen" ]; then
  echo "age: already on the stick."
else
  [ -n "$AGE_TAR" ] || die "No age on the stick yet: give the age tarball."
  [ -f "$AGE_TAR" ] || die "$AGE_TAR not found."
  case "$(basename "$AGE_TAR")" in
    *linux-amd64*) ;;
    *darwin*) die "That's the Mac build of age. You need age-*-linux-amd64.tar.gz." ;;
    *) die "$AGE_TAR doesn't look like age-*-linux-amd64.tar.gz." ;;
  esac
  tmp="$(mktemp -d)"
  tar -xzf "$AGE_TAR" -C "$tmp"
  for b in age age-keygen; do
    [ -f "$tmp/age/$b" ] || die "$b not found inside $AGE_TAR."
    if command -v file >/dev/null; then
      file "$tmp/age/$b" | grep -q 'ELF 64-bit.*x86-64' || die "$b is not a Linux x86-64 program."
    fi
    cp "$tmp/age/$b" "$DEST/bin/$b"
  done
  rm -rf "$tmp"
  echo "age: copied to linux/bin/."
fi

# ---------- Scripts ----------
cp "$HERE/start-firefox.sh" "$HERE/perform-leak-check.sh" "$DEST/"
# exFAT ignores case: remove an old Readme.md so the new file gets the right name.
for old in "$DEST"/[Rr][Ee][Aa][Dd][Mm][Ee].[Mm][Dd]; do
  if [ -e "$old" ]; then rm -f "$old"; fi
done
cp "$HERE/README-stick.md" "$DEST/README.md"

# user.js: keep the user's edited copy if there is one.
newjs="$(mktemp)"
cp "$HERE/user.js" "$newjs"
if [ -n "$HOMEPAGE" ]; then
  esc="$(printf '%s' "$HOMEPAGE" | sed 's/&/\\&/g')"
  sed "s|^user_pref(\"browser.startup.homepage\", \".*\");|user_pref(\"browser.startup.homepage\", \"$esc\");|" \
    "$newjs" > "$newjs.2" && mv "$newjs.2" "$newjs"
fi
nohome() { grep -v '^user_pref("browser.startup.homepage"' "$1" || true; }
if [ ! -f "$DEST/user.js" ]; then
  cp "$newjs" "$DEST/user.js"
  echo "user.js: installed."
elif [ "$(nohome "$newjs")" = "$(nohome "$DEST/user.js")" ]; then
  # Same settings apart from the start page: keep the stick's start page unless --homepage was given.
  if [ -n "$HOMEPAGE" ]; then cp "$newjs" "$DEST/user.js"; fi
  rm -f "$DEST/user.js.new"
  echo "user.js: up to date."
else
  cp "$newjs" "$DEST/user.js.new"
  echo "user.js: you have an edited copy, so it was kept. The latest version is in user.js.new."
fi
rm -f "$newjs"

# ---------- Clean up macOS's hidden files (._*) ----------
if command -v dot_clean >/dev/null; then dot_clean -m "$STICK" 2>/dev/null || true; fi

homepage_now="$(sed -n 's/^user_pref("browser.startup.homepage", "\(.*\)");/\1/p' "$DEST/user.js")"
cat <<EOF

Done. The stick is ready.
  Start page:        $homepage_now   (change it in linux/user.js)
  Password manager:  off - logins are kept through cookies.
                     To use it, set signon.rememberSignons to true in linux/user.js.

Next: eject the stick, plug it into a Linux computer, open its linux/ folder in the
file manager, choose "Open Terminal Here", and run:   bash start-firefox.sh
The first run asks you to choose a passphrase and creates the vault.
EOF
