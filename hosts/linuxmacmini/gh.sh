#!/bin/bash
# GitHub CLI (https://cli.github.com) from its latest release tarball, for this user only (no sudo).
# Run from the repo root:
#   ./hosts/linuxmacmini/gh.sh
# Run it again to update. Then log in once with `gh auth login` (pick SSH: the repos use it).
#
# Installed in ~/.local/gh, with gh linked into ~/.local/bin (on PATH for every shell, agents
# included). Tab completion is set in bash_aliases.
source ./utils/confirm.sh
source ./utils/log.sh

install_dir="$HOME/.local/gh"
bin_dir="$HOME/.local/bin"

if [ "$1" == "--remove" ] || [ "$1" == "-r" ]; then
    confirm "Are you sure you want to remove the GitHub CLI? (~/.config/gh, with your login, is kept)" || exit

    echo "Removing $install_dir and the ~/.local/bin link"
    rm -rf "$install_dir"
    rm -f "$bin_dir/gh"
    echo "Kept: ~/.config/gh (run 'gh auth logout' first to drop the login)"
    exit
fi

logStep "Finding the latest gh release"
case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64) arch=arm64 ;;
    *) echo "Unsupported architecture: $(uname -m)"; exit 1 ;;
esac
# /releases/latest redirects to /releases/tag/vX.Y.Z: no API call, so no rate limit
latest_url=$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/cli/cli/releases/latest) || exit 1
version=${latest_url##*/v}
if [ -x "$bin_dir/gh" ] && "$bin_dir/gh" --version | grep -q "gh version $version "; then
    echo "gh $version already installed"
    exit
fi
echo "gh $version"

logStep "Installing gh $version"
tarball="gh_${version}_linux_${arch}.tar.gz"
release_url="https://github.com/cli/cli/releases/download/v$version"
download_dir=$(mktemp -d)
trap 'rm -rf "$download_dir"' EXIT
curl -fsSL "$release_url/$tarball" -o "$download_dir/$tarball" || exit 1
curl -fsSL "$release_url/gh_${version}_checksums.txt" -o "$download_dir/checksums.txt" || exit 1
(cd "$download_dir" && grep " $tarball\$" checksums.txt | sha256sum --check --quiet) || { echo "Checksum mismatch"; exit 1; }
tar -xzf "$download_dir/$tarball" -C "$download_dir" || exit 1
rm -rf "$install_dir"
mv "$download_dir/gh_${version}_linux_${arch}" "$install_dir"
mkdir -p "$bin_dir"
ln -sfn "$install_dir/bin/gh" "$bin_dir/gh"
"$bin_dir/gh" --version | head -1

if ! "$bin_dir/gh" auth status > /dev/null 2>&1; then
    echo "Not logged in yet: run 'gh auth login'"
fi
