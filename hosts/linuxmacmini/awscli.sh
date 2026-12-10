#!/bin/bash
# AWS CLI v2 from AWS's official installer, for this user only (no sudo for the CLI itself).
# Run from the repo root:
#   ./hosts/linuxmacmini/awscli.sh
# Run it again to update to the latest version.
#
# Installed in ~/.local/aws-cli, with aws and aws_completer linked into ~/.local/bin (on PATH
# for every shell, agents included). Tab completion is set in bash_aliases.
source ./utils/confirm.sh
source ./utils/log.sh

install_dir="$HOME/.local/aws-cli"
bin_dir="$HOME/.local/bin"
apt_packages="curl unzip"

if [ "$1" == "--remove" ] || [ "$1" == "-r" ]; then
    confirm "Are you sure you want to remove the AWS CLI? (~/.aws, with your credentials, is kept)" || exit

    echo "Removing $install_dir and the ~/.local/bin links"
    rm -rf "$install_dir"
    rm -f "$bin_dir/aws" "$bin_dir/aws_completer"
    echo "Kept: ~/.aws and apt packages ($apt_packages)"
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

logStep "Installing the AWS CLI"
download_dir=$(mktemp -d)
trap 'rm -rf "$download_dir"' EXIT
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-$(uname -m).zip" -o "$download_dir/awscliv2.zip" || exit 1
unzip -q "$download_dir/awscliv2.zip" -d "$download_dir" || exit 1
# --update replaces an existing install instead of failing on it
"$download_dir/aws/install" --install-dir "$install_dir" --bin-dir "$bin_dir" --update || exit 1
"$bin_dir/aws" --version
