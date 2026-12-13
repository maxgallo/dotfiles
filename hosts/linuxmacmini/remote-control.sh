#!/bin/bash
# Claude Remote Control, always on: one chat per folder in the Claude app (iOS / claude.ai/code),
# each a systemd user service that starts at boot and restarts if it stops. Run from the repo root:
#   ./hosts/linuxmacmini/remote-control.sh
# Edit `folders` below and run it again to add or drop one. Sessions run in auto mode (only risky actions ask).
#
# Each folder must be trusted first: run `claude` in it once and answer Yes. Linger lets the
# services run while nobody is logged in (needs sudo once).
source ./utils/confirm.sh
source ./utils/config.sh
source ./utils/log.sh

# Folders in ~/github/maxgallo, one service each
folders="folio welcometorome-website dotfiles"

host_folder="$dotfiles_folder/hosts/linuxmacmini"
unit_dir="$HOME/.config/systemd/user"
template="claude-remote-control@.service"

running_instances() {
    systemctl --user list-units --all --plain --no-legend 'claude-remote-control@*' | awk '{print $1}'
}

if [ "$1" == "--remove" ] || [ "$1" == "-r" ]; then
    confirm "Are you sure you want to stop and remove every Claude Remote Control service?" || exit

    for unit in $(running_instances); do
        systemctl --user disable --now "$unit"
    done
    rm -f "$unit_dir"/default.target.wants/claude-remote-control@*.service "$unit_dir"/claude-remote-control@*.service
    systemctl --user daemon-reload

    echo "Kept: linger (sudo loginctl disable-linger $USER to turn it off)"
    exit
fi

logStep "Checking each folder exists and is trusted by Claude"
for folder in $folders; do
    path="$HOME/github/maxgallo/$folder"
    if [ ! -d "$path" ]; then
        echo "missing: $path" && exit 1
    fi
    trusted=$(jq -r --arg p "$path" '.projects[$p].hasTrustDialogAccepted // false' ~/.claude.json 2>/dev/null)
    if [ "$trusted" != "true" ]; then
        echo "not trusted yet: run \`cd $path && claude\`, answer Yes, /exit, then run this again" && exit 1
    fi
done
echo "ok: $folders"

logStep "Enabling linger (services run while nobody is logged in)"
if [ "$(loginctl show-user "$USER" -p Linger --value)" == "yes" ]; then
    echo "already on"
else
    sudo loginctl enable-linger "$USER"
fi

logStep "Symlinking $template"
mkdir -p "$unit_dir"
ln -sfn "$host_folder/$template" "$unit_dir/$template"
systemctl --user daemon-reload

logStep "Stopping services for folders no longer listed"
for unit in $(running_instances); do
    name=${unit#claude-remote-control@}; name=${name%.service}
    if ! echo " $folders " | grep -q " $name "; then
        systemctl --user disable --now "$unit"
    fi
done

logStep "Starting one service per folder"
for folder in $folders; do
    systemctl --user enable --now "claude-remote-control@$folder.service"
done
for folder in $folders; do
    echo "$folder: $(systemctl --user is-active "claude-remote-control@$folder.service")"
done
