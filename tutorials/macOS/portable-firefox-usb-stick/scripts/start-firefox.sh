#!/usr/bin/env bash
# start-firefox.sh - portable Firefox with an encrypted profile (Linux)
# Unlocks the profile into RAM, runs Firefox, re-encrypts to the stick and wipes RAM on close.
set -uo pipefail
umask 077
ulimit -c 0   # no crash dumps: they would copy cookies/sessions from RAM to the host's disk

# ---------- Paths (everything is relative to this script's folder) ----------
STICK="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
AGE="$STICK/bin/age"
FIREFOX="$STICK/firefox/firefox"
USERJS="$STICK/user.js"
DOWNLOADS="$STICK/Downloads"
VAULT="$STICK/vault"
KEY="$VAULT/key.age"
RECIPIENTS="$VAULT/recipient.txt"
SNAP="$VAULT/profile.tar.age"
INUSE="$VAULT/.in-use"
WORK="${XDG_RUNTIME_DIR:-/nonexistent}/portable-firefox"
PROFILE="$WORK/profile"

say() { printf '\n>> %s\n' "$*"; }
die() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

firefox_running() {
  command -v pgrep >/dev/null && pgrep -u "$(id -u)" -f -- "$PROFILE" >/dev/null
}

wipe_ram() { rm -rf "$WORK"; }

clean_thumbnails() {
  # Opening a download (or browsing Downloads/ in the file manager) makes the desktop's
  # thumbnail service save a small copy of the file, plus its path, in the host's cache.
  # Delete every thumbnail that points to a file on this stick. Thumbnail files record
  # the original as a file:// URI; spaces are encoded as %20 (other unusual characters
  # in the stick's path would be encoded too and not matched).
  local dir="${XDG_CACHE_HOME:-$HOME/.cache}/thumbnails" uri="file://${STICK// /%20}/" n=0 f
  [ -d "$dir" ] || return 0
  while IFS= read -r -d '' f; do
    rm -f -- "$f" && n=$((n + 1))
  done < <(find "$dir" -type f -name '*.png' -exec grep -laF --null -- "$uri" {} + 2>/dev/null)
  [ "$n" -gt 0 ] && echo "Removed $n thumbnail(s) of stick files from this computer's cache."
  return 0
}

save_profile() {
  # Encrypt the RAM profile to the stick. Uses the public key only: no passphrase needed.
  [ -d "$VAULT" ]   || { echo "Stick not found at $STICK."; return 1; }
  [ -d "$PROFILE" ] || { echo "No profile in RAM to save."; return 1; }
  local new="$SNAP.new"
  tar -C "$WORK" -c \
      --exclude='profile/lock' --exclude='profile/.parentlock' \
      --exclude='profile/cache2' --exclude='profile/startupCache' \
      --exclude='profile/crashes' --exclude='profile/minidumps' \
      --exclude='profile/saved-telemetry-pings' --exclude='profile/datareporting' \
      profile | "$AGE" -R "$RECIPIENTS" -o "$new" || { rm -f "$new"; return 1; }
  [ -s "$new" ] || { rm -f "$new"; return 1; }
  sync "$new"
  [ -f "$SNAP" ] && mv -f "$SNAP" "$SNAP.bak"
  mv -f "$new" "$SNAP" && sync && rm -f "$INUSE" && sync
}

# ---------- 1. Checks ----------
[ -n "${XDG_RUNTIME_DIR:-}" ] && [ -d "$XDG_RUNTIME_DIR" ] && [ -w "$XDG_RUNTIME_DIR" ] \
  || die "No private RAM folder (XDG_RUNTIME_DIR). Log in to a normal desktop session."
[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] \
  || die "No graphical desktop found. Run this from a terminal on the desktop."
for f in "$AGE" "$FIREFOX" "$KEY" "$RECIPIENTS" "$USERJS"; do
  [ -e "$f" ] || die "Missing: $f"
done
"$AGE" --version >/dev/null 2>&1 \
  || die "Cannot run programs from the stick (mounted 'noexec'?). See README."
command -v pgrep >/dev/null \
  || echo "Note: 'pgrep' not found - can't detect Firefox restarting itself after an update."
# Swap on disk can receive pieces of the RAM profile if memory runs low. zram is RAM, so it's fine.
diskswap="$(awk 'NR>1 && $1 !~ /^\/dev\/zram/ {print $1}' /proc/swaps 2>/dev/null)"
if [ -n "$diskswap" ]; then
  echo "Warning: this computer has swap on disk ($(echo $diskswap)). If it runs low on RAM,"
  echo "         parts of your profile could be written there. Fine if that swap is encrypted."
  echo "         Don't hibernate this computer while Firefox is open."
fi

# ---------- 2. Leftovers from a session that didn't close cleanly ----------
if [ -d "$WORK" ]; then
  oldpid="$(cat "$WORK/launcher.pid" 2>/dev/null || true)"
  if { [ -n "$oldpid" ] && kill -0 "$oldpid" 2>/dev/null; } || firefox_running; then
    die "The portable Firefox is already running. Close it first."
  fi
  echo "An unsaved profile from an earlier session is still in RAM on this computer."
  read -rp "[s]ave it to the stick, [d]iscard it, or [q]uit? " ans
  case "$ans" in
    s|S) save_profile && echo "Saved." || die "Save failed. Nothing deleted; fix the problem and run again." ;;
    d|D) echo "Discarded." ;;
    *)   exit 0 ;;
  esac
  wipe_ram
elif [ -f "$INUSE" ]; then
  echo "Note: the last session ($(cat "$INUSE")) did not save when it ended."
  echo "      Using the last saved profile; changes from that session are lost."
fi

# ---------- 3. Unlock the profile into RAM ----------
mkdir -p "$WORK" || die "Cannot create $WORK"
echo $$ > "$WORK/launcher.pid"
if [ -f "$SNAP" ]; then
  ok=
  for try in 1 2 3; do
    say "Unlocking profile - enter your passphrase:"
    if "$AGE" -d -i "$KEY" "$SNAP" | tar -x -C "$WORK"; then ok=1; break; fi
    rm -rf "$PROFILE"
    echo "Unlock failed (wrong passphrase, or the file is damaged)."
  done
  [ -n "$ok" ] || { wipe_ram; die "Could not unlock. If the passphrase is right, see README: restore profile.tar.age.bak."; }
else
  say "No saved profile yet - creating a new one. Log in, then close Firefox to save."
  mkdir -p "$PROFILE"
fi
echo "$(uname -n), started $(date '+%Y-%m-%d %H:%M')" > "$INUSE"

# ---------- 4. Settings and private folders, then run Firefox ----------
mkdir -p "$WORK"/{home,cache,config,data,state,tmp} "$DOWNLOADS"
cp "$USERJS" "$PROFILE/user.js"
printf 'user_pref("browser.download.dir", "%s");\n' "$DOWNLOADS" >> "$PROFILE/user.js"

trap 'echo " (Ctrl+C: Firefox is closing; the profile will still be saved)"' INT
trap '' HUP   # closing this terminal shouldn't stop the save
say "Starting Firefox. Close Firefox when you're done; this window will then save and lock."
HOME="$WORK/home" XDG_CACHE_HOME="$WORK/cache" XDG_CONFIG_HOME="$WORK/config" \
XDG_DATA_HOME="$WORK/data" XDG_STATE_HOME="$WORK/state" TMPDIR="$WORK/tmp" \
GSETTINGS_BACKEND=memory GTK_USE_PORTAL=0 MOZ_CRASHREPORTER_DISABLE=1 \
MESA_SHADER_CACHE_DISABLE=true __GL_SHADER_DISK_CACHE=0 \
  "$FIREFOX" --no-remote --new-instance --profile "$PROFILE"

# Firefox may restart itself (e.g. after an update): wait until it's really gone.
sleep 2
while firefox_running; do sleep 2; done
trap - INT HUP
clean_thumbnails

# ---------- 5. Re-encrypt to the stick, wipe RAM ----------
say "Firefox closed - encrypting profile to the stick..."
if save_profile; then
  wipe_ram
  say "Saved and locked. RAM copy wiped. You can eject the stick."
else
  echo
  echo "!! SAVE FAILED. Your profile is still unsaved in RAM at: $WORK"
  echo "!! Re-insert the stick if it was removed, then run this launcher again;"
  echo "!! it will offer to save it. (Rebooting or logging out discards it.)"
  exit 1
fi
