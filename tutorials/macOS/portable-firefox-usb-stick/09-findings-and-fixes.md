# 09. Findings and fixes

## Findings from the security review of the first build

| # | Finding | Severity | Fix |
|---|---|---|---|
| 1 | Crash dumps: distros with systemd-coredump save a copy of Firefox's memory (cookies, pages) as a root-owned file | High | `ulimit -c 0` in the launcher |
| 2 | Desktop notifications go to a host service, some keep a history on disk (Xfce does) | Medium | `alerts.useSystemBackend=false` |
| 3 | Desktop file pickers/portals (notably KDE) run as host programs and record recent files | Medium | The four `widget.use-xdg-desktop-portal.*` prefs = `0` (`GTK_USE_PORTAL=0` alone isn't reliable) |
| 4 | Opening downloads in host apps writes recent-file lists and thumbnails | Medium | `browser.download.forbid_open_with=true`, PDFs inside Firefox (later also the thumbnail cleanup below) |
| 5 | GPU shader cache written to `~/.cache/mesa_shader_cache` (found on a real computer) | Low | `MESA_SHADER_CACHE_DISABLE=true`, `__GL_SHADER_DISK_CACHE=0` |
| 6 | Swap and hibernation can write RAM, including the profile, to disk | High | Not fixable without root: launcher warns when disk swap exists; README says don't hibernate |
| 7 | Clipboard managers save copied text | Medium | Document |
| 8 | Print spool, input-method dictionaries, DNS visibility, unsaved profile left in RAM | Low | Document; optional DoH |
| 9 | The leak-check script only searched `~` for a few names | Medium | Rewritten: no name filter; also `/tmp`, `/var/tmp`, crash folders |
| 10 | No tamper detection on the stick; the public key is public | Info | Document |
| 11 | `vault/.in-use` is unencrypted metadata (computer name and time) | Info | Document; deleted after each save |

## Leaks found only by testing

### Download thumbnails (the important one)

Opening a downloaded image launched the host's image viewer. The viewer inherited Firefox's RAM folders, **but thumbnails and settings are written by desktop services (the thumbnailer, xfconf) running in the real session**, not by the viewer. The same pattern as the notification issue: any program that talks to the host's D-Bus services can make the *host* write on its behalf, regardless of your environment variables.

Options considered:
- **A.** README rule: don't open downloads on computers that aren't yours. *(Chosen.)*
- **B.** Launcher cleanup: after Firefox exits, delete thumbnails whose `Thumb::URI` points to a file on the stick. *(Chosen; `clean_thumbnails`.)*
- **C.** Cut Firefox off from the desktop's D-Bus entirely (for example with a sandbox like bubblewrap/firejail). Complete, but may break features. A possible later experiment.

Limits of B: thumbnails created after Firefox closes (viewer left open, file-manager browsing later) stay; and deleted files can still be recovered from the disk.

### Mistakes in tests (not in the build)

Worth knowing so you don't repeat them:

- **Wrong cookie test.** A session cookie is *meant* to vanish on close. Use a cookie with an expiry.
- **Misleading notification test.** A notification visible outside the window isn't evidence; Firefox draws its own pop-ups. Monitor D-Bus.
- **A check that couldn't fail.** `pgrep -a name` only matches the first 15 characters unless you add `-f`.
- **Marker lost on reboot.** The leak-check marker lives in RAM. Back-date it with `touch -d`.
- **Check run from the wrong folder.** The `noexec` check ran from `~`, not the stick.
- **Copying more than intended.** The fake stick got a copy of the project's `.git`. Exclude by an allow-list or review the source folder and sizes.
- **Platform differences in scripts.** `grep -Z` means "null output" on GNU/Linux but "decompress" on macOS; `--null` is portable. If you test helper code on a Mac, test it on the target OS too.
- **Unverified claim:** that `ulimit -c 0` also stops systemd-coredump on Fedora/Arch. Test it.

## What still leaves a trace (by design)

- Shell history (use a leading space), system logs of the USB stick.
- apport's log line on Ubuntu if Firefox crashes.
- The sound system's note that an app named "Firefox" played audio.
- Anything the desktop writes by itself (`.xsession-errors`, `.Xauthority`, window-manager settings).
- Swap on disk and hibernation, if the host uses them.
- Clipboard managers, print queues and input methods, if you use them.
- The host's network sees your connections.

## Lessons

1. **Environment variables only protect programs you start.** Anything that talks to a host service (D-Bus, portals, thumbnailers, notification daemons) can write to the host's disk for you.
2. **Test with real things.** Each leak above was found by performing the action (opening a download, showing a notification), not by reading code.
3. **Don't filter your leak search.** The first version looked only for names it expected.
4. **Test on more than one machine.** The shader-cache leak showed up only on real hardware.
5. **Keep the lab disposable.** A checkpointed VM and a throwaway-vault fake stick made repeating tests cheap and safe. Never put the real vault in the lab, or in git.
6. **Write the residue down.** A tutorial and README that name what *isn't* covered are more trustworthy than one that claims "leaks nothing".
