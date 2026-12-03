# Installing Third-Party Apps on macOS 27 Behind a Firewall (Using LuLu and iRightMouse)

## Introduction

This tutorial shows you how to install a third-party Mac app while a firewall keeps an eye on what it does online. We'll use two tools:

- **LuLu**, a free, open-source firewall. It asks you before any app on your Mac connects to the internet.
- **iRightMouse Pro**, a paid Mac App Store app that makes Finder's right-click menu work more like Windows. On Windows you can right-click in a folder and choose **New** to create a file or folder on the spot. macOS doesn't offer new files there, and iRightMouse Pro adds that. It's the example app we'll install.

It's written for anyone on macOS 27. You don't need to have used Terminal or a firewall before. You'll type one Terminal command, and we'll walk through it.

## What you'll need

- A Mac running macOS 27.
- An internet connection and an Apple Account signed in to the App Store.
- About $9.99 for iRightMouse Pro (a one-time payment, with no in-app purchases).
- Your Mac's admin password, for approving LuLu during setup.
- About 20 minutes.

## Step 1: Download LuLu and check it's genuine

LuLu is made by Objective-See. Download it from the Objective-See website, which also publishes a "SHA-256 hash" for each version. A hash is a long string of letters and numbers that works like a fingerprint for the file. If your download's fingerprint matches the published one, you know the file hasn't been tampered with.

1. Download the latest LuLu `.dmg` file from the Objective-See website into your **Downloads** folder.
2. Open **Terminal**. Press **Command + Space**, type `Terminal`, and press **Return**.
3. Type this command and press **Return**:

   ```bash
   shasum -a 256 ~/Downloads/LuLu*.dmg
   ```

4. Compare the long string Terminal prints with the hash on the Objective-See website for the same version number.

If they match exactly, you're good to go. If they don't, delete the file and download it again.

> **Heads up:** Make sure you compare against the hash for the version you actually downloaded. Hashes for older versions won't match.

> **Extra check:** After you install LuLu in Step 2, you can confirm Apple recognises it as signed by Objective-See. Run `spctl -a -vv /Applications/LuLu.app` in Terminal. The output should say `accepted` and name **Objective-See, LLC** as the developer.

## Step 2: Install and set up LuLu

1. Double-click the LuLu `.dmg` file and run the installer inside.
2. macOS will ask you to approve a few things while LuLu sets itself up. The exact wording can change between versions, but these are the usual ones:
   - **System extension blocked:** click **Open System Settings**, go to **Privacy & Security**, and click **Allow** next to the Objective-See extension. Enter your password if asked. A system extension is a part of LuLu that runs deep inside macOS so it can see network traffic.
   - **"LuLu" would like to filter network content:** click **Allow**. LuLu can't do its job without this.
   - **Notifications:** allow them. LuLu uses them to show you its alerts.
3. LuLu's first-run welcome screen may offer **Allow Apple programs** and **Allow installed applications**. Both let those apps connect without asking you first. Turn them on for fewer alerts, or leave them off if you want to approve everything yourself. Apps you install later will still trigger alerts either way.
4. Open LuLu's settings and check these options:
   - **Passive Mode:** off. When it's on, LuLu stops asking you about new connections, which defeats the point.
   - **Block Mode:** off. When it's on, LuLu blocks everything that isn't already allowed, which can break normal apps.
   - **Allow Installed Applications:** check it matches what you chose on the welcome screen.

### If a "Netiquette" prompt appears

You may see a pop-up asking to let **Netiquette** find devices on your local network.

![macOS prompt asking to allow Netiquette to find devices on local networks, with Don't Allow and Allow buttons](assets/netiquette-local-network-prompt.png)

Don't worry. Netiquette is LuLu's own network monitor, and it comes inside the LuLu package. It's not something unexpected. You can safely click **Don't Allow**.

## Step 3: Install the example app

1. Open the **App Store** and search for **iRightMouse Pro**.
2. Check you've got the right listing. It's the one with "Pro" on the icon and a price, not the free version.

   ![App Store listing for iRightMouse Pro showing the $9.99 price, a 4.7 rating and the developer name](assets/irightmouse-pro-app-store-listing.png)

3. Click the price button and buy it.

> **Tip:** Pick the **Pro** version. The free iRightMouse has a yearly subscription inside it. Pro is a one-time payment.

A quick word on privacy labels: the App Store's "Data Not Collected" label is filled in by the developer. Apple doesn't check it. That's one good reason to have LuLu watching.

## Step 4: Block the app's internet connection in LuLu

The first time you open iRightMouse Pro, it tries to connect to **ipinfo.io**. That's a service that works out roughly where you are from your IP address. The app's right-click features don't need the internet, so you can block it.

1. Open **iRightMouse Pro** from your Applications folder.
2. A **LuLu Alert** pops up saying the app is connecting to ipinfo.io.
3. Click **Details & Options** to show more settings, if they aren't showing already.
4. Set **Rule Scope** to **Process**. This makes the rule apply to the whole app, not just this one address.
5. Set **Rule Duration** to **Always**. This makes the rule permanent, so LuLu won't ask again.
6. Click **Block**.

![LuLu alert showing iRightMouse Pro connecting to ipinfo.io, with Rule Scope set to Process and Rule Duration set to Always](assets/lulu-alert-window.png)

Because the scope is **Process**, this one rule blocks *all* of the app's connections, not just the one to ipinfo.io.

You can use the same approach for any new app. When a LuLu alert appears, ask yourself whether the app really needs the internet to do its job. If not, block it with **Process** and **Always**.

## Step 5: Turn on the Finder extension

iRightMouse Pro adds its menu to Finder through something called a **File Provider extension**. That's a small add-on that lets an app plug into Finder. You need to switch it on.

1. Open **System Settings**.
2. Go to **General**, then **Login Items & Extensions**.
3. Scroll down to **Extensions** -> **iRightMouse Pro**
4. Click the "i" info icon
3. Toggle **File Providers** to on.
5. Click **Done**.

![File Providers window in System Settings with the iRightMouse Pro switch turned on](assets/file-providers-irightmouse-on.png)

The developer has its own guide for this setting, translated from Chinese, if you'd like a second reference: [Download the Finder extension guide (PDF)](assets/vendor-guide-finder-extension.pdf). The section you need is "MacOS26". The rest covers older macOS versions.

## Step 6: Skip the login screen

iRightMouse Pro may show a login screen. It asks for a phone number with a **+86** (China) country code.

![iRightMouse Pro login screen asking for a +86 phone number and a password](assets/irightmouse-login-screen.png)

You don't need to log in. Just close the window. The right-click features work without an account.

## Step 7: Tidy up the app's settings (optional)

Open iRightMouse Pro and click **Toolbox** in the sidebar. This is where you choose which items show up in your right-click menu.

![iRightMouse Pro Toolbox settings with a list of menu items and checkboxes, plus a New Open in App button](assets/irightmouse-toolbox.png)

A couple of things worth knowing:

- **Grant Write Permission to Selected Files:** consider unticking this if you don't need it. Fewer permissions means less the app can change.
- **Unhide All Files / Hide All Files:** these hide or show *all* files, not just macOS's hidden system files. They don't work like the **Command + Shift + .** shortcut, so don't expect them to.

Updates come through the Mac App Store, just like any other App Store app.

## Step 8: Test it and double-check LuLu

1. Open a normal folder in Finder.
2. Right-click an empty spot in the window.
3. Check that the iRightMouse Pro options appear, then choose **New File** and pick a file type. A new, empty file should appear in the folder, just like on Windows.
4. Open **LuLu** from the menu bar and choose **Rules**.
5. Find **iRightMouse Pro** and check its rule still says **Block**.

![LuLu Rules window showing iRightMouse Pro with an any address, any port rule set to Block](assets/lulu-rules-app-blocked.png)

Keep an eye out for any new LuLu alerts from the app or its helper processes over the next few days. Block anything you weren't expecting.

## Troubleshooting

**The right-click menu doesn't show up in my Desktop or Documents folder.**
This happens if you sync your Desktop and Documents folders with iCloud, or keep files in OneDrive or Dropbox. macOS limits Finder extensions in those cloud folders. iRightMouse Pro has a separate menu for them:

1. Open iRightMouse Pro and go to **General**.
2. Turn on the option to show the menu in iCloud and OneDrive folders.
3. In a cloud folder, open the menu in one of three ways: hold a modifier key (**Command**, **Shift**, **Option** or **Control**) and right-click, click the middle mouse button, or tap with three fingers on the trackpad.

![iRightMouse Pro screen offering to enable its menu in cloud folders such as iCloud and OneDrive](assets/irightmouse-cloud-folder-prompt.png)

Turning this on also sets the app to open automatically when you log in. So skip it if you don't use cloud folders.

> **Heads up:** If you use the trackpad's three-finger drag feature, a three-finger tap may act like a normal click instead. Turn off three-finger drag if that happens.

The developer's translated guide has more detail: [Download the cloud folders guide (PDF)](assets/vendor-guide-cloud-folders.pdf).

**I'm not sure if a LuLu alert is safe.**
If the alert names a process you don't recognise, look it up before you click anything. As with Netiquette above, some unfamiliar names turn out to be part of software you've already installed.

## Wrap-up

That's it! You've checked and installed LuLu, installed a third-party app, blocked its internet access, and switched on its Finder extension. The same pattern works for any new app: install it, watch for LuLu alerts, and block anything the app doesn't need.

**See also:** a separate tutorial on making your own small app to show and hide hidden files from the right-click menu.
