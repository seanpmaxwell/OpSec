# 07. Test lab: a VM as the "borrowed computer" and a fake USB stick

Never test with your real stick and real vault. Build a lab where the VM plays the computer you plug into, and a disk image plays the stick, containing a **throwaway vault** with a throwaway passphrase.

## Which lab should you use?

| | A. VM + fake stick (this page) | B. Real spare stick on a real Linux computer |
|---|---|---|
| Setup effort | High (VM install, image building) | Low |
| Repeatable / resettable | Yes, restore the checkpoint | No, the computer keeps what the desktop writes |
| Realism | Emulated hardware, no real GPU | Real hardware; found the graphics-cache leak the VM missed |
| Needs | Any host that runs QEMU | A spare Linux computer and a spare stick |
| Risk to your data | None | Low if you follow the rules below |

Use B if you have a spare Linux computer: it is simpler and more realistic. Use A if you only have a Mac or cannot spare a computer, or want to repeat tests from a clean state. Doing both is best.

### Option B: real stick, real computer

1. Use a **spare stick**, formatted exFAT (see [02](02-prepare-the-stick.md)), never the stick that holds your real profile.
2. Copy your `linux/` folder onto it **without** `vault/`, `Downloads/` and `.git`, then create a fresh throwaway vault with a throwaway passphrase:
   ```bash
   rsync -rt --exclude=vault --exclude=Downloads --exclude=.git /path/to/your/linux/ /path/to/spare-stick/linux/
   mkdir /path/to/spare-stick/linux/vault
   ```
   Check the result with `ls` and `du -sh` before you plug it in anywhere.
3. Use a computer you own and don't mind testing on, ideally a fresh user account or a freshly installed system, so leftovers are easy to tell from your own files.
4. Run the tests in [08](08-running-the-tests.md) from the stick, using its real mount path. Skip the VM-only steps (clipboard sharing, snapshots).
5. Afterwards the computer keeps any traces. That is the point of the test, but delete the throwaway account or reinstall if you want a clean machine for the next round.

Everything below this line is Option A.

## Why not boot the VM *from* the stick?

Some guides for "testing a USB in QEMU" boot the virtual PC from the stick. That only works for a bootable Linux stick. Yours is a data drive, so QEMU would stop at the firmware shell. Some also hand the raw physical disk to `sudo`, where one wrong device number can wipe your host's drive. We use a disk *image file* instead.

## 1. Build the VM

Follow this tutorial for installing QEMU and an Xubuntu VM (covers Intel and Apple-silicon Macs, ISO download and verification, disk creation, snapshot):

**<https://github.com/seanpmaxwell/OS-n-Hardware/blob/main/macOS/single-pg-tutorials/creating-an-xubuntu-vm-in-qemu.md>**

Settings and choices that matter for *this* project:

- **Install a normal desktop** (Xubuntu, Debian + desktop…), erase the *virtual* disk, and **don't enable disk encryption**: a typical borrowed computer doesn't have it, and you want to see what lands on an ordinary disk.
- **Match the CPU type.** The stick holds Intel/AMD builds of Firefox and `age`. On an Apple-silicon Mac the VM must then be an emulated Intel PC (`qemu-system-x86_64 -accel tcg`), which is slow (a 30–90 minute install; typing lags) but tests the *exact* binaries. A native ARM VM is fast but only tests the scripts. Emulating Intel was chosen here.
- If you emulate, `-cpu max -accel tcg,thread=multi -smp 4` lets each virtual core use a host core.
- After installing, take a checkpoint so you can return to a clean machine:
  ```bash
  qemu-img snapshot -c fresh-install xubuntu.qcow2
  ```
  (Disk-only and stored inside the qcow2. Restore: `qemu-img snapshot -a fresh-install xubuntu.qcow2`.)
- Dragging the QEMU window doesn't resize the guest. Set the resolution in the guest's display settings, or start with `-device virtio-vga,xres=1280,yres=1024`.
- Mouse release: `Ctrl+Option+G` on macOS.
- After "Installation complete", pressing Enter at "remove installation medium" ejects the virtual CD while the live system still runs from it; the `I/O error, dev sr0` messages are harmless.

## 2. Build the fake stick (macOS host)

A 2 GB exFAT image holding a copy of `linux/`, **without** your real vault, Downloads folder or notes:

```bash
hdiutil create -size 2g -fs ExFAT -volname TESTSTICK -layout MBRSPUD test-stick.dmg
hdiutil attach test-stick.dmg

rsync -rt --exclude=vault --exclude=Downloads --exclude=.git --exclude=.DS_Store \
  /path/to/your/stick-files/linux/ /Volumes/TESTSTICK/linux/
mkdir /Volumes/TESTSTICK/linux/vault
dot_clean -m /Volumes/TESTSTICK

hdiutil detach /Volumes/TESTSTICK
hdiutil convert test-stick.dmg -format UDTO -o test-stick && rm test-stick.dmg
```

- `dot_clean` removes the `._*` files macOS adds on exFAT.
- QEMU can't read `.dmg`, so it's converted to a raw image. macOS names it `test-stick.cdr`; that's just a raw disk image.
- **Note `--exclude=.git`.** In the original run this was missing, and a copy of the real vault's git history was placed on the fake stick. It was encrypted and never unlocked, but it's exactly the kind of mistake the exclusion list exists to prevent. **List the source folder and check the size** (`du -sh`) before and after copying.

**On a Linux host:**
```bash
truncate -s 2G test-stick.img
mkfs.exfat -L TESTSTICK test-stick.img        # package: exfatprogs
sudo mount -o loop,uid=$(id -u) test-stick.img /mnt
rsync -rt --exclude=vault --exclude=Downloads --exclude=.git /path/to/linux/ /mnt/linux/
mkdir /mnt/linux/vault && sudo umount /mnt
```
Use `-drive file=test-stick.img,format=raw,...` in the QEMU command below.

## 3. Plug the fake stick into the VM, and share the clipboard

Extra QEMU arguments:
```
-drive file=test-stick.cdr,format=raw,if=none,id=stick
-device usb-storage,drive=stick,removable=on
```
`removable=on` makes the guest treat it as a USB stick; it auto-mounted under `/run/media/<user>/TESTSTICK`.

For copy/paste between host and VM, install the helper in the guest (`sudo apt install spice-vdagent`) and add:
```
-chardev qemu-vdagent,id=vdagent,clipboard=on
-device virtio-serial-pci
-device virtserialport,chardev=vdagent,name=com.redhat.spice.0
```
Paste into the guest terminal with `Ctrl+Shift+V`. Side effect: whatever you copy in the VM lands on the host clipboard too. That's the helper, not a leak in your setup. Be careful, though: copying commands on the host replaces whatever you copied in Firefox, which can invalidate a clipboard test.

## 4. The final launch command

Save as `start-qemu.sh` and run from the lab folder (it uses relative paths):

```bash
#!/bin/bash
cd "$(dirname "$0")" || exit 1
qemu-system-x86_64 -machine q35 -accel tcg,thread=multi -cpu max -smp 4 -m 6144 \
  -drive file=xubuntu.qcow2,if=virtio,format=qcow2 \
  -device virtio-vga,xres=1280,yres=1024 -device qemu-xhci -device usb-tablet \
  -nic user,model=virtio-net-pci \
  -drive file=test-stick.cdr,format=raw,if=none,id=stick \
  -device usb-storage,drive=stick,removable=on \
  -chardev qemu-vdagent,id=vdagent,clipboard=on \
  -device virtio-serial-pci \
  -device virtserialport,chardev=vdagent,name=com.redhat.spice.0
```

(Intel host or Linux host with KVM: swap in `-accel hvf` / `-accel kvm -cpu host` as in the VM tutorial.)

## 5. Refreshing the fake stick after you change a script

With the VM **shut down**:
```bash
hdiutil attach test-stick.cdr
cp -X /path/to/linux/{start-firefox.sh,perform-leak-check.sh,README.md,user.js} /Volumes/TESTSTICK/linux/
dot_clean -m /Volumes/TESTSTICK && hdiutil detach /Volumes/TESTSTICK
```
exFAT is case-insensitive: copying `README.md` over an existing `Readme.md` updates it and keeps the old name.

## 6. Keep the lab out of cloud-sync and git

The lab is 15–20 GB. If your project folder is synced (a cloud-sync client), exclude the lab folder: syncing a disk image while the VM runs can corrupt it or create conflict copies. And never track the vault in git ([05](05-daily-use-and-recovery.md)).
