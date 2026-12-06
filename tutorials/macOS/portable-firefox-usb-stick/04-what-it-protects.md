# 04. What it protects, and what it doesn't

**It's built for:** "I don't want to log in everywhere, and I don't want to leave my browsing on other people's computers."
**It's not built for:** a computer whose owner or malware is watching you. Whoever controls the computer can capture your passphrase and your logged-in session. Use only computers you trust.

## Protected

- Firefox's profile, cache, cookies, history, crash reports and temp files stay in RAM on the host and are deleted when you close Firefox.
- On the stick, the profile is encrypted. Without your passphrase, a lost stick reveals nothing about it.
- Known host-side leaks are switched off. The [findings](08-verify-findings-and-lessons.md) list them, and [05](05-how-the-launcher-and-settings-work.md) explains each fix: crash dumps, notification history, file-picker portals, opening downloads, graphics shader cache, the text-to-speech service.

## Traces that remain

| Trace | When | How bad / what to do |
|---|---|---|
| System log: a USB stick was plugged in | Always | Harmless |
| Shell history: the launcher command | If you don't start it with a space | Start the command with a space |
| Sound settings remember an app called "Firefox" played audio, and its volume (`~/.local/state/wireplumber`) | If a page plays sound | No sites recorded |
| Ubuntu's crash log (`/var/log/apport.log`) records the stick path and Firefox's command line | If Firefox crashes on Ubuntu | No browsing data, no memory dump |
| Desktop's own files (`.xsession-errors`, `.Xauthority`, window-manager settings) | Always | Written by the desktop, not Firefox |
| Graphics shader cache (`~/.cache/mesa_shader_cache`) | If the desktop writes it itself | Turned off for Firefox; the desktop may still write its own |
| **Swap on disk:** pieces of the RAM profile | If the computer runs low on RAM | The launcher warns when disk swap exists. Harmless only if swap is encrypted |
| **Hibernation:** all RAM, including the profile, written to disk | If the computer hibernates with Firefox open | Close Firefox first. Sleep/suspend is fine |
| **Thumbnails** of downloads, with their path on the stick | If you open a download or browse `Downloads/` in the host's file manager | The launcher deletes the ones that exist when Firefox closes. Later ones stay, and deleted files can be recovered from a disk. Open downloads on your own computer |
| Clipboard history | If the host runs a clipboard manager (Klipper, Clipman…) and you copy text | Avoid copying sensitive text |
| Print queue | If you print | The job stays in the queue for a while |
| Input-method dictionaries | If you use predictive or CJK input | May learn words you type |
| Sites you visit, seen by the network | Always | The host's network and DNS see your connections. Uncomment `network.trr.mode` in `user.js` to hide site names from the host's DNS (it can break hotel/café Wi-Fi logins) |
| Unsaved profile in RAM | If a save fails or the stick is pulled | Gone at reboot or logout; run the launcher again to save it |
| Crash dumps on Fedora/Arch (systemd-coredump) | If Firefox crashes | `ulimit -c 0` should stop them, but this was **not tested** |

## The stick itself

- **`Downloads/` is not encrypted.**
- **Nothing checks for tampering.** Someone with the stick for a few minutes could replace Firefox or the launcher, or plant a profile that unlocks normally (`recipient.txt` is public). If the stick was out of your hands, rebuild it and change your passphrase.
- **`vault/.in-use` is not encrypted.** It records the last computer's name and a time while a session is open, and is deleted after each save.
- **The Ubuntu sandbox warning.** On Ubuntu, Firefox prints `Sandbox: CanCreateUserNamespace() ... EPERM`. Ubuntu blocks one of Firefox's isolation layers for programs it didn't install. Nothing leaks, but malicious websites face one fewer barrier. Fixing it needs admin rights on each computer. Debian doesn't do this.
