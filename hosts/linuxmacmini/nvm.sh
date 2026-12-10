#!/bin/bash
# Node through nvm (https://github.com/nvm-sh/nvm), latest LTS as the default. Run from the repo root:
#   ./hosts/linuxmacmini/nvm.sh
# Run it again to update nvm and pick up a newer LTS.
#
# nvm lives in ~/.nvm and is loaded by bash_aliases in interactive shells. Agents and scripts
# don't load bash_aliases, so node/npm/npx are also linked into ~/.local/bin (on PATH for every
# shell) through ~/.nvm/current, which nvm moves on every `nvm use` (NVM_SYMLINK_CURRENT).
source ./utils/confirm.sh
source ./utils/log.sh

nvm_dir="$HOME/.nvm"
linked_bins="node npm npx corepack"

if [ "$1" == "--remove" ] || [ "$1" == "-r" ]; then
    confirm "Are you sure you want to remove nvm and every Node version it installed?" || exit

    echo "Removing $nvm_dir and the ~/.local/bin links"
    rm -rf "$nvm_dir"
    for bin in $linked_bins; do rm -f ~/.local/bin/$bin; done
    exit
fi

logStep "Installing nvm"
if [ -d "$nvm_dir/.git" ]; then
    git -C "$nvm_dir" fetch --tags --quiet || exit 1
else
    git clone --quiet https://github.com/nvm-sh/nvm.git "$nvm_dir" || exit 1
fi
# Latest release tag, not master (nvm's own manual install does the same)
latest_tag=$(git -C "$nvm_dir" describe --abbrev=0 --tags --match "v[0-9]*" "$(git -C "$nvm_dir" rev-list --tags --max-count=1)")
git -C "$nvm_dir" -c advice.detachedHead=false checkout --quiet "$latest_tag" || exit 1
echo "nvm $latest_tag"

logStep "Installing the latest Node LTS as the default"
export NVM_DIR="$nvm_dir" NVM_SYMLINK_CURRENT=true
source "$nvm_dir/nvm.sh"
nvm install --lts --latest-npm || exit 1
nvm alias default 'lts/*'
nvm use default > /dev/null

logStep "Linking $linked_bins into ~/.local/bin"
mkdir -p ~/.local/bin
for bin in $linked_bins; do
    [ -e "$nvm_dir/current/bin/$bin" ] && ln -sfn "$nvm_dir/current/bin/$bin" ~/.local/bin/$bin
done
echo "node $(~/.local/bin/node --version), npm $(~/.local/bin/npm --version)"
