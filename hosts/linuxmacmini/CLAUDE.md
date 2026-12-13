# This machine is set up from a dotfiles repo

Linked to `~/.claude/CLAUDE.md` by `hosts/linuxmacmini/install.sh`, so every Claude Code session on
this machine reads it, wherever it starts.

This machine (a Debian mac mini server) is configured by scripts in
`~/github/maxgallo/dotfiles/hosts/linuxmacmini/`. Treat that folder as the source of truth for what
is installed system-wide.

## Before installing anything machine-wide

Covers apt packages, language runtimes and version managers, global CLI tools (`npm -g`, `pip
--user`, `curl | sh` installers), systemd services, and edits to files in `/etc` or to dotfiles in
`$HOME`:

1. Look in `~/github/maxgallo/dotfiles/hosts/linuxmacmini/` first (`ls`, then read the header of
   the scripts). The tool may already be installed by one of them, or have a script that sets it up.
2. **Don't install it ad hoc.** Add it to the matching script, or write a new one beside them, and
   run that. Follow the repo's conventions: run from the repo root, source `./utils/*.sh`, a header
   comment saying what it does, idempotent so a re-run is safe, and a `--remove` / `-r` flag that
   undoes it after `confirm`.
3. Tell the user which script you changed. Don't commit unless asked.

Exception: setup that serves one project only, such as a Linux user for someone who edits that
project, lives in that project's own (private) repository, in its `scripts/`, and is described in
its CLAUDE.md. Look there too before assuming something on this machine is unmanaged.

If the request is urgent or the script would be overkill, ask the user instead of skipping this.

Project-local installs (`npm install` inside a project, a Python venv, `terraform init`) are fine
anywhere: they don't touch the machine.

## Already managed

- **Node**: nvm (`nvm.sh`), in `~/.nvm`. Don't `apt install nodejs` or use another Node installer.
  Use `nvm install <version>` / an `.nvmrc` for a project version.
- **Terraform**: tfenv (`tfenv.sh`), in `~/.tfenv`. Don't install terraform from apt or
  HashiCorp's repo. Use a `.terraform-version` file to pin a project version.
- **AWS CLI**: v2 from AWS's installer (`awscli.sh`), in `~/.local/aws-cli`. Don't use apt, pip
  or snap for it. Re-run the script to update.
- **GitHub CLI**: gh from its release tarball (`gh.sh`), in `~/.local/gh`. Don't add GitHub's apt
  repo. Re-run the script to update.
- `~/.local/bin` is on PATH for every shell: node, npm, npx, terraform, tfenv, aws and gh are
  linked there. `~/.bash_aliases` is only loaded by interactive shells, so don't rely on it from
  scripts or agents.
- **Claude Remote Control**: one always-on chat per folder in the Claude app (`remote-control.sh`),
  as systemd user services `claude-remote-control@<folder>` from `claude-remote-control@.service`,
  in auto permission mode, with linger on. Folders (in `~/github/maxgallo`): folio,
  welcometorome-website, dotfiles. To add or drop one, edit `folders` in the script and re-run it; a
  new folder must be trusted first (`claude` in it once). Check with `systemctl --user status
  'claude-remote-control@*'`.
- **Wifi**: NetworkManager, on the 5 GHz network (`wifi-5g.sh`) with the 2.4 GHz one as the fallback (`wifi.sh`). A
  watchdog (`wifi-watchdog.sh`) reconnects when the router stops answering, then reloads the driver,
  then **reboots the machine** after about 20 minutes, at most once every 6 hours. Before working on
  the network, pause it with `sudo systemctl stop wifi-watchdog.timer`, and start it again after.
