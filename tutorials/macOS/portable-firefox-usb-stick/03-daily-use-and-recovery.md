# 03. Daily use and recovery

## Daily use

1. Plug in the stick, open its `linux/` folder in the file manager, then choose **Open Terminal Here**.
2. ` bash start-firefox.sh`. The leading space keeps the command out of shell history where `HISTCONTROL` includes `ignorespace` (the default on Debian and Ubuntu).
3. Type the passphrase. Firefox opens, logged in.
4. Close Firefox. Wait for `>> Saved and locked`, then eject.

Closing the terminal window or pressing Ctrl+C doesn't stop the save.

## Fixes

The launcher's messages, what they mean, and the fix for each are in one table: the stick's `README.md` ([scripts/README-stick.md](scripts/README-stick.md)). It's on the stick so you have it offline. Recovery jobs are built into the launcher:

| Job | Command (from `linux/`) |
|---|---|
| Go back to the previous save (damaged snapshot) | `bash start-firefox.sh --restore-backup` |
| Change the passphrase | `bash start-firefox.sh --change-passphrase` |
| Start over (forgot the passphrase) | Move `vault/` aside, then run the launcher: it creates a new vault |

Changing the passphrase re-encrypts the private key, not the key itself. Old copies of `key.age` still open with the **old** passphrase. If that passphrase may be known to someone, start a new vault instead.

## Backups

The launcher keeps exactly one previous save (`profile.tar.age.bak`). If a broken profile gets saved twice, both copies are broken. `vault/` is encrypted, so copy it off the stick now and then:

```bash
cp -r /path/to/stick/linux/vault ~/portable-firefox-vault-$(date +%F)
```

To restore, copy it back into `linux/`. For a whole new stick, run `setup-stick.sh` on it, then copy your `vault/` in.

**Don't commit `vault/` to git.** Git keeps every past snapshot forever, so anyone with a copy of `.git` gets all of them, protected only by your passphrase. Add `vault/` to `.gitignore` before the first commit.

## Updating

- **Firefox** updates itself on the stick. If an update breaks it, download Firefox for Linux again and replace `linux/firefox/`. Your vault is unaffected.
- **The scripts:** pull this repository, then run `bash scripts/setup-stick.sh /Volumes/MYSTICK`. If you've edited `user.js`, your copy is kept and the new one is saved as `user.js.new`.
