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
