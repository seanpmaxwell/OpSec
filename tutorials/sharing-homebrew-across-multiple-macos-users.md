# Sharing Homebrew Between Multiple macOS Users

This guide sets up one dedicated macOS account to manage Homebrew while allowing other users to install and remove packages without administrator privileges.

The idea is simple:

- `brewadmin` owns and manages Homebrew.
- Other users run Homebrew commands as `brewadmin`.
- A dedicated group determines who can use Homebrew.
- A sudoers rule grants access to Homebrew without granting general administrator privileges.

This guide assumes an Apple Silicon Mac, where Homebrew is installed in `/opt/homebrew`.

## Account setup

Example names used throughout this guide:

| Purpose | Account or group |
|---|---|
| Dedicated Homebrew owner | `brewadmin` |
| Regular administrator account | `adminuser` |
| Other users | `alice`, `bob` |
| Group allowed to use Homebrew | `brewsters` |

## Step 1: Configure the Homebrew owner

From your regular administrator account:

1. Open **System Settings → Users & Groups**.
2. Select `brewadmin`.
3. Disable **Allow this user to administer this computer**.

Make sure your regular account remains an administrator!

**Important:** Do not change the ownership or permissions of `/opt/homebrew`. It should remain owned by `brewadmin`.

## Step 2: Check that Homebrew works

Log in as `brewadmin` and run:

```bash
brew --version
brew doctor
```

You should see a Homebrew version and:

```text
Your system is ready to brew.
```

Homebrew formulae should work normally.

**One limitation:** Some casks require administrator privileges to install. If one fails for this reason, temporarily make `brewadmin` an administrator, install the cask, and then remove its administrator privileges again.

## Step 3: Create the Homebrew users group

Log back into your regular administrator account.

First, verify that your account is still an administrator:

```bash
groups | tr ' ' '\n' | grep -x admin
```

You should see:

```text
admin
```

Now create the group and add users:

```bash
# Create the group (skip if it already exists).
sudo dseditgroup -o create brewsters

# Add users who should be allowed to use Homebrew.
sudo dseditgroup -o edit -a alice -t user brewsters
sudo dseditgroup -o edit -a bob -t user brewsters

# Check group membership.
dseditgroup -o read brewsters
```

Replace `alice` and `bob` with your actual macOS usernames.

The last command should show your users under `GroupMembership`.

To list existing local users:

```bash
dscl . list /Users | grep -v '^_'
```

**Note:** If a group already exists, you don't need to create it again. If a username cannot be found, check its spelling.

## Step 4: Allow the group to run Homebrew

This is the most important security step.

We will create a sudoers rule allowing members of `brewsters` to execute Homebrew as `brewadmin`, without being asked for a password.

From your administrator account, run:

```bash
# Create the sudoers rule.
sudo sh -c 'echo "%brewsters ALL=(brewadmin) NOPASSWD: /opt/homebrew/bin/brew" > /etc/sudoers.d/homebrew'

# Set the correct owner and group.
sudo chown root:wheel /etc/sudoers.d/homebrew

# Prevent unauthorized modification.
sudo chmod 440 /etc/sudoers.d/homebrew

# Check that the sudoers file has valid syntax.
sudo visudo -cf /etc/sudoers.d/homebrew
```

Expected result:

```text
/etc/sudoers.d/homebrew: parsed OK
```

The rule means:

| Part | Meaning |
|---|---|
| `%brewsters` | Members of the brewsters group |
| `ALL` | On this Mac |
| `(brewadmin)` | Execute as brewadmin |
| `NOPASSWD` | No password required |
| `/opt/homebrew/bin/brew` | Only this permitted command |

**Security note:** Do not replace this rule with unrestricted sudo access. The purpose is to let users manage Homebrew without giving them administrator privileges.

## Step 5: Verify sudoers permissions

Run:

```bash
# Check file ownership and permissions.
ls -l /etc/sudoers.d/homebrew

# Display the rule.
sudo cat /etc/sudoers.d/homebrew

# Check that sudoers includes the directory.
sudo grep includedir /etc/sudoers

# Check what alice is allowed to execute.
sudo -l -U alice
```

Expected results:

- The sudoers file is owned by `root:wheel`.
- Permissions are `-r--r-----` (440).
- The file contains the single `brewsters` rule.
- The main sudoers configuration includes `/private/etc/sudoers.d`.
- `alice` is allowed to run `/opt/homebrew/bin/brew` as `brewadmin` without a password.

Note that the `#includedir` line is a sudoers directive, not an ordinary comment.

## Step 6: Configure each user's shell

Log in as each user who needs Homebrew.

For example, log in as `alice` and run:

```bash
# Add Homebrew to the command search path.
echo 'export PATH="/opt/homebrew/bin:$PATH"' >> ~/.zshrc

# Run Homebrew as its dedicated owner.
echo "alias brew='sudo -H -u brewadmin /opt/homebrew/bin/brew'" >> ~/.zshrc
```

These two lines do different things:

- `PATH`: Makes Homebrew-installed programs available directly, such as `wget` and `jq`.
- `alias brew`: Makes all `brew` commands execute as `brewadmin`.

For example:

```bash
brew install wget
```

Actually runs:

```bash
sudo -H -u brewadmin /opt/homebrew/bin/brew install wget
```

Open a new Terminal window after configuring the shell.

**Important:** If a user was added to `brewsters` while logged in, they should log out and back in for macOS to refresh their group membership.

## Step 7: Test everything

Log in as a regular, non-administrator user.

Run:

```bash
# Check Homebrew.
brew --version

# Install a test package.
brew install hello

# Run the installed program.
hello

# Remove the test package.
brew uninstall hello
```

Expected output from `hello`:

```text
Hello, world!
```

Everything should work without asking for a password.

Testing with a non-administrator account is important because administrator accounts already have broader sudo privileges.

## Troubleshooting

| Problem | Solution |
|---|---|
| Password requested when running brew | Check group membership and log out/in again. |
| `not in the sudoers file` | Make sure the user belongs to `brewsters`. |
| `command not found: brew` | Run `source ~/.zshrc` or reopen Terminal. |
| Permission or working-directory errors | Run `cd ~` before running brew. |
| Renamed group but brew stopped working | Update the group name in `/etc/sudoers.d/homebrew`. |
| Cask installation fails | Temporarily give `brewadmin` administrator privileges. |

## Adding another user later

From your administrator account:

```bash
# Add the new user to the Homebrew group.
sudo dseditgroup -o edit -a NEWUSER -t user brewsters
```

Then log in as that user and add the two shell configuration lines from Step 6.

Log out and back in so the new group membership takes effect.

## Final configuration

- `brewadmin` is a standard macOS user.
- `brewadmin` owns `/opt/homebrew`.
- Only members of `brewsters` can use the shared Homebrew setup.
- Users can install and uninstall packages without administrator privileges.
- Users cannot use this sudoers rule to execute arbitrary commands as `brewadmin`.

---

# Optional: Copy Homebrew-installed fonts to another user

Homebrew installs fonts into the Homebrew owner's personal Fonts directory. Other macOS users won't automatically see those fonts.

You can copy them using `/Users/Shared` as a temporary transfer location.

The following example installs JetBrainsMono Nerd Font for `bob` only.

Run these commands from `bob`'s Terminal.

### 1. Copy the fonts to the shared folder

```bash
# Create a temporary shared folder and copy the font files.
su - brewadmin -c 'mkdir -p /Users/Shared/jbfonts && cp ~/Library/Fonts/JetBrainsMono*.ttf /Users/Shared/jbfonts/ && chmod -R a+rX /Users/Shared/jbfonts'
```

Enter `brewadmin`'s password when requested.

### 2. Install the fonts for bob

```bash
# Create bob's personal Fonts directory.
mkdir -p ~/Library/Fonts

# Copy the fonts into it.
cp /Users/Shared/jbfonts/*.ttf ~/Library/Fonts/
```

### 3. Remove the temporary files

```bash
# Delete the temporary shared folder.
su - brewadmin -c 'rm -r /Users/Shared/jbfonts'
```

### 4. Select the font in Terminal

1. Quit Terminal completely using **⌘Q**.
2. Reopen Terminal.
3. Open **Settings → Profiles → Text**.
4. Select **JetBrainsMono Nerd Font Mono**.

### If the font files cannot be found

Check whether Homebrew actually installed the font:

```bash
su - brewadmin -c 'eval "$(/opt/homebrew/bin/brew shellenv)"; brew list --cask font-jetbrains-mono-nerd-font'
```

If the files aren't in `~/Library/Fonts`, the font may have been installed somewhere else.

---

## Important notes

- This guide assumes Apple Silicon. On Intel Macs, Homebrew normally lives in `/usr/local` instead of `/opt/homebrew`. Adjust the paths accordingly.
- If you rename `brewsters`, update the sudoers rule too.
- The font-copying example is optional and unrelated to the shared Homebrew permissions.
- This setup is intended for a trusted group of users. The permitted `brew` command can install packages and execute installation scripts, so membership should not be granted indiscriminately. Sudoers command restrictions should not be treated as a general-purpose sandbox for untrusted users.
