# 03. The launcher

`linux/start-firefox.sh` is the only thing you run day to day.

**Script: [scripts/start-firefox.sh](scripts/start-firefox.sh)**. Copy it to `linux/start-firefox.sh` on the stick.

## How it works, section by section

**Header: `umask 077`, `ulimit -c 0`.** Files created are private to you. `ulimit -c 0` forbids core dumps: if Firefox crashes, some systems (systemd-coredump on Fedora/Arch, apport on Ubuntu) would otherwise write a copy of its memory, cookies included, to the host's disk. This was found in the security review ([09](09-findings-and-fixes.md)).

**Paths.** Everything is derived from the script's own location (`readlink -f`), so the stick can mount anywhere. The work folder is `$XDG_RUNTIME_DIR/portable-firefox`; if that variable is missing the script refuses to run rather than fall back to a disk location.

**1. Checks.**
- A RAM folder and a graphical session exist.
- All required files are present.
- `age --version` runs, which catches a `noexec` mount.
- Swap warning: if the host has swap on a real disk, RAM contents (your profile) could be paged to it. zram swap is RAM, so it is ignored.

**2. Leftovers.** If a previous session ended without saving (stick pulled, save failed), the profile is still in RAM. The script offers to save it, discard it, or quit. It also refuses to start a second copy while Firefox is running.

**3. Unlock.** Three passphrase attempts: `age -d -i key.age profile.tar.age | tar -x`. The decrypted tar streams straight into RAM, never to a disk file. First run: no snapshot yet, so it starts an empty profile.

`vault/.in-use` records "computer name and start time" while a session is open; it is deleted after a successful save, and its presence on the next start means the last session didn't save. (It is *not* encrypted, so it leaks the computer's name, see [09](09-findings-and-fixes.md).)

**4. Run Firefox.** The settings file is copied in fresh each launch, and the download folder is appended. Firefox starts with:
- `HOME`, `XDG_CACHE_HOME`, `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME`, `TMPDIR` all in the RAM folder;
- `GSETTINGS_BACKEND=memory` (no dconf writes), `GTK_USE_PORTAL=0`;
- `MOZ_CRASHREPORTER_DISABLE=1`;
- `MESA_SHADER_CACHE_DISABLE`/`__GL_SHADER_DISK_CACHE=0` (GPU shader cache);
- `--no-remote --new-instance --profile`, so it never talks to a Firefox already running on the host.

`trap '' HUP` means closing the terminal doesn't kill the save step. After Firefox exits the script waits until it is *really* gone, since Firefox can restart itself after an update.

**`clean_thumbnails`.** Added after testing ([09](09-findings-and-fixes.md)): deletes any host thumbnail that records a file on the stick.

**5. Save and wipe.** `save_profile` tars the profile (excluding caches, locks, crash/telemetry folders), encrypts to the *public* key into `profile.tar.age.new`, syncs, rotates the old snapshot to `.bak`, and only then moves the new one into place. A failure before the final move leaves the current snapshot untouched; in the worst case (a failure between the two moves) the previous save is still there as `profile.tar.age.bak`. On success the RAM folder is deleted; on failure the RAM copy is kept and the script says how to retry.

## Run it

```bash
bash /path/to/stick/linux/start-firefox.sh
```

Start the command with a space (` bash ...`) and on Debian/Ubuntu it is not saved to shell history (default `HISTCONTROL=ignoreboth`).
