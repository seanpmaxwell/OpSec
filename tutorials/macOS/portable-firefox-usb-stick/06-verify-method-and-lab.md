# 06. Verify: method and test lab

*Optional. This part shows how the setup was attacked, so you can repeat it after changing anything.*

You can't trust "it should be private". You have to look: mark a moment in time, use the browser, close it, then list every file on the computer that changed since the mark.

## The leak check

[`perform-leak-check.sh`](scripts/perform-leak-check.sh) is already on the stick.

```bash
touch "$XDG_RUNTIME_DIR/before-test"   # 1. drop a marker (in RAM)
bash start-firefox.sh                  # 2. use Firefox normally, close it; leave the desktop idle
bash perform-leak-check.sh             # 3. list what changed
```

- It searches `~`, `/tmp` and `/var/tmp` with **no name filter**, and lists new crash dumps. An early version looked only for names like "mozilla" and would have missed most leaks.
- **Read the list yourself.** The desktop writes its own files all the time. Search the files and their contents for your site names, `firefox`, and the stick's path.
- The marker is in RAM, so a reboot or logout deletes it. To check a session that already happened, back-date it: `touch -d "14:05" "$XDG_RUNTIME_DIR/before-test"`.

## Choose a lab

**Never test with your real stick or real vault.** Use a test stick with a throwaway passphrase.

| | A. Spare stick + spare Linux computer | B. QEMU VM + fake stick on your Mac |
|---|---|---|
| Setup | Low | High (VM install takes 30–90 min) |
| Reset to clean | No (reinstall or use a fresh user account) | Yes, restore a snapshot |
| Realism | Real hardware; found the shader-cache leak the VM missed | Emulated hardware, no real GPU |

Do both if you can. If you have to pick one, A is simpler and more realistic.

### A. Spare stick, spare computer

1. Format a **spare** stick as exFAT and run `bash scripts/setup-stick.sh /Volumes/SPARE <firefox> <age>`. It's built from the downloads, never from your real stick.
2. Use a computer you don't mind testing on, ideally a fresh user account so leftovers stand out.
3. Run the tests in [07](07-verify-running-the-tests.md) and skip the VM-only notes. Afterwards, delete the test account or reinstall.

### B. VM and fake stick (Mac)

**1. Build the VM.** Follow [Creating an Xubuntu VM in QEMU](https://github.com/seanpmaxwell/OS-n-Hardware/blob/main/macOS/single-pg-tutorials/qemu--creating-an-xubuntu-vm-in.md) (Intel and Apple-silicon Macs). For this project:
- Install a normal desktop and **don't enable disk encryption**. Most borrowed computers don't have it, and you want to see what lands on an ordinary disk.
- **Emulate an Intel PC** (`qemu-system-x86_64`), even on Apple silicon. The stick holds Intel builds, and only emulation tests those exact binaries. It's slow; a native ARM VM would test only the scripts.
- Inside the VM, install the clipboard helper: `sudo apt install spice-vdagent`.
- When the install finishes, take a snapshot: `qemu-img snapshot -c fresh-install xubuntu.qcow2` (restore with `-a`).

**2. Build the fake stick.** From your lab folder:
```bash
bash /path/to/tutorial/scripts/lab/make-test-stick.sh ~/Downloads/firefox-*.tar.xz ~/Downloads/age-*-linux-amd64.tar.gz
```
This creates a 2 GB exFAT image, runs `setup-stick.sh` on it, and converts it to the raw `test-stick.cdr` that QEMU can read. It's built from the downloads and the tutorial's scripts, so your real vault and git history can't end up in it. (An earlier hand-copied version once included the project's `.git` folder.)

After you change a script, refresh the image with the VM **shut down**: `bash .../make-test-stick.sh --refresh`.

**3. Start the VM** from the lab folder with [`scripts/lab/start-qemu.sh`](scripts/lab/start-qemu.sh). It plugs `test-stick.cdr` in as a removable USB stick (the guest auto-mounts it as `TESTSTICK`) and shares the clipboard. Paste into the guest terminal with Ctrl+Shift+V. Anything you copy in the VM also lands on the Mac's clipboard. That's the helper, not a leak, but it can spoil a clipboard test.

**Keep the lab out of cloud sync and git.** It's 15–20 GB, and syncing a disk image while the VM runs can corrupt it.
