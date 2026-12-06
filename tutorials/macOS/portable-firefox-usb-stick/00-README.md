# Portable Firefox on a USB Stick That Leaks Nothing

Build a Firefox you carry on a USB stick. Plug it into any ordinary 64-bit Linux desktop, type one passphrase, and get a browser that is **already logged in**. When you close it, your profile (cookies, logins, history) is encrypted back onto the stick and nothing browsing-related stays on the computer you borrowed.

This tutorial has two phases:

1. **Build it** (parts 01–05): the stick layout, an encrypted profile, a launcher script, and Firefox privacy settings.
2. **Attack it** (parts 06–09): prove it with a leak-check script, a virtual machine standing in for a "borrowed computer", and a fake USB stick. The testing found real leaks that the first build missed, and the fixes are included.

## Contents

| Part | What it covers |
|---|---|
| [01-design.md](01-design.md) | Threat model, how it works, why these tools, stick layout |
| [02-prepare-the-stick.md](02-prepare-the-stick.md) | Format, download Firefox and `age`, create the encrypted vault |
| [03-the-launcher.md](03-the-launcher.md) | The launcher script, line by line |
| [04-firefox-settings.md](04-firefox-settings.md) | `user.js`: privacy and anti-leak settings |
| [05-daily-use-and-recovery.md](05-daily-use-and-recovery.md) | Daily routine, recovery, backups, README to keep on the stick |
| [06-leak-testing-method.md](06-leak-testing-method.md) | How to detect leaks, plus the leak-check script |
| [07-test-lab-vm-and-fake-stick.md](07-test-lab-vm-and-fake-stick.md) | A Linux VM and a simulated USB stick |
| [08-running-the-tests.md](08-running-the-tests.md) | The test sessions, step by step, and their results |
| [09-findings-and-fixes.md](09-findings-and-fixes.md) | Every leak found, the fix, remaining traces, lessons |
| [scripts/](scripts/README.md) | The launcher, `user.js` and leak-check script, ready to copy |

## What you need

- A USB stick (any size; 8 GB is plenty) and a 64-bit Intel/AMD Linux desktop to use it on. The computers you plug it into need **no installs and no sudo**.
- Firefox for Linux from Mozilla (a `.tar.xz`, not the distro package) and the `age` encryption tool (a single binary).
- For phase 2: a computer that can run QEMU (this tutorial uses a Mac host, but any host works) and about 20 GB of disk space.
- Basic comfort with a terminal.

## Honest limits

This is for "I don't want to log in everywhere and I don't want to litter other people's computers", not for protection against a hostile computer. If someone controls the computer you plug into, they can read your passphrase and your session. See the limits in [01-design.md](01-design.md) and [09-findings-and-fixes.md](09-findings-and-fixes.md).
