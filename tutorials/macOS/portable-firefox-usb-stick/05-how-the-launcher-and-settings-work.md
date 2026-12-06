# 05. How the launcher and settings work

Reference for [`start-firefox.sh`](scripts/start-firefox.sh) and [`user.js`](scripts/user.js). You don't need this to use the stick. Fix numbers (#1, #2…) refer to the table in [08](08-verify-findings-and-lessons.md).

## The launcher, section by section

**Header.** `umask 077` makes every file it creates private to you. `ulimit -c 0` forbids core dumps: otherwise a crash could make the system (systemd-coredump, apport) write Firefox's memory, cookies included, to the host's disk (#1).

**Paths.** Everything is found relative to the script itself, so the stick can be mounted anywhere. The work folder is `$XDG_RUNTIME_DIR/portable-firefox`. If that RAM folder doesn't exist, the script stops rather than fall back to the disk.

**1. Checks.** The RAM folder exists, `age` can run (this catches a `noexec` mount), there's a graphical session, and Firefox and `user.js` are present. If the host has swap on a real disk, it warns (#6). zram swap is in RAM, so it's ignored.

**Options.** `--change-passphrase` and `--restore-backup` do their job and exit. The decrypted private key exists only in a temporary RAM folder, for a moment.

**2. Vault.** If `vault/key.age` is missing (first run), it generates a key pair. The private key is encrypted with the passphrase you choose; the public key goes to `recipient.txt`. If a snapshot exists but the key doesn't, it stops instead.

**3. Leftovers.** If a previous session ended without saving, the profile is still in RAM: save it, discard it, or quit. It refuses to start a second copy while one is running.

**4. Unlock.** Three tries of `age -d -i key.age profile.tar.age | tar -x`. The decrypted data streams straight into RAM, never to a file on disk. Then it writes `vault/.in-use` (computer name and time). Finding that file at the next start means the last session didn't save.

**5. Run Firefox** with:

| Setting | Why |
|---|---|
| `HOME`, `XDG_CACHE_HOME`, `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME`, `TMPDIR` → RAM folder | Anything Firefox writes lands in RAM |
| `GSETTINGS_BACKEND=memory` | No writes to the desktop's settings database (dconf) |
| `GTK_USE_PORTAL=0` | No desktop helper programs (backed up by prefs, #3) |
| `MOZ_CRASHREPORTER_DISABLE=1` | No crash reports |
| `MESA_SHADER_CACHE_DISABLE=true`, `__GL_SHADER_DISK_CACHE=0` | No graphics shader cache in the host's home (#5) |
| `--no-remote --new-instance --profile` | Never hand off to a Firefox already running on the host |

`user.js` is copied into the profile at every launch, and the stick's `Downloads/` path is added to it. `trap '' HUP` keeps the save going if you close the terminal. After Firefox exits, the script waits until it's really gone, because Firefox can restart itself after an update. Then `clean_thumbnails` deletes host thumbnails that point to files on the stick (#12).

**6. Save and wipe.** The profile is packed (skipping caches, locks, crash and telemetry folders) and encrypted with the *public* key to `profile.tar.age.new`. Then the script syncs, renames the old snapshot to `.bak`, and only then moves the new one into place. If anything fails, the current or previous save survives, and the RAM copy is kept so you can retry.

## The settings (`user.js`)

Edit `linux/user.js` on the stick, not Firefox's settings page: it's re-applied at every launch.

| Group | What it does |
|---|---|
| Cache | Memory only: nothing cached on the stick, fewer USB writes |
| Stay logged in | Cookies and site data are never cleared on close. This is the whole point |
| Telemetry and studies | Off, along with sponsored content |
| Network | No prefetching; HTTPS-only mode |
| **Passwords** | **Off by default** (`signon.rememberSignons=false`); logins live in cookies. Set `true` to use Firefox's password manager; passwords are then saved inside the encrypted profile |
| Startup | No welcome pages; opens `browser.startup.homepage` (**set yours**, or use `setup-stick.sh --homepage`). Session cookies (ones with no expiry date) are dropped on close, as in any Firefox not set to restore tabs |
| Session store | Saved every 60 s instead of 15 s |
| Downloads | Straight to the stick's `Downloads/`, no prompt |
| Keep data off the host | Notifications drawn by Firefox, not the desktop (#2). The four `widget.use-xdg-desktop-portal.*` prefs = `0` (#3). Downloads can't be opened in host apps; PDFs open in Firefox (#4). Text-to-speech off (#13) |
| DNS over HTTPS | Commented out. `network.trr.mode=3` hides site names from the host's DNS, but breaks hotel/café Wi-Fi login pages and local names |
