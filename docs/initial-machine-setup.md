# Initial Machine Setup

This is an agent runbook for setting up a new Mac from an old Mac without
Migration Assistant. It is based on the 2026 transfer captured in
`transfer.md`, but written as a reusable procedure rather than an execution log.

The goal is not a perfect byte-for-byte clone. The goal is to make the target
machine usable quickly, preserve local working state, and leave a clear audit
trail for what still needs GUI validation.

## Personal App Restore

For a personal move that only needs Karabiner, BetterTouchTool, and Alfred,
use this section. Do not copy entire workspaces, browser profiles, `~/Library`,
or cloud-storage trees. Keep app backups private and outside HomeDir. The
broader migration below is a historical reference, not a prerequisite.

On the target, install only the apps that are missing. Check `/Applications`,
`~/Applications`, and `brew list --cask` before running any of these:

```bash
brew install --cask karabiner-elements
brew install --cask bettertouchtool
brew install --cask alfred
```

The [Alfred cask](https://formulae.brew.sh/cask/alfred) installs Alfred 6.
If Alfred 5 is already installed, handle the upgrade explicitly rather than
using the install helper to add a second copy. `bin/mac/installApps.sh` is a
broader app inventory, not required for this restore; it does not restore
preferences.

### Karabiner-Elements

1. On the source, privately back up the active `~/.config/karabiner/karabiner.json`
   and the custom rules in `~/.config/karabiner/assets/complex_modifications/`.
   Use **Settings → Misc → Open config folder** to confirm the live location.
2. On the target, open Karabiner once and follow its macOS permission prompts.
   Back up any existing target profile, then deliberately restore the reviewed
   `karabiner.json` and the needed custom rule files into the target config
   folder. Verify that the expected profile is selected and the active devices
   have **Modify events** enabled where needed.
3. If the restored profile already contains **Mouse thumb grid to BTT Buttons
   10–21**, do not add it again. If starting with a fresh profile, follow the
   [mouse thumb-grid setup](dotfiles-and-app-configs.md#mouse-thumb-grid--bettertouchtool)
   to enable the tracked rule once. After restoring BTT, test that mouse thumb
   `8` registers as **Button 17** in BTT while keyboard `8` still types `8`.

### BetterTouchTool

1. Use the saved full backup ZIP and verify its checksum against the restore
   guide kept with it. Keep it private: a full backup may include licenses,
   logs, clipboard history, and scripted actions. If only some presets are
   appropriate for the target, use reviewed [individual presets](https://docs.folivora.ai/docs/configuration/presets/) instead.
2. Preserve any existing target settings first. In BTT choose **Help → Import
   FULL BetterTouchTool Backup From Zip File** and select the ZIP itself. If
   the command is missing, install a version that supports full ZIP import.
3. Grant the permissions BTT requests, confirm the expected presets are active,
   and test a favorite gesture and the Karabiner mouse mapping above.

### Alfred 6

1. Use **Alfred Preferences → Advanced → Syncing** on the source to confirm the
   active package. For this setup, it is
   `~/OneDrive/config_content_backups/Alfred/Alfred.alfredpreferences`. Use that
   bundle, not a default local package or an older backup. Confirm it is fully
   synced and accessible from a personal device, and review the workflows before
   restoring the package to a personal Mac.
2. On the target, make the reviewed bundle available offline. In Alfred 6, activate
   Powerpack if needed, then open **Preferences → Advanced → Syncing → Set
   preferences folder…**. Select the folder containing `Alfred.alfredpreferences`
   (the `Alfred` folder, not the package), then let Alfred restart. See the
   [Alfred syncing instructions](https://www.alfredapp.com/help/advanced/sync/).
3. Verify Alfred's main hotkey and run the workflows you actually use. Check
   that their helper scripts, CLI dependencies, and required permissions are
   available on the target; seeing the workflow names is not enough.

## Operating Model

Use two machine roles:

- Source: the old Mac that already has the desired state.
- Target: the new Mac being set up.

Prefer staged, resumable work:

1. Bootstrap the target enough for SSH, Git, Homebrew, and `rsync`.
2. Temporarily enable passwordless sudo on both machines for the active admin
   user.
3. Snapshot source state and generate transfer artifacts.
4. Install packages and apps on the target.
5. Restore tracked dotfiles and submodules.
6. Restore separate workspaces and app state with scoped `rsync` passes.
7. Validate shell, tmux, terminal fonts, URL routing, notifications, and key
   apps.
8. Remove temporary passwordless sudo.

Do not treat this as a blind recursive copy. Broad home-directory copies are
slow, noisy, and dangerous on macOS because protected Apple data stores and
File Provider folders frequently reject SSH writes.

## Historical Bootstrap References

The old `bin/mac/setupMac.sh` flow is a reference, not the personal restore
strategy. It is for a fresh home, refuses an existing home Git checkout, and
copies only missing files from its clone. It does not copy app preferences from
OneDrive or Mackup. Don't run it blindly: it still changes system defaults and
login settings. Borrow from it only when a specific step is useful.

Useful historical files:

- `bin/mac/setupMac.sh`: old end-to-end setup script. Good for remembering
  categories of setup work, but stale as an execution path.
- `bin/mac/brew-installs.sh`: Homebrew package inventory reference.
- `bin/mac/installApps.sh`: older app install helper.
- `bin/mac/setupDefaults.sh`: macOS defaults and preferences reference.
- `.gitmodules`: submodule inventory.
- `.mackup.cfg` and `.mackup/`: older Mackup configuration; treat as legacy
  unless the user explicitly asks to revive it.

Useful lessons from the old script:

- Install CLT, Homebrew, shell/editor dependencies, fonts, and fzf early.
- Initialize submodules before relying on prompt, shell, tmux, or plugin state.
- Set `/opt/homebrew/bin/zsh` as the login shell only after it exists and is in
  `/etc/shells`.
- Restore app-specific state deliberately; old OneDrive backup paths may not
  exist and should not be assumed.
- Configure Touch ID sudo after `pam-reattach` is installed.
- Run interactive auth setup such as GitHub, Copilot, cloud CLIs, and app
  licenses as validation work, not as unattended bootstrap.

Known rot to avoid:

- The script assumes a fresh clone flow that may not match the current checked
  out home directory.
- It has machine/user path assumptions.
- It uses stale manual post-install instructions for apps and browser profiles.
- It changes system files and login shell state, so individual commands need to
  be reviewed before reuse.

Submodules include shell/editor/tooling dependencies such as Oh My Zsh, fzf,
fonts, fast syntax highlighting, tmux plugins, and personal helper repos.

Useful commands:

```bash
git submodule status
git submodule update --init --recursive
```

Avoid broad searches inside submodules unless the task targets one directly.

## First Facts To Collect

Collect these before copying anything substantial:

```bash
hostname
sw_vers
uname -m
df -h
xcode-select -p 2>/dev/null || true
brew --prefix 2>/dev/null || true
git -C /Users/benbernard status --short --branch 2>/dev/null || true
git -C /Users/benbernard/site status --short --branch 2>/dev/null || true
```

On the target, also find the current LAN address and confirm SSH:

```bash
ifconfig | grep inet
ssh TARGET_IP 'hostname; sw_vers; id; sudo -n true && echo sudo_ok || echo sudo_needs_auth'
```

Record facts in a transfer log before doing destructive or long-running work.

## Temporary Passwordless Sudo

Agents need independent sudo access on both source and target for app bundles,
system config, ownership-preserving copies, and protected install paths. Use a
temporary sudoers drop-in, then remove it during cleanup.

This is intentionally a temporary setup. It is broader than normal day-to-day
sudo policy and should not survive the migration.

### Install The Drop-In

Run once on each machine as the active admin user. The command requires one
manual admin authentication on that machine.

```bash
sudo grep -q '^#includedir /private/etc/sudoers.d' /etc/sudoers
USER_NAME="$(id -un)"
TMP_SUDOERS="/tmp/99-agent-temp-nopasswd"
cat > "$TMP_SUDOERS" <<EOF
$USER_NAME ALL=(ALL) NOPASSWD: ALL
EOF
chmod 0440 "$TMP_SUDOERS"
sudo mkdir -p /etc/sudoers.d
sudo cp "$TMP_SUDOERS" /etc/sudoers.d/99-agent-temp-nopasswd
sudo chown root:wheel /etc/sudoers.d/99-agent-temp-nopasswd
sudo chmod 0440 /etc/sudoers.d/99-agent-temp-nopasswd
sudo visudo -cf /etc/sudoers
sudo -k
sudo -n true
rm -f "$TMP_SUDOERS"
```

If the agent cannot complete the first authenticated `sudo` on the source
machine, ask the user to run the block locally. Do not ask for or capture the
password.

For the target over SSH, keep the bootstrap readable. Create the sudoers file
locally, copy it to the target, then use one interactive remote sudo step:

```bash
TARGET=TARGET_IP
USER_NAME="benbernard"
TMP_SUDOERS="/tmp/99-agent-temp-nopasswd"
cat > "$TMP_SUDOERS" <<EOF
$USER_NAME ALL=(ALL) NOPASSWD: ALL
EOF
chmod 0440 "$TMP_SUDOERS"
scp "$TMP_SUDOERS" "$TARGET:/tmp/99-agent-temp-nopasswd"
ssh -tt "$TARGET" 'sudo grep -q "^#includedir /private/etc/sudoers.d" /etc/sudoers && sudo mkdir -p /etc/sudoers.d && sudo cp /tmp/99-agent-temp-nopasswd /etc/sudoers.d/99-agent-temp-nopasswd && sudo chown root:wheel /etc/sudoers.d/99-agent-temp-nopasswd && sudo chmod 0440 /etc/sudoers.d/99-agent-temp-nopasswd && sudo visudo -cf /etc/sudoers && sudo -k && sudo -n true'
ssh "$TARGET" 'rm -f /tmp/99-agent-temp-nopasswd'
rm -f "$TMP_SUDOERS"
```

If the remote sudo prompt cannot be handled through the agent session, stop
being clever: ask the user to paste the local install block into a target
terminal once, then continue over SSH.

### Verify Before Long Runs

Verify independently on both machines:

```bash
sudo -k
sudo -n true
```

If this fails, do not start app-bundle or system-state transfers. Fix sudo
first, or every protected copy will fail partway through.

### Remove The Drop-In

At the end of setup, remove the temporary sudoers entry on both machines:

```bash
sudo rm -f /etc/sudoers.d/99-agent-temp-nopasswd
sudo visudo -cf /etc/sudoers
sudo -k
sudo -n true && echo "ERROR: passwordless sudo still active" || echo "passwordless sudo removed"
```

After removing it, configure normal Touch ID sudo if desired:

```bash
brew install pam-reattach
cat > /tmp/sudo_local.touchid <<'EOF'
# sudo_local: local config file which survives system update and is included for sudo
# uncomment following line to enable Touch ID for sudo
auth     optional     /opt/homebrew/lib/pam/pam_reattach.so  ignore_ssh
auth     sufficient   pam_tid.so
EOF
cat /tmp/sudo_local.touchid | /usr/libexec/authopen -c -m 0444 -w /etc/pam.d/sudo_local
rm -f /tmp/sudo_local.touchid
```

`pam_reattach` is needed for Ghostty/tmux workflows because `pam_tid.so` alone
can fall back to password prompts when sudo is not attached to the GUI session.
The `ignore_ssh` option skips GUI reattachment in probable SSH sessions.

## Source Snapshot

Create inventories and patch files before copying:

```bash
mkdir -p /tmp/mac-transfer-logs
brew tap > /tmp/transfer-brew-taps.txt
brew list --formula > /tmp/transfer-brew-formulae.txt
brew list --cask > /tmp/transfer-brew-casks.txt
brew services list > /tmp/transfer-brew-services.txt
brew bundle dump --describe --force --file /tmp/Brewfile.transfer
ls -1 /Applications > /tmp/transfer-applications.txt
ls -1 ~/Applications > /tmp/transfer-user-applications.txt
launchctl print "gui/$(id -u)" > /tmp/transfer-user-launchctl.txt
git -C /Users/benbernard status --porcelain=v1 > /tmp/home-status.txt
git -C /Users/benbernard diff > /tmp/home-uncommitted.patch
git -C /Users/benbernard/site status --porcelain=v1 > /tmp/site-status.txt
git -C /Users/benbernard/site diff > /tmp/site-uncommitted.patch
```

Do not print `.env` files, tokens, keychains, or other secrets into logs. Copy
secret-bearing files as files, not as pasted text.

## Target Bootstrap

On the target:

```bash
sudo xcode-select --reset || true
xcode-select -p || true
```

If Command Line Tools are missing, install them through the GUI or
`softwareupdate`. Then install Homebrew and core tools:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$(/opt/homebrew/bin/brew shellenv)"
brew update
brew install git rsync zsh
```

Copy SSH material before private GitHub clones:

```bash
RSYNC=/opt/homebrew/bin/rsync
TARGET=TARGET_IP
"$RSYNC" -aAXN --protect-args ~/.ssh/ "$TARGET:/Users/benbernard/.ssh/"
ssh "$TARGET" 'chmod 700 ~/.ssh; chmod 600 ~/.ssh/* 2>/dev/null || true; chmod 644 ~/.ssh/*.pub 2>/dev/null || true'
ssh "$TARGET" 'ssh -T git@github.com || true'
```

## GitHub CLI And API Auth

Do not assume GitHub is healthy just because SSH cloning works. During the
2026 move, `ssh -T git@github.com` worked while `gh auth status` had a stale
token, which made org-wide API work return public-only or fail outright.

Install `gh` early if the Brewfile has not done it yet:

```bash
brew install gh
```

Verify three separate GitHub surfaces on the target:

```bash
ssh -T git@github.com || true
gh auth status
gh api user --jq '{login, id}'
```

Expected state:

- `ssh -T git@github.com` authenticates as the right GitHub user. It may exit
  non-zero because GitHub does not provide shell access; read the message.
- `gh auth status` shows the active account with enough access for normal work
  across private repos, org metadata, PRs, issues, Actions, and package
  workflows. Do not intentionally create a narrow token for this machine.
- `gh api user` returns the expected login.

If `gh auth status` reports an invalid or missing token, fix it interactively.
The agent can run the command, but the user must complete the browser/device
auth prompt:

```bash
gh auth refresh -h github.com
```

If refresh cannot recover the token, do a fresh login:

```bash
gh auth login -h github.com
```

Do not paste tokens into conversations or logs. If GitHub asks for SSO
authorization, complete that in the browser and rerun the affected access
check.

Codex's GitHub connector is separate from local `gh`. If connector-backed
GitHub tools return `UNAUTHORIZED`, `Reauthentication required`, or
`oauth_token_response_invalid`, reauthenticate the GitHub connector in Codex.
That does not imply local `gh` is broken, and fixing `gh` does not refresh the
connector.

## Home Repo And Submodules

For a fresh target only, restore the tracked home repo before copying large
untracked state. The `git reset --hard` below overwrites tracked changes; don't
run it on an existing home checkout.

```bash
ssh "$TARGET" 'cd /Users/benbernard && git init && git remote add origin git@github.com:benbernard/HomeDir.git 2>/dev/null || true'
ssh "$TARGET" 'cd /Users/benbernard && git fetch origin master && git reset --hard origin/master'
ssh "$TARGET" 'cd /Users/benbernard && git submodule update --init --recursive'
```

If submodule metadata breaks after later copies, sync `.git/modules/` from the
source without deleting target-only metadata, then rerun `git status`.

## Skillshare CLI, Skills, And Agents

Skillshare is not just copied dot-state. Install the CLI explicitly, then
verify the source repo and sync state. The 2026 transfer copied enough state for
some skills to appear, but missed the executable until it was installed
manually.

Install the tool:

```bash
brew install skillshare
command -v skillshare
skillshare --version
```

Expected local layout:

- Config: `~/.config/skillshare/config.yaml`
- Skill source repo: `~/submodules/skillshare-skills`
- Agent source: `~/.config/skillshare/agents`
- Primary skill targets:
  - `~/.claude/skills`
  - `~/.codex/skills`
  - `~/.cursor/skills`
  - `~/.config/opencode/skills`
  - `~/.agents/skills`

The config should point at the repo source, not at an old
`~/.config/skillshare/skills` directory:

```bash
sed -n '1,80p' ~/.config/skillshare/config.yaml
git -C ~/submodules/skillshare-skills status --short --branch
git -C ~/submodules/skillshare-skills remote -v
```

Then sync and validate:

```bash
skillshare sync --json
skillshare status --json
skillshare doctor --json
```

Healthy enough for a migrated machine:

- `skillshare doctor --json` has `errors: 0`.
- Source reports `~/submodules/skillshare-skills`.
- No broken symlinks.
- No skill sync drift.
- The source repo is clean and has the expected GitHub remote.

Do not blindly force-sync agents. `skillshare doctor` may report agent drift
when a target has local overrides, and `skillshare sync agents --force` can
overwrite those edits. Inspect first:

```bash
skillshare diff agents --stat --no-tui
skillshare sync agents --dry-run
```

If OpenCode slash commands are generated from Skillshare, make sure the helper
reads the configured Skillshare source rather than assuming the legacy
`~/.config/skillshare/skills` path:

```bash
sync-skills-to-opencode --dry-run
```

If the dry run proposes command changes, review them before writing. It is
normal for ignored or blacklisted Skillshare entries to be skipped.

## Package And App Install

Use the generated Brewfile, but filter known skips before running it. During the
2026 transfer, `visual-studio-code` and `warp` were intentionally excluded.

```bash
grep -Ev 'cask "(visual-studio-code|warp)"' /tmp/Brewfile.transfer > /tmp/Brewfile.transfer.filtered
scp /tmp/Brewfile.transfer.filtered "$TARGET:/tmp/Brewfile.transfer"
ssh "$TARGET" 'eval "$(/opt/homebrew/bin/brew shellenv)"; brew bundle --file /tmp/Brewfile.transfer'
```

Only start services that are actually wanted. The source transfer only had
MySQL started.

## Rsync Defaults

Use Homebrew `rsync` and run major copies independently with logs:

```bash
TARGET=TARGET_IP
RSYNC=/opt/homebrew/bin/rsync
RSYNC_REMOTE=/opt/homebrew/bin/rsync
RSYNC_BASE=("$RSYNC" -aAXN --human-readable --info=progress2 --stats --partial --append-verify --protect-args)
RSYNC_TEXT=("$RSYNC" -aAXN --human-readable --info=progress2 --stats --partial --append-verify --protect-args --compress --compress-choice=zstd)
```

Use `RSYNC_TEXT` for mostly text config. Use `RSYNC_BASE` for apps, browser
profiles, media, archives, and dependency trees. Do not add `-H` globally.
Do not use `--fileflags` unless the target `rsync` supports it.

For protected app bundles or `/Library` paths, use sudo on both sides:

```bash
sudo "${RSYNC_BASE[@]}" --rsync-path="sudo $RSYNC_REMOTE" /Applications/Foo.app "$TARGET:/Applications/" \
  2>&1 | tee /tmp/mac-transfer-logs/app-Foo.log
```

## Copy Order

Use this order unless there is a concrete reason to deviate:

1. `site/` fast pass.
2. Active `repos/` fast pass.
3. Remaining `repos/` fast pass.
4. Browser profile state.
5. Selected app state from `Library/Application Support` and
   `Library/Preferences`.
6. Language/runtime state such as `.bun`, `.cargo`, `.rustup`, `.npm`, `.nvm`,
   `.yarn`, `.gem`, `.gradle`, `.rbenv`, `.pyenv`, and `.cache/uv`.
7. Top-level dot-state and ignored config not covered by the tracked home repo.
8. Dependency/build/cache completion pass where rebuilds are slower or less
   reliable than copying.
9. Non-hidden home folders, excluding `Library`, `repos`, `site`,
   OneDrive/CloudStorage, and `OrbStack`.

First passes should exclude rebuildable heavyweight folders:

```text
node_modules/
.next/
.turbo/
.cache/
dist/
build/
target/
.venv/
.gradle/
.terraform/
logs/
```

Copy `.env` and other ignored local files as files, but do not open or print
their contents.

## Ownership Audit

After copying dot-state, run a bounded ownership audit before declaring shell
or editor setup healthy. The 2026 transfer exposed a concrete failure here:
`~/.config/nvim/tmp` and `~/.config/nvim/tmp/RCSFiles` arrived root-owned after
sudo/editor activity, which caused saves to report:

```text
E828: Cannot open undo file for writing
rcsvers.vim: Permission denied
```

Classic Vim also had a root-owned `~/.viminfo`, which can break history/state
writes. `.ssh` had a related transfer problem: ownership was correct, but
runtime directories such as `~/.ssh/agent` and `~/.ssh/temp` had mode `600`,
which made them non-traversable. These are local runtime files, not valuable
portable config.

Do not copy or preserve these paths as source-of-truth state:

```text
~/.config/nvim/tmp/
~/.local/state/nvim/nvim.log
~/.viminfo
~/.ssh/agent/
~/.ssh/temp/
```

Repair pattern on the target:

```bash
mv ~/.config/nvim/tmp ~/.config/nvim/tmp.root-owned-transfer-$(date +%Y%m%d%H%M%S) 2>/dev/null || true
mkdir -p ~/.config/nvim/tmp/RCSFiles
chmod 700 ~/.config/nvim/tmp ~/.config/nvim/tmp/RCSFiles
rm -f ~/.local/state/nvim/nvim.log
sudo chown "$(id -un):staff" ~/.viminfo 2>/dev/null || rm -f ~/.viminfo
```

Repair SSH ownership and permissions explicitly instead of relying on a broad
home-directory `chown`:

```bash
chown -R "$(id -un):staff" ~/.ssh
chmod 700 ~/.ssh
find ~/.ssh -maxdepth 1 -type d -exec chmod 700 {} \;
chmod 600 ~/.ssh/config ~/.ssh/authorized_keys ~/.ssh/known_hosts ~/.ssh/known_hosts.old 2>/dev/null || true
find ~/.ssh -maxdepth 1 -type f \( -name 'id_*' -o -name '*.key' \) ! -name '*.pub' -exec chmod 600 {} \;
find ~/.ssh -maxdepth 1 -type f -name '*.pub' -exec chmod 644 {} \;
rm -f ~/.ssh/.DS_Store
```

If `~/.ssh/agent` contains socket files, remove only stale sockets. Check
current use first:

```bash
printf 'SSH_AUTH_SOCK=%s\n' "$SSH_AUTH_SOCK"
lsof -U 2>/dev/null | rg "$HOME/.ssh/agent|$SSH_AUTH_SOCK"
find ~/.ssh/agent -maxdepth 1 -type s -exec ls -l {} \; 2>/dev/null
```

Then verify with bounded scans. Keep these scoped; do not recurse blindly
through `repos/`, `site/`, `Library`, or dependency trees:

```bash
find ~/.config ~/.local ~/.cache ~/.claude ~/.codex ~/.aws ~/.docker ~/.gnupg \
  -xdev \( -path "$HOME/.codex/worktrees" -o -path "$HOME/.codex/sessions" \
  -o -path "$HOME/.cache/go-build" -o -path "$HOME/.cache/pip" \
  -o -path "$HOME/.cache/uv" \) -prune -o ! -user "$(id -un)" \
  -exec stat -f '%Su:%Sg %OLp %Sp %N' {} \;

find "$HOME" -xdev -maxdepth 2 \
  \( -path "$HOME/Library" -o -path "$HOME/repos" -o -path "$HOME/site" \
  -o -path "$HOME/node_modules" -o -path "$HOME/.Trash" \) -prune \
  -o ! -user "$(id -un)" -exec stat -f '%Su:%Sg %OLp %Sp %N' {} \;

find ~/.ssh -maxdepth 3 -exec stat -f '%Su:%Sg %OLp %Sp %N' {} \;
```

If `nvim` is part of the setup, run a real save test:

```bash
TEST="$HOME/codex-nvim-permission-test"
RCS="$HOME/.config/nvim/tmp/RCSFiles/codex-nvim-permission-test,_Users_benbernard"
UNDO="$HOME/.config/nvim/tmp/%Users%benbernard%codex-nvim-permission-test"
rm -f "$TEST" "$RCS" "$UNDO"
nvim --headless "$TEST" +'set nomore' +'call setline(1, "permission test")' +write +qa
ls -l "$TEST" "$RCS" "$UNDO"
rm -f "$TEST" "$RCS" "$UNDO"
```

## Special Cases

OneDrive:

- Do not rsync OneDrive synced folders, CloudStorage provider folders, or sync
  databases.
- Install and sign into OneDrive on the target.
- Validate with `fileproviderctl` and GUI state.

Photos, Photo Booth, TCC, and protected Apple stores:

- Expect SSH writes to fail even with sudo.
- Treat failures under Apple privacy-protected paths as GUI/privacy validation,
  not as ordinary rsync misses.

Chrome and other live apps:

- A live-copy first pass is useful, but final session fidelity requires closing
  the app and running a small delta.

OrbStack:

- Copy state only after quitting OrbStack, or let it recreate state if that is
  cleaner.

## Validation

Run on the target:

```bash
zsh -lc 'echo $SHELL; command -v brew git rg fd jq gh bun node go pyenv rbenv fnm tmux nvim codex claude'
zsh -lc 'ben-scripts | head'
zsh -lc 'ic --help >/dev/null'
zsh -lc 'tmux -V'
zsh -lc 'git -C ~ status --short --branch'
zsh -lc 'git -C ~/site status --short --branch'
zsh -lc 'brew services list'
```

Interactive checks:

- Open Ghostty and confirm the Nerd Font prompt renders correctly.
- Confirm zsh startup, PATH, tmux keys, and nested tmux behavior.
- Open Cursor and confirm settings/extensions enough to work.
- Open Chrome and confirm profiles, extensions, and Finicky routing.
- Open MeetingBar and trigger a dry test.
- For Karabiner, BetterTouchTool, and Alfred, use the checks in [Personal App
  Restore](#personal-app-restore).
- Open OrbStack and confirm Docker CLI works.
- Run the GitHub CLI/API checks above; re-auth `gh` and the Codex GitHub
  connector separately if needed.
- Refresh `gcloud`, `aws`, and other expiring credentials.

## Final Cleanup

Before declaring the migration done:

1. Remove temporary passwordless sudo from both machines.
2. Confirm `sudo -n true` fails after `sudo -k`.
3. Configure Touch ID sudo if desired.
4. Remove temporary transfer bundles and logs that contain machine state.
5. Record unresolved GUI/TCC/license items in the transfer log.
6. Check `git status --short --branch` in `/Users/benbernard`, `site/`, and
   any repo touched during the setup.
