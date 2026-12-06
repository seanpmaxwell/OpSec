#!/usr/bin/env bash
# start-firefox.sh - portable Firefox with an encrypted profile (Linux)
# Unlocks the profile into RAM, runs Firefox, re-encrypts to the stick and wipes RAM on close.
#
#   bash start-firefox.sh                       normal use (the first run creates the vault)
#   bash start-firefox.sh --change-passphrase   new passphrase, same key
#   bash start-firefox.sh --restore-backup      go back to the previous save
set -uo pipefail
umask 077
ulimit -c 0   # no crash dumps: they would copy cookies/sessions from RAM to the host's disk

# ---------- Paths (everything is relative to this script's folder) ----------
STICK="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
AGE="$STICK/bin/age"
AGE_KEYGEN="$STICK/bin/age-keygen"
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
TMPKEYDIR=""
TMPKEY=""

say() { printf '\n>> %s\n' "$*"; }
die() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

# A decrypted private key only ever exists in the RAM folder, and only for a moment.
cleanup_tmpkey() { [ -n "$TMPKEYDIR" ] && rm -rf "$TMPKEYDIR"; TMPKEYDIR=""; TMPKEY=""; }
trap cleanup_tmpkey EXIT
new_tmpkey() {
  TMPKEYDIR="$(mktemp -d "$XDG_RUNTIME_DIR/portable-firefox-key.XXXXXX")" \
    || die "Cannot create a folder in $XDG_RUNTIME_DIR"
  TMPKEY="$TMPKEYDIR/key"
}

firefox_running() {
  command -v pgrep >/dev/null && pgrep -u "$(id -u)" -f -- "$PROFILE" >/dev/null
}

wipe_ram() { rm -rf "$WORK"; }

create_vault() {
  # First run: make a key pair. The private key is saved encrypted with your passphrase
  # (key.age); the public key (recipient.txt) lets the launcher save without asking.
  [ -e "$AGE_KEYGEN" ] || die "Missing: $AGE_KEYGEN"
  mkdir -p "$VAULT" || die "Cannot create $VAULT"
  say "First run: creating your vault."
  echo "Choose a passphrase. It protects your profile if the stick is lost."
  echo "It CANNOT be recovered: if you forget it, you start again with an empty profile."
  echo "(Leave it empty and age will generate a strong one and print it: write it down.)"
  new_tmpkey
  "$AGE_KEYGEN" -o "$TMPKEY" 2>/dev/null || die "age-keygen failed."
  "$AGE_KEYGEN" -y "$TMPKEY" > "$RECIPIENTS.new" || die "Could not derive the public key."
  "$AGE" -p -o "$KEY.new" "$TMPKEY" || { rm -f "$KEY.new" "$RECIPIENTS.new"; die "Vault not created."; }
  cleanup_tmpkey
  mv -f "$RECIPIENTS.new" "$RECIPIENTS" && mv -f "$KEY.new" "$KEY" && sync \
    || die "Could not write the vault to the stick."
  echo "Vault created."
}

change_passphrase() {
  [ -f "$KEY" ] || die "No vault yet. Run the launcher once to create it."
  say "Changing the passphrase. Enter the CURRENT passphrase:"
  new_tmpkey
  "$AGE" -d -o "$TMPKEY" "$KEY" || die "Wrong passphrase. Nothing changed."
  say "Now choose the NEW passphrase:"
  "$AGE" -p -o "$KEY.new" "$TMPKEY" || { rm -f "$KEY.new"; die "Nothing changed."; }
  cleanup_tmpkey
  mv -f "$KEY.new" "$KEY" && sync || die "Could not write $KEY"
  say "Passphrase changed."
  echo "Old copies of key.age (backups) still open with the OLD passphrase, and the key"
  echo "itself is unchanged. If the old passphrase was exposed, start a new vault instead (README)."
}

restore_backup() {
  [ -f "$SNAP.bak" ] || die "No backup ($SNAP.bak) on the stick."
  if [ -f "$SNAP" ]; then
    local damaged
    damaged="$SNAP.damaged-$(date +%Y%m%d-%H%M%S)"
    mv -f "$SNAP" "$damaged" || die "Could not move the current save aside."
    echo "Current save kept as: $damaged"
  fi
  cp -f "$SNAP.bak" "$SNAP" && sync || die "Could not restore the backup."
  say "Restored the previous save. Run the launcher normally to use it."
}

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
[ -e "$AGE" ] || die "Missing: $AGE"
"$AGE" --version >/dev/null 2>&1 \
  || die "Cannot run programs from the stick (mounted 'noexec'?). See README."

case "${1:-}" in
  "") ;;
  --change-passphrase) change_passphrase; exit 0 ;;
  --restore-backup)    restore_backup; exit 0 ;;
  -h|--help) sed -n '2,7p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) die "Unknown option: $1 (try --help)" ;;
esac

[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] \
  || die "No graphical desktop found. Run this from a terminal on the desktop."
for f in "$FIREFOX" "$USERJS"; do
  [ -e "$f" ] || die "Missing: $f"
done
command -v pgrep >/dev/null \
  || echo "Note: 'pgrep' not found - can't detect Firefox restarting itself after an update."
# Swap on disk can receive pieces of the RAM profile if memory runs low. zram is RAM, so it's fine.
diskswap="$(awk 'NR>1 && $1 !~ /^\/dev\/zram/ {print $1}' /proc/swaps 2>/dev/null)"
if [ -n "$diskswap" ]; then
  echo "Warning: this computer has swap on disk ($(echo $diskswap)). If it runs low on RAM,"
  echo "         parts of your profile could be written there. Fine if that swap is encrypted."
  echo "         Don't hibernate this computer while Firefox is open."
fi

# ---------- 2. Vault: create on first run ----------
if [ ! -f "$KEY" ]; then
  [ -f "$SNAP" ] && die "$KEY is missing but a saved profile exists. Restore vault/ from a backup."
  create_vault
elif [ ! -s "$RECIPIENTS" ]; then
  say "recipient.txt is missing - rebuilding it from key.age (enter your passphrase):"
  "$AGE" -d "$KEY" | "$AGE_KEYGEN" -y > "$RECIPIENTS.new" && [ -s "$RECIPIENTS.new" ] \
    && mv -f "$RECIPIENTS.new" "$RECIPIENTS" || { rm -f "$RECIPIENTS.new"; die "Could not rebuild recipient.txt."; }
fi

# ---------- 3. Leftovers from a session that didn't close cleanly ----------
if [ -d "$WORK" ]; then
  oldpid="$(cat "$WORK/launcher.pid" 2>/dev/null || true)"
  if { [ -n "$oldpid" ] && kill -0 "$oldpid" 2>/dev/null; } || firefox_running; then
    die "The portable Firefox is already running. Close it first."
  fi
fi
if [ -d "$WORK" ] && [ ! -d "$PROFILE" ]; then
  wipe_ram   # stopped before a profile was unlocked (e.g. Ctrl+C at the passphrase): nothing to save
fi
if [ -d "$WORK" ]; then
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

# ---------- 4. Unlock the profile into RAM ----------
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
  [ -n "$ok" ] || { wipe_ram; die "Could not unlock. If the passphrase is right, run: bash start-firefox.sh --restore-backup"; }
else
  say "No saved profile yet - starting a new one. Log in to your sites, then close Firefox to save."
  echo "Note: Firefox's password manager is OFF; you stay logged in through cookies."
  echo "      To use it, set signon.rememberSignons to true in user.js on the stick."
  mkdir -p "$PROFILE"
fi
echo "$(uname -n), started $(date '+%Y-%m-%d %H:%M')" > "$INUSE"

# ---------- 5. Settings and private folders, then run Firefox ----------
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

# ---------- 6. Re-encrypt to the stick, wipe RAM ----------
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
