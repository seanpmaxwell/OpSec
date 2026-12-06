// Portable Firefox settings - copied into the profile at every launch.
// --- Cache in RAM only (small profile, fewer USB writes)
user_pref("browser.cache.disk.enable", false);
user_pref("browser.cache.memory.enable", true);
// --- Stay logged in: never clear cookies/site data on close
user_pref("privacy.sanitize.sanitizeOnShutdown", false);
user_pref("privacy.clearOnShutdown.cookies", false);
user_pref("privacy.clearOnShutdown_v2.cookiesAndStorage", false);
// --- No telemetry, studies or crash report uploads
user_pref("datareporting.healthreport.uploadEnabled", false);
user_pref("datareporting.policy.dataSubmissionEnabled", false);
user_pref("toolkit.telemetry.enabled", false);
user_pref("toolkit.telemetry.unified", false);
user_pref("app.shield.optoutstudies.enabled", false);
user_pref("app.normandy.enabled", false);
user_pref("browser.crashReports.unsubmittedCheck.autoSubmit2", false);
user_pref("browser.discovery.enabled", false);
user_pref("browser.newtabpage.activity-stream.telemetry", false);
user_pref("browser.newtabpage.activity-stream.feeds.telemetry", false);
user_pref("browser.newtabpage.activity-stream.showSponsored", false);
user_pref("browser.newtabpage.activity-stream.showSponsoredTopSites", false);
user_pref("browser.urlbar.suggest.quicksuggest.sponsored", false);
// --- Less background network chatter
user_pref("network.prefetch-next", false);
user_pref("network.dns.disablePrefetch", true);
user_pref("dom.security.https_only_mode", true);
// --- Do not store passwords in Firefox (logins live in cookies). Set true if you want it.
user_pref("signon.rememberSignons", false);
// --- Quiet startup, open your start page
user_pref("browser.aboutwelcome.enabled", false);
user_pref("browser.shell.checkDefaultBrowser", false);
user_pref("datareporting.policy.firstRunURL", "");
user_pref("browser.startup.homepage_override.mstone", "ignore");
user_pref("browser.startup.homepage", "https://example.com");
user_pref("browser.startup.page", 1);
// --- Write session state less often (fewer writes)
user_pref("browser.sessionstore.interval", 60000);
// --- Downloads: straight to the folder set by the launcher, no prompt
user_pref("browser.download.useDownloadDir", true);
user_pref("browser.download.folderList", 2);
user_pref("browser.download.always_ask_before_handling_new_types", false);
// --- Keep data off the host computer
// Notifications: shown inside Firefox, not sent to the desktop (which may keep a history on disk)
user_pref("alerts.useSystemBackend", false);
// Never use the desktop's helper programs (portals): they run outside the RAM folder
// and record recent files in the host's home folder
user_pref("widget.use-xdg-desktop-portal.file-picker", 0);
user_pref("widget.use-xdg-desktop-portal.mime-handler", 0);
user_pref("widget.use-xdg-desktop-portal.open-uri", 0);
user_pref("widget.use-xdg-desktop-portal.location", 0);
// Downloads are saved only, never opened in host apps (they'd leave recent-file lists/thumbnails)
user_pref("browser.download.forbid_open_with", true);
user_pref("pdfjs.disabled", false);
// DNS over HTTPS only, so the host's DNS never sees which sites you visit.
// Off by default: it can break hotel/café Wi-Fi login pages and local network names.
// user_pref("network.trr.mode", 3);
// Don't start the computer's text-to-speech service (speech-dispatcher) for websites:
// it's a program outside the RAM folder, and pages would pass it text to read aloud
user_pref("media.webspeech.synth.enabled", false);
