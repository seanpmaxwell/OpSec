# 08. Verify: findings and lessons

## Every finding

"Review" means found by reading the first build's code; "Test" means found only by doing the action in [07](07-verify-running-the-tests.md).

| # | Finding | Found by | Severity | Fix |
|---|---|---|---|---|
| 1 | Crash dumps: systemd-coredump/apport save Firefox's memory (cookies, pages) to disk | Review | High | `ulimit -c 0` in the launcher |
| 2 | Desktop notifications go to a host service; some keep a history on disk (Xfce does) | Review | Medium | `alerts.useSystemBackend=false` |
| 3 | File pickers/portals (notably KDE) run as host programs and record recent files | Review | Medium | The four `widget.use-xdg-desktop-portal.*` prefs = `0` (`GTK_USE_PORTAL=0` alone isn't reliable) |
| 4 | Opening downloads in host apps writes recent-file lists | Review | Medium | `browser.download.forbid_open_with=true`; PDFs open inside Firefox |
| 5 | GPU shader cache written to `~/.cache/mesa_shader_cache` | Test (real hardware) | Low | `MESA_SHADER_CACHE_DISABLE=true`, `__GL_SHADER_DISK_CACHE=0` |
| 6 | Swap and hibernation can write the RAM profile to disk | Review | High | Can't fix without root: the launcher warns; don't hibernate |
| 7 | Clipboard managers save copied text | Review | Medium | Documented ([04](04-what-it-protects.md)) |
| 8 | Print queue, input-method dictionaries, DNS visibility, unsaved profile left in RAM | Review | Low | Documented; optional DNS over HTTPS |
| 9 | The leak check searched only `~`, and only for a few names | Review | Medium | No name filter; also `/tmp`, `/var/tmp`, crash folders |
| 10 | No tamper detection on the stick; the public key is public | Review | Info | Documented |
| 11 | `vault/.in-use` is unencrypted (computer name and time) | Review | Info | Documented; deleted after each save |
| 12 | Opening a download leaves a thumbnail with its stick path | Test | Medium | `clean_thumbnails` in the launcher, plus "open downloads on your own computer" |
| 13 | Sites that query voices start the host's `speech-dispatcher` | Test | Low | `media.webspeech.synth.enabled=false` |
| 14 | The leak check matched crash dumps only by the name "firefox", missing content processes (e.g. "Isolated Web Co"), which hold page data | Review (later) | Medium | Lists every crash dump newer than the marker |

### Why the thumbnail leak happened (#12)

The image viewer inherited Firefox's RAM folders, but **thumbnails and settings are written by desktop services** (the thumbnailer, xfconf) running in the real session. Notifications (#2) work the same way: any program that talks to the host's D-Bus services can make the *host* write on its behalf, whatever your environment variables say.

Fully isolating Firefox from the desktop's D-Bus (with a sandbox like bubblewrap or firejail) would close this whole class of leak, but it could break features and isn't done here. The cleanup has limits: thumbnails created after Firefox closes stay behind, and deleted files can still be recovered from the disk.

## Lessons

1. **Environment variables only protect programs you start.** Anything that talks to a host service (D-Bus, portals, thumbnailers, notification daemons) can write to the host's disk for you.
2. **Test by doing.** Each leak was found by performing the action (opening a download, showing a notification), not by reading code. And make sure each check *can* fail (see the pitfalls in [07](07-verify-running-the-tests.md)).
3. **Don't filter the search, and test on more than one machine.** The first leak check looked only for names it expected. The shader-cache leak showed up only on real hardware.
4. **Keep the lab disposable, and build it from scratch.** Use a snapshotted VM and a fake stick built from downloads, never copied from the real stick, and never put the vault in git.
5. **Write the residue down.** A guide that lists what *isn't* covered ([04](04-what-it-protects.md)) is more trustworthy than one that claims to leak nothing.
6. **Test helper code on the target OS.** `grep -Z` means "null output" on Linux but "decompress" on macOS; `--null` is portable.
