# Portable Firefox: how to use and fix it

This file lives on the stick so you have it when something goes wrong.

## Daily use

1. Plug in the stick. Open its `linux/` folder in the file manager, then right-click and choose **Open Terminal Here**.
2. Type ` bash start-firefox.sh` (the leading space keeps it out of shell history on most distros).
3. Type your passphrase. Firefox opens, logged in. (First run: choose a passphrase. This creates the vault.)
4. Close Firefox. Wait for `>> Saved and locked`. Eject the stick.

Password manager: **off** by default, because logins are kept through cookies. To use it, set `signon.rememberSignons` to `true` in `user.js`. Saved passwords stay inside the encrypted profile.

## Problems and fixes

Run commands from the stick's `linux/` folder.

| Message or problem | What it means | Fix |
|---|---|---|
| `Unlock failed` 3 times | Wrong passphrase, or the save is damaged | Check Caps Lock and keyboard layout. If the passphrase is surely right: `bash start-firefox.sh --restore-backup` (the damaged save is kept) |
| `SAVE FAILED`, or the stick was pulled with Firefox open | The profile is still in RAM on *that* computer, until reboot or logout | Plug the stick back in on the same computer, run the launcher, answer `s` |
| `Note: the last session ... did not save` | A session elsewhere ended without saving | Nothing to do. The previous save is used; at worst, log in again once |
| `already running` but no window | A Firefox from the stick is still running in the background | `pkill -f portable-firefox/profile`. The first launcher then saves. If its terminal was closed, run the launcher again and answer `s` |
| `Cannot run programs from the stick (noexec?)` | The stick is mounted without permission to run programs | Eject it and open it again from the file manager. `findmnt --target .` must not show `noexec` |
| `error while loading shared libraries` | A minimal Linux without desktop libraries | Use another computer. On one you own: `sudo apt install firefox-esr` installs what's missing (needs admin rights) |
| Want a new passphrase | | `bash start-firefox.sh --change-passphrase`. Old copies of `key.age` still open with the old one; if it was exposed, start a new vault instead |
| Forgot the passphrase | It can't be recovered | Start a new vault (you'll log in everywhere again): `mkdir vault-old && mv vault/* vault/.in-use vault-old/ 2>/dev/null`, then run the launcher. Delete `vault-old/` when you're happy |
| Filesystem errors | exFAT has no journal; a pulled stick can damage it | `lsblk` to find it, `udisksctl unmount -b /dev/sdX1`, then `sudo fsck.exfat /dev/sdX1`. If that fails, restore your backup onto a new stick |
| Firefox broken after an update | | Download Firefox for Linux again and replace `firefox/`. The vault is unaffected |
| Stick lost or stolen | The profile is encrypted; `Downloads/` is **not** | Log out of other sessions on your important accounts |

## Backups

`vault/` is encrypted, so you can copy it anywhere. The launcher keeps only **one** previous save (`profile.tar.age.bak`), so copy `vault/` off the stick now and then:

```bash
cp -r vault ~/portable-firefox-vault-$(date +%F)
```

Never commit `vault/` to git: git keeps every old copy forever.

## Remember

- Don't use computers you don't trust. Whoever controls one can capture your passphrase and session.
- Don't **hibernate** with Firefox open. Close Firefox first.
- Opening downloads, copying text, and printing can leave traces on the host. Save downloads to the stick and open them on your own computer.
- If the stick was out of your hands for a while, rebuild it from a backup and change your passphrase. Nothing checks it for tampering.
