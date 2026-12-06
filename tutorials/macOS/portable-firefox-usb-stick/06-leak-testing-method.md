# 06. Leak-testing method

You can't trust "it should be private". You have to look. The method is simple: mark a moment in time, use the browser, close it, then list every file on the computer changed since the mark.

## The leak-check script


**Script: [scripts/perform-leak-check.sh](scripts/perform-leak-check.sh)**. Copy it to `linux/perform-leak-check.sh` on the stick.

## How to use it

```bash
# 1. before: drop a marker in RAM
touch "$XDG_RUNTIME_DIR/before-test"

# 2. run the launcher, use Firefox normally, close it. Leave the desktop idle.

# 3. after
bash perform-leak-check.sh
```

- The marker lives in RAM, so it disappears on reboot or logout. To check a session that already happened, back-date one: `touch -d "14:05" "$XDG_RUNTIME_DIR/before-test"`.
- It searches `~`, `/tmp` and `/var/tmp` with **no name filter** (an early version only searched for names like "mozilla" or "mesa" and would have missed most leaks) and looks for Firefox crash dumps in the usual crash folders.
- Read the list yourself. Not everything is yours: a desktop writes its own files all the time (`.xsession-errors`, `.Xauthority`, window-manager settings). Search the list and the files' contents for your site names, `firefox`, and the stick's path.

## Things worth checking beyond file lists

| Question | Check |
|---|---|
| Was a core dump written? | `ls /var/crash /var/lib/apport/coredump /var/lib/systemd/coredump` |
| Does swap exist on disk? | `swapon --show` |
| Is the stick mounted `noexec`? | `findmnt --target . -o OPTIONS \| grep -o noexec` |
| Did the notification daemon log anything? | `dbus-monitor "interface='org.freedesktop.Notifications',member='Notify'"` |
| Shell history | `grep -i firefox ~/.bash_history` |

Tip: `pgrep` matches only the first 15 characters of a process name unless you add `-f`, so `pgrep -a speech-dispatcher` can never match. Use `pgrep -af speech-dispatcher`.

## Test on a real, spare computer too

A VM is repeatable and safe ([part 07](07-test-lab-vm-and-fake-stick.md)), but a real computer with a real GPU found a leak the VM did not: new files under `~/.cache/mesa_shader_cache` (the graphics driver's shader cache). That led to `MESA_SHADER_CACHE_DISABLE`.
