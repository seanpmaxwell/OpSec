#!/usr/bin/env bash
# start-qemu.sh - start the lab VM with the fake stick plugged in and a shared clipboard.
# Run it from the lab folder that holds xubuntu.qcow2 and test-stick.cdr.
# Apple-silicon Mac: emulates an Intel PC (slow, but tests the exact Linux binaries).
# Intel Mac: replace "-accel tcg,thread=multi -cpu max" with "-accel hvf -cpu host".
set -euo pipefail
for f in xubuntu.qcow2 test-stick.cdr; do
  [ -f "$f" ] || { echo "ERROR: $f not found in $PWD" >&2; exit 1; }
done
exec qemu-system-x86_64 -machine q35 -accel tcg,thread=multi -cpu max -smp 4 -m 6144 \
  -drive file=xubuntu.qcow2,if=virtio,format=qcow2 \
  -device virtio-vga,xres=1280,yres=1024 -device qemu-xhci -device usb-tablet \
  -nic user,model=virtio-net-pci \
  -drive file=test-stick.cdr,format=raw,if=none,id=stick \
  -device usb-storage,drive=stick,removable=on \
  -chardev qemu-vdagent,id=vdagent,clipboard=on \
  -device virtio-serial-pci \
  -device virtserialport,chardev=vdagent,name=com.redhat.spice.0
