git add -A;

git add -A && git commit -F - <<'EOF'
Fix factual errors and add shared-Homebrew security guidance

Homebrew guide:
- Add a "Security risks of a shared Homebrew" section explaining how
  members of brewsters can reach other users through shared binaries,
  the risk to the admin account, and a table of tools not to install
  through the shared Homebrew (git, openssh, gnupg, shells, password
  managers, cloud CLIs, browsers, anything run with sudo)
- Append /opt/homebrew/bin to the end of PATH so root-owned macOS tools
  take priority over brewadmin-owned ones
- Add prerequisites for creating brewadmin and installing Homebrew
- Correct the claim that users can't run arbitrary commands as brewadmin

Other tutorials:
- Terminology: fix the flatpak sandbox command, clarify PGP and when
  Proton Mail is end-to-end encrypted, fix typos
- Google: rename Gemini Apps Activity to Keep Activity, note the 72-hour
  retention, separate AI Mode from Gemini, soften "completely erased"
- Privacy stack: rewrite the VeraCrypt entry, correct Tails and ThinkPad
  details, fix product name capitalization
- Windows 11: fix the title and remove leftover conversational text
- LuLu: add an optional code-signature check with spctl
EOF

git push;
