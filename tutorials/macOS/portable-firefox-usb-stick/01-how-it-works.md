# 01. How it works

**Goal:** stay logged in to websites across different Linux computers without leaving browsing data (cookies, cache, history, crash dumps, thumbnails) on any of them. If the stick is lost, the profile is useless without your passphrase.

```
 stick:  vault/profile.tar.age   (encrypted profile snapshot)
              |  unlock (passphrase)
              v
 host RAM: $XDG_RUNTIME_DIR/portable-firefox/profile   <- Firefox runs here
              |  Firefox closes
              v
 stick:  vault/profile.tar.age   (re-encrypted)   ;  RAM folder deleted
```

1. The launcher decrypts the profile into a RAM-only folder on the host. `$XDG_RUNTIME_DIR` (usually `/run/user/<your user id>`) is a private, memory-backed folder that every systemd desktop creates at login.
2. Firefox runs with its home, cache, config and temp folders all pointed into that RAM folder, so it writes there instead of the host's disk.
3. When Firefox exits, the profile is packed and re-encrypted to the stick, and the RAM copy is deleted.

**Why a snapshot, not an encrypted drive?** A drive you mount while you work (VeraCrypt, gocryptfs, LUKS) needs root or FUSE on every computer. A snapshot needs only one small program on the stick.

**Why saving needs no passphrase.** age uses a key pair. `vault/recipient.txt` is the *public* key: anything can be encrypted to it. `vault/key.age` is the *private* key, itself encrypted with your passphrase. Saving uses only the public key, so you're asked for the passphrase once, at unlock.

## Tools

| Tool | Why |
|---|---|
| Firefox's Linux tarball from Mozilla | Runs from any folder without installing, and updates itself in place |
| [age](https://github.com/FiloSottile/age) | One program, no dependencies or root; passphrase protection with scrypt (deliberately slow to guess) |
| exFAT | Readable and writable on Linux, macOS and Windows. Downsides: no journal (a pulled stick can corrupt it) and no Unix permissions, so the launcher is run as `bash start-firefox.sh` |

## The stick

```
linux/
  start-firefox.sh        the launcher (the only thing you run)
  user.js                 Firefox settings, re-applied at every launch
  README.md               how to use and fix it, for when you're offline
  perform-leak-check.sh   optional: lists files a session left on a host
  bin/                    age, age-keygen
  firefox/                Mozilla's Firefox, unpacked
  vault/                  key.age, recipient.txt, profile.tar.age (+ .bak); created on first run
  Downloads/              plain, unencrypted downloads
```

Downloads go to the stick, not the host's disk, but they are **not encrypted**.
