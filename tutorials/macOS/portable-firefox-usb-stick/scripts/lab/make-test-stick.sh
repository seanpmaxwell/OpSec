#!/usr/bin/env bash
# make-test-stick.sh - build a fake USB stick (a 2 GB exFAT disk image) for the QEMU lab. macOS.
#
#   bash make-test-stick.sh FIREFOX_TARBALL AGE_TARBALL   create test-stick.cdr in the current folder
#   bash make-test-stick.sh --refresh                     copy the latest scripts onto it (VM shut down!)
#
# The image is built from the tutorial's scripts/ folder and fresh downloads, never from your
# real stick, so your real vault can't end up in the lab. The vault is created inside the VM
# by the launcher's first run, with a throwaway passphrase.
set -euo pipefail

SCRIPTS="$(cd "$(dirname "$0")/.." && pwd)"
IMG="test-stick.cdr"
VOL="TESTSTICK"
MNT="/Volumes/$VOL"
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[ "$(uname)" = Darwin ] || die "This script is for macOS (it uses hdiutil)."
[ -e "$MNT" ] && die "$MNT is already mounted. Eject it first."

detach() { hdiutil detach "$MNT" >/dev/null 2>&1 || hdiutil detach -force "$MNT" >/dev/null; }

case "${1:-}" in
  --refresh)
    [ -f "$IMG" ] || die "No $IMG in this folder."
    if pgrep -f "qemu-system.*$IMG" >/dev/null; then die "The VM is running. Shut it down first."; fi
    hdiutil attach -nobrowse "$IMG" >/dev/null
    trap detach EXIT
    bash "$SCRIPTS/setup-stick.sh" "$MNT"
    ;;
  ""|-h|--help)
    sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *)
    [ $# -eq 2 ] || die "Give the Firefox and age tarballs (see --help)."
    [ -e "$IMG" ] && die "$IMG already exists. Delete it to start over, or use --refresh."
    hdiutil create -size 2g -fs ExFAT -volname "$VOL" -layout MBRSPUD test-stick.dmg >/dev/null
    hdiutil attach -nobrowse test-stick.dmg >/dev/null
    trap detach EXIT
    bash "$SCRIPTS/setup-stick.sh" "$MNT" "$1" "$2"
    detach; trap - EXIT
    # QEMU can't read .dmg: convert to a raw image (macOS names it .cdr; it's just raw).
    hdiutil convert test-stick.dmg -format UDTO -o test-stick >/dev/null
    rm -f test-stick.dmg
    echo "Created $PWD/$IMG"
    ;;
esac
