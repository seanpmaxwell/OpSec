# 02. Prepare the stick

Do this on any Linux computer (or macOS: adjust paths). Replace `/path/to/stick` with where the stick is mounted, e.g. `/media/$USER/MYSTICK` or `/run/media/$USER/MYSTICK`.

## 1. Format (optional)

If the stick is not already exFAT, format it with your OS's disk tool. **Check the device name carefully; formatting the wrong disk destroys it.** Label it something short like `MYSTICK`.

## 2. Folders

```bash
cd /path/to/stick
mkdir -p linux/{bin,vault,Downloads}
cd linux
```

## 3. Firefox

Download the Linux 64-bit tarball from Mozilla (<https://www.mozilla.org/firefox/all/>, "Firefox Release", Linux 64-bit, `.tar.xz`), then:

```bash
tar -xf ~/Downloads/firefox-*.tar.xz -C /path/to/stick/linux/
ls firefox/firefox        # the binary should exist
```

This leaves `linux/firefox/firefox`. Firefox will keep itself updated in place.

## 4. age

Download the `linux-amd64` release from <https://github.com/FiloSottile/age/releases>, and verify its checksum if the release provides one (or build from source). Copy the two binaries:

```bash
tar -xf age-*-linux-amd64.tar.gz
cp age/age age/age-keygen /path/to/stick/linux/bin/
chmod +x bin/age bin/age-keygen   # no effect on exFAT, harmless
bin/age --version
```

If the stick is mounted `noexec`, programs on it won't run. Check with `findmnt --target .` and remount or re-mount via the file manager.

## 5. Create the vault

Run these from `linux/`. You'll be asked to choose a passphrase twice; **pick a strong one and don't lose it, it cannot be recovered.**

```bash
# private key, encrypted with your passphrase
bin/age-keygen 2>/dev/null | bin/age -p -o vault/key.age

# public key, derived from it (asks for the passphrase once)
bin/age -d vault/key.age | bin/age-keygen -y > vault/recipient.txt
cat vault/recipient.txt        # prints a line starting with "age1..."
```

There is no `profile.tar.age` yet. The first launch creates a fresh profile and saves it on exit.

## 6. Add the other files

Create `start-firefox.sh` ([part 03](03-the-launcher.md)), `user.js` ([part 04](04-firefox-settings.md)), `perform-leak-check.sh` ([part 06](06-leak-testing-method.md)) and a `README.md` ([part 05](05-daily-use-and-recovery.md)) in `linux/`.

If you copy files to an exFAT stick from macOS, clean the hidden `._*` files afterwards: `dot_clean -m /Volumes/MYSTICK`.

## 7. Updating Firefox's release channel

The tarball already contains the right `defaults/pref/channel-prefs.js` (`app.update.channel` = `release`) and `distribution/distribution.ini`. Nothing to change.
