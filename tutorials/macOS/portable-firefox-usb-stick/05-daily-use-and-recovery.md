# 05. Daily use, recovery and backups

Keep a copy of this page (or a trimmed version) as `README.md` on the stick, because you'll need it when something goes wrong on a computer with no internet notes.

## Daily use

1. Plug in the stick and open a terminal.
2. ` bash /path/to/stick/linux/start-firefox.sh` (mount point is usually `/media/$USER/<label>` on Debian, `/run/media/$USER/<label>` on Fedora/Xubuntu).
3. Type the passphrase. Firefox opens, logged in.
4. Close Firefox. Wait for `>> Saved and locked`. Eject the stick.

## Problems and fixes

Run commands from inside the `linux/` folder.

**"Unlock failed" 3 times.** Check Caps Lock and keyboard layout. If the passphrase is surely right, the snapshot may be damaged. Restore the previous save (keeping the damaged one):
```bash
mv vault/profile.tar.age vault/profile.tar.age.damaged
cp vault/profile.tar.age.bak vault/profile.tar.age
```

**"SAVE FAILED", or the stick was pulled while Firefox was open.** The profile is still in RAM on *that* computer until reboot or logout. Plug the stick back in, run the launcher on the same computer, answer `s` to save.

**"Note: the last session ... did not save".** A session elsewhere ended without saving; the older snapshot is used. Worst case, log in again once.

**"already running" but no window.**
```bash
pkill -f portable-firefox/profile
```
Then run the launcher again; answer `s` to save the leftover profile.

**"Cannot run programs from the stick (noexec?)".** Eject, then mount it from the file manager. Check with `findmnt --target .`; it must not say `noexec`.

**"error while loading shared libraries".** A minimal install without desktop libraries. One-time fix: `sudo apt install firefox-esr` (pulls in what Firefox needs).

**Forgot the passphrase.** It can't be recovered. Start a new vault (you'll log in again everywhere):
```bash
mkdir vault-old && mv vault/* vault-old/
bin/age-keygen 2>/dev/null | bin/age -p -o vault/key.age
bin/age -d vault/key.age | bin/age-keygen -y > vault/recipient.txt
```
Delete `vault-old/` when you're happy.

**Change the passphrase** (old backups keep the OLD passphrase):
```bash
bin/age -d vault/key.age > /run/user/$(id -u)/k.tmp
bin/age -p -o vault/key.age.new /run/user/$(id -u)/k.tmp && mv vault/key.age.new vault/key.age
rm -f /run/user/$(id -u)/k.tmp
```

**Stick lost or stolen.** The profile is encrypted; your passphrase protects it. To be safe, log out of all other sessions/devices on your important accounts. `Downloads/` was **not** encrypted.

**Filesystem errors (exFAT has no journal).** Find the partition with `lsblk`, unmount it (`udisksctl unmount -b /dev/sdX1`), then `sudo fsck.exfat /dev/sdX1` (needs `exfatprogs`). If that fails, format a new stick and restore your backup.

**Firefox broke after an update.** Download Firefox again from Mozilla and replace `firefox/`. Your vault is unaffected.

## Backup

`vault/` is already encrypted, so it's safe to copy anywhere:
```bash
cp -r vault ~/portable-firefox-vault-$(date +%F)
```
For a whole-stick backup, copy the entire `linux/` folder. Restore by copying it to any exFAT/ext4 stick.

**If you keep the project in git, do not commit `vault/`.** Git stores every past snapshot forever; anyone with a copy of `.git` gets all of them, protected only by the passphrase. Add `vault/` to `.gitignore` before the first commit.

## Known harmless traces on a host

- System logs record that a USB stick was plugged in.
- Shell history records the launcher command (start it with a space to avoid this).
- The desktop's graphics cache (`~/.cache/mesa_shader_cache`) may still be written by the desktop itself. The launcher turns it off for Firefox.
- On Ubuntu, if Firefox crashes, `/var/log/apport.log` records the stick's path and Firefox's command line. No browsing data, and no memory dump.
- The sound system remembers that an app named "Firefox" played audio, and its volume (`~/.local/state/wireplumber`). No sites.
- Swap on disk, if the computer ran low on RAM (the launcher warns). Harmless only if the swap is encrypted.
- **Hibernating** (not sleep/suspend) with Firefox open writes all RAM, including your profile, to disk. Close Firefox first.
- On Ubuntu, Firefox prints `Sandbox: CanCreateUserNamespace() ... EPERM`: Ubuntu blocks an isolation feature for programs it didn't install, so Firefox runs with one sandbox layer fewer. This doesn't leak data, it weakens protection against malicious sites. Fixing it needs sudo on each computer. It doesn't happen on Debian.

## Traces you cause by what you do

- **Copying text:** clipboard managers (KDE Klipper, Xfce Clipman, some GNOME extensions) may save everything you copy to disk.
- **Printing:** the host's print queue keeps a copy of the job for a while.
- **Input methods** (Chinese/Japanese/predictive text) may learn and save words you type.
- **Opening a download** with the host's apps leaves thumbnails, settings and recent-file lists. On a computer that isn't yours, save downloads to the stick and open them on your own computer. Browsing `Downloads/` in the host's file manager also creates thumbnails. The launcher deletes thumbnails of stick files when Firefox closes, but only those that exist by then, and deleted files can still be recovered from a disk with the right tools.
- **The network:** the host's network and DNS can see which sites you visit. Enable `network.trr.mode` in `user.js` to hide names from the host's DNS.

## The stick itself

- Nothing checks the stick for tampering. Anyone with it for a few minutes could replace Firefox or the launcher, or plant a profile that unlocks normally (`recipient.txt` is public). If it went missing for a while, rebuild it from backup and change your passphrase.
- `vault/.in-use` is not encrypted: it records the computer name and a time. It's deleted after each successful save.
- Don't use computers you don't trust: whoever controls one can capture your passphrase or session.
