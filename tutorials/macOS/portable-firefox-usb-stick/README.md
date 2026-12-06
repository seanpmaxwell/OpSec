# Portable Firefox on a USB Stick

Carry Firefox on a USB stick. Plug it into an ordinary 64-bit Linux desktop, type one passphrase, and you get a browser that is **already logged in**. When you close it, your profile (cookies, history, settings) is encrypted back onto the stick. Firefox's data never touches the computer's disk, and the few traces that remain are [listed](04-what-it-protects.md).

You prepare the stick on a **Mac**. The computers you plug it into need **no installs and no admin rights**.

> **Not for hostile computers.** This keeps your browsing off other people's disks. It can't protect you from a computer whose owner wants to spy on you: they can capture your passphrase and session. See [04](04-what-it-protects.md).

## Just want it working? (about 10 minutes)

1. Format a USB stick as **exFAT** in Disk Utility (any size; 8 GB is plenty). Name it e.g. `MYSTICK`.
2. Download two **Linux** files (they run on the Linux computers, not on your Mac):
   - Firefox: <https://www.mozilla.org/firefox/all/>, then Firefox, **Linux 64-bit**, giving `firefox-*.tar.xz`
   - age (encryption): <https://github.com/FiloSottile/age/releases>, giving `age-*-linux-amd64.tar.gz`
3. Clone or download this repository, then run:
   ```bash
   bash scripts/setup-stick.sh --homepage https://your-start-page.example \
     /Volumes/MYSTICK ~/Downloads/firefox-*.tar.xz ~/Downloads/age-*-linux-amd64.tar.gz
   ```
4. Eject the stick and plug it into a Linux computer. Open the stick's `linux/` folder in the file manager, right-click, choose **Open Terminal Here**, and run:
   ```bash
    bash start-firefox.sh
   ```
5. **First run:** choose a passphrase. It creates your vault, and **it can't be recovered**. Log in to your sites.
6. Close Firefox and wait for `Saved and locked`. Next time, it opens logged in.

**Note:** Firefox's **password manager is off**. You stay logged in through cookies instead. To turn it on, set `signon.rememberSignons` to `true` in `linux/user.js` on the stick.

When something goes wrong, the stick carries a `README.md` with fixes ([same file here](scripts/README-stick.md)).

## Want to understand it? Read the tutorial

| Part | What it covers |
|---|---|
| [01. How it works](01-how-it-works.md) | The idea, the tools, the stick's layout |
| [02. Set up the stick](02-set-up-the-stick.md) | What `setup-stick.sh` does, step by step, and the first launch |
| [03. Daily use and recovery](03-daily-use-and-recovery.md) | The routine, fixes, backups |
| [04. What it protects, and what it doesn't](04-what-it-protects.md) | Every known limit and trace, in one table |
| [05. How the launcher and settings work](05-how-the-launcher-and-settings-work.md) | `start-firefox.sh` and `user.js`, section by section |

### Optional: verify it yourself

How the setup was attacked and fixed: a leak-check script, a spare computer or a VM as the "borrowed computer", and a fake stick.

| Part | What it covers |
|---|---|
| [06. Method and test lab](06-verify-method-and-lab.md) | How to detect leaks; a spare computer or a QEMU VM with a fake stick |
| [07. Running the tests](07-verify-running-the-tests.md) | Each test, what passes, and the results |
| [08. Findings and lessons](08-verify-findings-and-lessons.md) | Every problem found, its fix, and what was learned |

All scripts are in [scripts/](scripts/README.md).
