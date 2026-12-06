# 08. Running the tests

All commands run **inside the VM** (Option A) or on your spare computer (Option B, see [07](07-test-lab-vm-and-fake-stick.md)), from the test stick's `linux/` folder. With a real stick, skip anything that refers to clipboard sharing or snapshots. Each new terminal starts in your home folder, so `cd` first or you'll get `bash: bin/age: No such file or directory`:

```bash
cd /run/media/$USER/TESTSTICK/linux     # Debian: /media/$USER/TESTSTICK/linux
```

## Test 0: preparation

```bash
findmnt --target . -o OPTIONS | grep -o noexec; echo "check done"   # expect no "noexec" line
swapon --show                                                         # see if swap is on disk
```
Run this from the stick folder, or you test the wrong mount. Xubuntu's default install has a 4 GB `/swap.img`: an *unencrypted swap on disk*, exactly the case the launcher's warning is for.

Create the throwaway vault (use a throwaway passphrase):
```bash
bin/age-keygen 2>/dev/null | bin/age -p -o vault/key.age
bin/age -d vault/key.age | bin/age-keygen -y > vault/recipient.txt && cat vault/recipient.txt
touch "$XDG_RUNTIME_DIR/before-test"
```
This also tests the "forgot the passphrase" recipe from the README.

## Test 1: unlock, save, lock (sessions 1 and 2)

```bash
bash start-firefox.sh
```
Expect: the swap warning, then "No saved profile yet" (first time) or the passphrase prompt (second time), Firefox opens, and after closing it, `Saved and locked`.

Messages Firefox prints that are harmless in a VM: `MESA-EGL ... DRI3` (basic virtual graphics), `glean_core ... Rkv error` (telemetry library tidying). The Ubuntu `Sandbox ... EPERM` message is explained in [05](05-daily-use-and-recovery.md).

Then run `bash perform-leak-check.sh` and read the list.

**Result:** only desktop-owned files: `gvfs-metadata` (the desktop's own, nearly empty) and `wireplumber/stream-properties` (volume memory listing "Firefox" and `speech-dispatcher-dummy`, no sites). The `speech-dispatcher` entry led to the text-to-speech fix.

## Test 2: do logins persist?

A first attempt used a URL that sets a *session* cookie, which Firefox correctly deletes on close, so the "test" failed even though the setup was fine. Use a cookie with an expiry. In Firefox, visit:

```
https://httpbin.org/response-headers?Set-Cookie=test2%3Dhello%3B%20Max-Age%3D86400%3B%20Path%3D%2F
```
then `https://httpbin.org/cookies`; it should show `test2`. Close Firefox, relaunch, open `https://httpbin.org/cookies` again: it must still be there. **Pass:** cookies survive across encrypted saves.

## Test 3: crash

With Firefox open, from another terminal:
```bash
grep -i core /proc/$(pgrep -o -f portable-firefox/profile)/limits   # Max core file size 0 0
pkill -SEGV -o -f portable-firefox/profile
ls -la /var/crash /var/lib/apport/coredump; tail -n 5 /var/log/apport.log
```
**Pass:** both crash folders empty; apport logged `core limit 0` and `executable does not belong to a package, ignoring`; and the launcher still finished with `Saved and locked` (the profile survives a crash).

Residual trace: apport's log line contains the stick path and Firefox command line.
Caveat: Ubuntu's apport also ignores non-packaged programs, so on Ubuntu two protections apply. On Fedora/Arch (systemd-coredump) only `ulimit -c 0` protects. **That case was not tested in the original run**; test it on one of those distros if you can.

## Test 4: notifications

Firefox only allows a permission request from a user click, so attach the request to the next click on a page (in the web console, after typing `allow pasting`):
```js
document.body.addEventListener("click", () => Notification.requestPermission().then(() => new Notification("leaktest-notify-123")), {once: true})
```
A notification appearing outside the Firefox window proves nothing; Firefox's own notifications also appear as a small separate window. Watch the desktop notification service instead:
```bash
dbus-monitor "interface='org.freedesktop.Notifications',member='Notify'"
```
**Pass:** no `Notify` call while the notification showed. Also confirm `alerts.useSystemBackend` is `false` (bold) in `about:config`, and search the daemon's history database, if any (`~/.cache/xfce4/notifyd/log.sqlite` on Xfce), for `firefox|leaktest`.

## Test 5: clipboard

```bash
pgrep -a clipman; ls ~/.cache/xfce4/clipman
```
A default Xubuntu runs no clipboard history, so there was nothing to test; the warning stays in the README for hosts that do. If you test a host with Klipper/Clipman, copy a unique string in Firefox, then search the host's clipboard history file for it. Remember the lab's clipboard sharing can interfere (see [07](07-test-lab-vm-and-fake-stick.md)).

## Test 6: file picker and downloads

1. *Save Image As…* in Firefox. **Pass:** the file lands in the stick's `Downloads/` and nothing appears in the host's recent-files list (`~/.local/share/recently-used.xbel`).
2. *Open* a finished download from Firefox's Library window (this launches the host's image viewer), close Firefox, run the leak check.

**Result: a leak.** Files found:
```
~/.config/xfce4/xfconf/xfce-perchannel-xml/ristretto.xml      (viewer UI setting, harmless)
~/.cache/thumbnails/normal/<hash>.png                         (REAL LEAK)
```
The thumbnail is a small copy of the image with a `Thumb::URI` field naming its location on the stick. See [09](09-findings-and-fixes.md) for why, and the fix.

**After the fix** (`clean_thumbnails`): repeat. The launcher printed `Removed 1 thumbnail(s) of stick files from this computer's cache.`, `~/.cache/thumbnails/normal/` was empty, and nothing came back.

## Test 7: text-to-speech

claude.ai (and many sites) query voices, which starts the `speech-dispatcher` service on the host. With `media.webspeech.synth.enabled=false`:
```bash
pgrep -af speech-dispatcher     # nothing (note -f)
```

## Test 8: the real computer

Repeat Tests 1–2 on a spare *real* computer. The leak check there showed new files in `~/.cache/mesa_shader_cache`, which the VM had not. Fixed with `MESA_SHADER_CACHE_DISABLE=true` / `__GL_SHADER_DISK_CACHE=0`.

## Final results

| Test | Result |
|---|---|
| Swap warning on a host with disk swap | Works |
| Create vault using the README's commands | Works |
| Unlock, save, lock | Works |
| Logins survive between sessions | Works |
| Crash: no memory dump (Ubuntu) | Works (`core limit 0`) |
| Crash: profile still saved | Works |
| Graphics (Mesa) cache stays off the host | Works |
| Notifications stay out of the notification history | Works |
| File picker leaves no recent-files record | Works |
| Opening a download | **Leaked a thumbnail; fixed and retested** |
| Text-to-speech service not started | Works |
| Clipboard history | Not testable (none running on a default Xubuntu) |
| Crash dump on Fedora/Arch | Not tested |
