# 04. Firefox settings (`user.js`)

The launcher copies `linux/user.js` into the profile every launch, so edit it **there**, not in Firefox's settings. Copy the file below to `linux/user.js`:

**File: [scripts/user.js](scripts/user.js)**. Copy it to `linux/user.js` on the stick.

## What each group is for

| Group | Purpose |
|---|---|
| Cache | No disk cache; memory only. Fewer USB writes, nothing cached on the stick. |
| Stay logged in | `sanitizeOnShutdown=false` and cookies kept: the whole point of the project. |
| Telemetry/studies | Off, so Firefox doesn't phone home with data about you. |
| Network chatter | No prefetching; HTTPS-only mode on. |
| Passwords | `signon.rememberSignons=false`: logins live in cookies. Set `true` if you want Firefox's password manager (it will be inside the encrypted profile). |
| Startup | No welcome pages; opens your start page. **Change `browser.startup.homepage`.** Note: starting on the homepage means *session cookies* (no expiry) are dropped on close, as normal. Sites that give a real expiry stay logged in. |
| Sessionstore | Fewer writes. |
| Downloads | Straight to the stick's `Downloads/`, no prompt. |
| Keep data off the host | The leak fixes found in testing: system notification backend off (some desktops keep a notification history on disk); desktop portals off (their helper programs run outside the RAM folder and record recent files); "open with host app" forbidden (host apps leave thumbnails and recent-file lists); text-to-speech off (starts a host service). |
| DNS over HTTPS | Commented out. `network.trr.mode=3` hides site names from the host's DNS but breaks café/hotel login pages and local names. Uncomment if you want it. |

The "keep data off the host" lines came from the security review and from leaks found in testing; see [09](09-findings-and-fixes.md) for which was which.
