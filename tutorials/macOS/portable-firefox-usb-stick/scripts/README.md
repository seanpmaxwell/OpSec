# Scripts

| File | Runs on | Purpose | Explained in |
|---|---|---|---|
| [setup-stick.sh](setup-stick.sh) | Your Mac | Puts Firefox, age and the files below onto the stick | [02](../02-set-up-the-stick.md) |
| [start-firefox.sh](start-firefox.sh) | Linux (from the stick) | Launcher: creates the vault on first run, unlocks, runs Firefox, saves, wipes RAM | [05](../05-how-the-launcher-and-settings-work.md) |
| [user.js](user.js) | Linux (from the stick) | Firefox settings, applied at every launch | [05](../05-how-the-launcher-and-settings-work.md) |
| [README-stick.md](README-stick.md) | (copied to the stick as `README.md`) | Daily use and fixes, for when you're offline | [03](../03-daily-use-and-recovery.md) |
| [perform-leak-check.sh](perform-leak-check.sh) | Linux (from the stick) | Lists files a session left on the host | [06](../06-verify-method-and-lab.md) |
| [lab/make-test-stick.sh](lab/make-test-stick.sh) | Your Mac | Builds the fake stick for the VM | [06](../06-verify-method-and-lab.md) |
| [lab/start-qemu.sh](lab/start-qemu.sh) | Your Mac | Starts the lab VM with the fake stick | [06](../06-verify-method-and-lab.md) |
