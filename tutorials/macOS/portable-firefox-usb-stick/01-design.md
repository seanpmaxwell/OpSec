# 01. Design

## Goal and threat model

**Goal:** stay logged in to websites across different Linux computers without leaving browsing data (cookies, cache, history, crash dumps, thumbnails…) on any of them.

**In scope**
- The host computer's disk should not receive your browsing data.
- If the stick is lost, the profile is useless without your passphrase.

**Out of scope**
- A host that is already compromised (keyloggers, malicious admin).
- Someone tampering with an unattended stick (nothing verifies the stick's files).
- Hiding your network traffic from the host's network. (DNS-over-HTTPS is available as an option.)

## How it works

```
 stick:  vault/profile.tar.age   (encrypted profile snapshot)
              |  unlock (passphrase)
              v
 host RAM: $XDG_RUNTIME_DIR/portable-firefox/profile   <- Firefox runs here
              |  Firefox closes
              v
 stick:  vault/profile.tar.age   (re-encrypted)   ;  RAM folder deleted
```

1. The launcher decrypts the profile snapshot into the host's RAM-backed folder (`/run/user/<uid>`, a tmpfs, readable only by you).
2. Firefox runs with `HOME`, the XDG folders and `TMPDIR` all pointed into that RAM folder, so well-behaved programs write there instead of the host's home.
3. When Firefox exits, the profile is tarred and re-encrypted to the stick, then the RAM copy is wiped.

**A snapshot, not a live encrypted drive.** The alternative is an encrypted container mounted while you work (Cryptomator, gocryptfs, LUKS). That needs FUSE or root, and exFAT sticks cope poorly with it. A snapshot needs only a binary on the stick and works on any computer.

**Public-key saving.** `age` has two keys here. `vault/recipient.txt` is the *public* key (anyone can encrypt to it). `vault/key.age` is the *private* key, itself encrypted with your passphrase. Saving the profile only needs the public key, so no passphrase prompt on close and the private key is never written unencrypted to disk. Unlocking needs the passphrase.

## Tool choices

| Choice | Why |
|---|---|
| Firefox from Mozilla's tarball | Runs from any folder, no install, updates itself inside its folder |
| `age` (single static binary) | No dependencies, no root, scrypt passphrase protection, modern defaults |
| exFAT stick | Readable by Linux, macOS and Windows; no per-computer setup. Downsides: no journal (see recovery) and no Unix permissions, so the launcher can't rely on file modes and runs via `bash script.sh` |
| `$XDG_RUNTIME_DIR` as the work folder | Already RAM-backed and private on every systemd desktop |

## Stick layout

```
linux/
  start-firefox.sh        the launcher
  perform-leak-check.sh   lists files a session left on the host
  user.js                 Firefox settings, re-applied every launch
  README.md               recovery notes (kept on the stick)
  bin/                    age, age-keygen
  firefox/                Mozilla's Firefox, unpacked
  vault/                  key.age, recipient.txt, profile.tar.age (+ .bak)
  Downloads/              plain, unencrypted downloads folder
```

Downloads go to a plain folder on the stick on purpose: they never touch the host's disk, but anyone holding the stick can read them.
