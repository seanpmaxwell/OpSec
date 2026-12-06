# 02. Set up the stick

You need a Mac, a USB stick, and two downloads. Everything below is what [`scripts/setup-stick.sh`](scripts/setup-stick.sh) does for you. Run the script, or follow the manual steps to see each piece.

## 1. Format the stick as exFAT

Disk Utility → *View → Show All Devices* → select the **stick itself** (not the volume under it) → *Erase*: Name `MYSTICK`, Format **ExFAT**, Scheme **Master Boot Record**. Check the device name and size first: erasing the wrong disk destroys it.

## 2. Download the Linux builds

Both run on the Linux computers you plug into, so you need the **Linux** builds, not the Mac ones:

| What | Where | File |
|---|---|---|
| Firefox | <https://www.mozilla.org/firefox/all/> → Firefox → Linux 64-bit | `firefox-*.tar.xz` |
| age | <https://github.com/FiloSottile/age/releases> (latest) | `age-*-linux-amd64.tar.gz` |

## 3. Run the setup script

```bash
bash scripts/setup-stick.sh --homepage https://your-start-page.example \
  /Volumes/MYSTICK ~/Downloads/firefox-*.tar.xz ~/Downloads/age-*-linux-amd64.tar.gz
```

It stops if you give it a Mac build by mistake, and it's safe to run again. With only the stick path (`bash scripts/setup-stick.sh /Volumes/MYSTICK`) it just updates the scripts and keeps your Firefox, `age`, vault, and any edits to `user.js`.

### What it does (the manual way)

```bash
S=/Volumes/MYSTICK/linux
mkdir -p "$S/bin" "$S/Downloads"
tar -xf ~/Downloads/firefox-*.tar.xz -C "$S"                    # gives linux/firefox/firefox
tar -xzf ~/Downloads/age-*-linux-amd64.tar.gz -C /tmp
cp /tmp/age/age /tmp/age/age-keygen "$S/bin/"
cp scripts/start-firefox.sh scripts/perform-leak-check.sh scripts/user.js "$S/"
cp scripts/README-stick.md "$S/README.md"
dot_clean -m /Volumes/MYSTICK                                   # remove macOS's hidden ._* files
```

Then edit `browser.startup.homepage` in `linux/user.js`.

## 4. First launch (on Linux)

Plug the stick into a Linux computer, open `linux/` in the file manager, choose **Open Terminal Here**, and run ` bash start-firefox.sh`.

Because `vault/` doesn't exist yet, the launcher:
1. creates a key pair and asks you to **choose a passphrase** (twice). Make it strong and don't lose it: **it can't be recovered**.
2. starts Firefox with an empty profile. Log in to your sites.
3. saves the encrypted profile when you close Firefox.

The vault is created on Linux, by the `age` on the stick, so your Mac never needs `age` installed.

**Password manager:** off by default (`signon.rememberSignons=false`); you stay logged in through cookies. To use it, set it to `true` in `linux/user.js`. Passwords are then saved inside the encrypted profile.

If the launcher says `Cannot run programs from the stick`, the computer mounted it `noexec`. Eject it and open it again from the file manager (see [03](03-daily-use-and-recovery.md)).
