#!/bin/bash

set -e

# Legacy fresh-Mac bootstrap. Do not merge a clone into an active home checkout.
if [ -e "$HOME/.git" ] || [ -L "$HOME/.git" ]; then
    echo "Home already has a Git checkout. Use installApps.sh or docs/initial-machine-setup.md instead." >&2
    exit 1
fi
if [ -e "$HOME/HomeDir" ] || [ -L "$HOME/HomeDir" ]; then
    echo "HomeDir already exists. Review it before running the legacy bootstrap." >&2
    exit 1
fi

echo "Setting up Mac..."

echo "Installing Xcode Command Line Tools..."
xcode-select --install

echo "Cloning HomeDir..."
cd "$HOME"
git clone git@github.com:benbernard/HomeDir.git
cd HomeDir
git submodule init
git submodule update
cd ..
# Don't overwrite existing home files or apply the clone's directory metadata.
rsync -av --ignore-existing --omit-dir-times --no-perms --no-owner --no-group HomeDir/ .

# Install Homebrew
echo "Installing Homebrew..."
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

BIN_DIR="$HOME/bin/mac"
echo "Running brew-installs.sh"
"$BIN_DIR/brew-installs.sh"

# This must happen after pam_reattach is installed by brew
echo "Setup sudo to use touch id, this may need your password..."
# sudo sed -i bak '1 i\
# auth sufficient pam_tid.so
# ' /etc/pam.d/sudo
sudo sh -c 'cat <<EOF > /etc/pam.d/sudo_local
# sudo_local: local config file which survives system update and is included for sudo
# uncomment following line to enable Touch ID for sudo
auth     optional     /opt/homebrew/lib/pam/pam_reattach.so  ignore_ssh
auth     sufficient   pam_tid.so
EOF'

echo "Installing Apps"
"$BIN_DIR/installApps.sh"

# Must run after cursor / vscode install
echo "Running setupDefaults.sh"
"$BIN_DIR/setupDefaults.sh"

# Install fonts
echo "Installing fonts..."
cd "$HOME/submodules/fonts"
./install.sh

echo 'Setup Zsh'
NEW_ZSH=/opt/homebrew/bin/zsh
if ! grep -Fxq "$NEW_ZSH" /etc/shells; then
    echo "Adding ${NEW_ZSH} to /etc/shells"
    echo "$NEW_ZSH" | sudo tee -a /etc/shells
fi
chsh -s "$NEW_ZSH"

echo Installing VimPlug
sh -c 'curl -fLo "${XDG_DATA_HOME:-$HOME/.local/share}"/nvim/site/autoload/plug.vim --create-dirs \
       https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim'

echo Installing pynvim
/usr/bin/python3 -m pip install pynvim

echo Installing fzf
"$HOME/submodules/fzf/install" --completion --key-bindings --no-update-rc

echo "Installing event script"
mkdir "$HOME/Library/Application Scripts/leits.MeetingBar"
cd "$HOME/Library/Application Scripts/leits.MeetingBar"
ln -s "$HOME/bin/eventStartScript.scpt" .
cd

echo "================================================================================"
echo "========================== Interactive Section!      ==========================="
echo "================================================================================"
echo
echo "I'm going to run p10k configure, answer yes to installing fonts"
# Run with zsh so that we can get the modern evironment
echo "% p10k configure"
zsh -c 'p10k configure'


echo
echo "Now loggin into gh"
echo "% gh auth login"
zsh -c 'gh auth login'

echo
echo "Installing copilot extension"
echo '% gh extension install github/gh-copilot'
zsh -c 'gh extension install github/gh-copilot'

echo "================================================================================"
echo "========================== POST INSTALL INSTRUCTIONS ==========================="
echo "================================================================================"

cat <<EOF

Karabiner, BetterTouchTool, and Alfred settings are restored separately.
See docs/initial-machine-setup.md under "Personal App Restore".

Chrome:
1. Be sure to setup both chrome profiles, name one 'Work' and one 'Home', then
   alfred should work

Finicky:
1. Start it, make sure meetings load correctly (may need to look at
   ../openMeetAndUrl.mjs for node version)

MeetingBar:
1. Start it, sync mac calendar, make sure new notifications work
2. You may need to save an event start script with the contents of
   ~/bin/eventStartScript.scpt

DONE!
EOF

# echo "1. Re-save iterm2 window profile, otherwise you'll startin in /"


echo "Done!"
