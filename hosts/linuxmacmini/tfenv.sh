#!/bin/bash
# Terraform through tfenv (https://github.com/tfutils/tfenv), latest release as the default.
# Run from the repo root:
#   ./hosts/linuxmacmini/tfenv.sh
# Run it again to update tfenv and pick up a newer Terraform. A project pins its own version
# with a .terraform-version file, which tfenv picks up on its own (`tfenv install` reads it).
#
# tfenv lives in ~/.tfenv; its terraform and tfenv wrappers are linked into ~/.local/bin,
# which is on PATH for every shell, agents included.
source ./utils/confirm.sh
source ./utils/log.sh

tfenv_dir="$HOME/.tfenv"
apt_packages="git curl unzip"

if [ "$1" == "--remove" ] || [ "$1" == "-r" ]; then
    confirm "Are you sure you want to remove tfenv and every Terraform version it installed?" || exit

    echo "Removing $tfenv_dir and the ~/.local/bin links"
    rm -rf "$tfenv_dir"
    rm -f ~/.local/bin/tfenv ~/.local/bin/terraform
    echo "Kept: apt packages ($apt_packages)"
    exit
fi

logStep "Installing apt packages"
missing=""
for package in $apt_packages; do
    dpkg -s "$package" > /dev/null 2>&1 || missing="$missing $package"
done
if [ -n "$missing" ]; then
    sudo apt-get update && sudo apt-get install -y $missing || exit 1
else
    echo "already installed:$(printf ' %s' $apt_packages)"
fi

logStep "Installing tfenv"
if [ -d "$tfenv_dir/.git" ]; then
    git -C "$tfenv_dir" pull --ff-only --quiet || exit 1
else
    git clone --quiet --depth=1 https://github.com/tfutils/tfenv.git "$tfenv_dir" || exit 1
fi
mkdir -p ~/.local/bin
ln -sfn "$tfenv_dir/bin/tfenv" ~/.local/bin/tfenv
ln -sfn "$tfenv_dir/bin/terraform" ~/.local/bin/terraform
~/.local/bin/tfenv --version

logStep "Installing the latest Terraform as the default"
~/.local/bin/tfenv install latest || exit 1
~/.local/bin/tfenv use latest
~/.local/bin/terraform version
