#!/usr/bin/env bash
# perform-leak-check.sh - list files on the host that changed since the marker.
# Before the test:   touch "$XDG_RUNTIME_DIR/before-test"
# Then run the launcher, use Firefox, close it, and run this script.
# Keep the desktop otherwise idle: everything listed was written during the test,
# by Firefox or by something else. Look through the list yourself.
# The marker is in RAM: restarting the computer (or logging out) deletes it.
marker="${XDG_RUNTIME_DIR:-/nonexistent}/before-test"
if [ ! -f "$marker" ]; then
  echo "No marker. It's deleted when the computer restarts or you log out."
  echo "Run this before the next test session:  touch \"\$XDG_RUNTIME_DIR/before-test\""
  echo "Or to check a session that already happened, date it back, e.g. to 14:05:"
  echo "  touch -d \"14:05\" \"\$XDG_RUNTIME_DIR/before-test\""
  exit 1
fi
[ -d "$XDG_RUNTIME_DIR/portable-firefox" ] && echo "!! RAM profile still present: $XDG_RUNTIME_DIR/portable-firefox"
find ~ /tmp /var/tmp -xdev -newer "$marker" -type f 2>/dev/null | grep -v "^$XDG_RUNTIME_DIR"
# Crash dumps: systemd-coredump (Fedora, Arch...), and Ubuntu's apport (both folders)
ls /var/lib/systemd/coredump/ /var/crash/ /var/lib/apport/coredump/ 2>/dev/null | grep -i firefox \
  && echo "!! Firefox crash dump found (see above)"
echo "leak check done"
