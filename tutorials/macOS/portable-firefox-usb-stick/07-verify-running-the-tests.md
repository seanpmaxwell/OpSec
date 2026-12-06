# 07. Verify: running the tests

Run everything on the test computer (the VM or the spare one), in a terminal opened in the test stick's `linux/` folder. In the VM, that's `/run/media/$USER/TESTSTICK/linux` or `/media/$USER/TESTSTICK/linux`, depending on the distro. A new terminal starts in your home folder, so `cd` there first. Each test lists its **pitfall**: a mistake that was actually made the first time.

## Test 0: preparation

```bash
findmnt --target . -o OPTIONS | grep -o noexec; echo "check done"   # expect no "noexec"
swapon --show                                                         # is there swap on disk?
touch "$XDG_RUNTIME_DIR/before-test"
```
Xubuntu's default install has a 4 GB `/swap.img`: unencrypted swap on disk, exactly the case the launcher warns about.
**Pitfall:** run the `noexec` check from the stick folder. Run from `~`, it tests the wrong disk.

## Test 1: first run, save, unlock

`bash start-firefox.sh`, twice.
**Pass:** the swap warning appears. The first run creates the vault (choose a throwaway passphrase) and opens an empty profile; closing Firefox shows `Saved and locked`. The second run asks for the passphrase and unlocks. Then `bash perform-leak-check.sh`.
**Result:** only desktop-owned files: `gvfs-metadata` (nearly empty) and `wireplumber/stream-properties` (volume memory mentioning "Firefox" and `speech-dispatcher-dummy`, no sites). The speech-dispatcher entry led to fix #13.
Harmless VM messages: `MESA-EGL ... DRI3` and `glean_core ... Rkv error`.

## Test 2: do logins persist?

In Firefox, open `https://httpbin.org/response-headers?Set-Cookie=test2%3Dhello%3B%20Max-Age%3D86400%3B%20Path%3D%2F`, then `https://httpbin.org/cookies`; it should show `test2`. Close Firefox, relaunch, and check again.
**Pass:** `test2` survives the encrypted save.
**Pitfall:** use a cookie with an expiry (`Max-Age`). A session cookie is *meant* to vanish on close.

## Test 3: crash

With Firefox open, from another terminal:
```bash
grep -i core /proc/$(pgrep -o -f portable-firefox/profile)/limits   # Max core file size 0 0
pkill -SEGV -o -f portable-firefox/profile
ls -la /var/crash /var/lib/apport/coredump; tail -n 5 /var/log/apport.log
```
**Pass:** both crash folders are empty, apport logged `core limit 0`, and the launcher still ends with `Saved and locked`.
**Caveat:** Ubuntu's apport also ignores programs it didn't install, so two protections overlap there. On Fedora/Arch (systemd-coredump), only `ulimit -c 0` protects. **Not tested yet.**

## Test 4: notifications

In Firefox's web console (type `allow pasting` first), attach a notification to the next click on the page:
```js
document.body.addEventListener("click", () => Notification.requestPermission().then(() => new Notification("leaktest-notify-123")), {once: true})
```
Meanwhile, watch the desktop's notification service:
```bash
dbus-monitor "interface='org.freedesktop.Notifications',member='Notify'"
```
**Pass:** no `Notify` call. `alerts.useSystemBackend` shows `false` in `about:config`, and the daemon's history (`~/.cache/xfce4/notifyd/log.sqlite` on Xfce) has no `leaktest`.
**Pitfall:** a pop-up outside the Firefox window proves nothing. Firefox draws its own pop-ups. Watch D-Bus.

## Test 5: clipboard

`pgrep -af clipman; ls ~/.cache/xfce4/clipman`. Default Xubuntu runs no clipboard history, so there was nothing to test. On a host with Klipper/Clipman, copy a unique string in Firefox and search the history file for it.
**Pitfall:** in the VM, copying on the Mac overwrites what you copied in Firefox.

## Test 6: file picker and downloads

1. *Save Image As…* **Pass:** the file lands in the stick's `Downloads/`, and nothing is added to `~/.local/share/recently-used.xbel`.
2. Open a finished download from Firefox's Library window (it opens in the host's image viewer), close Firefox, and run the leak check.

**Result: a leak.** `~/.cache/thumbnails/normal/<hash>.png` contained a small copy of the image and its path on the stick. A viewer setting (`ristretto.xml`) was also written, which is harmless. Fix #12. After the fix, the launcher printed `Removed 1 thumbnail(s)...` and the folder stayed empty.

## Test 7: text-to-speech

Many sites query the browser's voices, which starts the host's `speech-dispatcher`. With `media.webspeech.synth.enabled=false`, visit such a site, then:
```bash
pgrep -af speech-dispatcher     # expect nothing
```
**Pitfall:** without `-f`, `pgrep` matches only the first 15 characters of a name, so `pgrep -a speech-dispatcher` can never match. That check couldn't fail.

## Test 8: real hardware

Repeat Tests 1–2 on a real computer. There, the leak check found new files in `~/.cache/mesa_shader_cache` that the VM never showed. Fix #5.

## Results

| Test | Result |
|---|---|
| Swap warning on a host with disk swap | Works |
| First run creates the vault | Works |
| Unlock, save, lock | Works |
| Logins survive between sessions | Works |
| Crash: no memory dump (Ubuntu) | Works (`core limit 0`) |
| Crash: profile still saved | Works |
| Graphics shader cache stays off the host | Works |
| Notifications stay out of the desktop's history | Works |
| File picker leaves no recent-files record | Works |
| Opening a download | **Leaked a thumbnail; fixed and retested** |
| Text-to-speech service not started | Works |
| Clipboard history | Not testable on default Xubuntu |
| Crash dump on Fedora/Arch | **Not tested** |
