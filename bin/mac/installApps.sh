#!/bin/bash

echo "Installing apps from brew cask"

installed_casks=$(brew list --cask) || exit 1

function install_cask() {
  local cask_name=$1
  shift
  local app_name
  for app_name in "$@"; do
    if [ -d "/Applications/$app_name.app" ] || [ -d "$HOME/Applications/$app_name.app" ]; then
      echo "$app_name is already installed in Applications."
      return
    fi
  done

  if grep -Fxq -- "$cask_name" <<< "$installed_casks"; then
    echo "$cask_name is already installed via Homebrew Cask."
  else
    echo "Installing $cask_name..."
    brew install --cask "$cask_name"
  fi
}

install_cask "google-chrome" "Google Chrome"
install_cask "onedrive" "OneDrive"
install_cask "iterm2" "iTerm"
install_cask "karabiner-elements" "Karabiner-Elements"
install_cask "bettertouchtool" "BetterTouchTool"
install_cask "krisp" "krisp"
install_cask "visual-studio-code" "Visual Studio Code"
install_cask "slack" "Slack"
install_cask "alfred" "Alfred 6" "Alfred 5"
install_cask "wavebox" "Wavebox"
install_cask "p4v" "p4v"
install_cask "finicky" "Finicky"
install_cask "cursor" "Cursor"
install_cask "linear-linear" "Linear"
install_cask "meetingbar" "MeetingBar"
install_cask "snagit" "Snagit"
install_cask "tailscale" "Tailscale"
install_cask "orbstack" "Orbstack"
install_cask "bitwarden" "Bitwarden"
install_cask "hiddenbar" "Hidden Bar"

# Graveyard
# install_cask "inkdrop" "Inkdrop"
# install_cask "dash" "Dash"
# install_cask "choosy" "Choosy"
