# AGENTS.md — Dotfiles repo

Repo-specific instructions for coding agents. Global system rules in
`~/.agents/AGENTS.md` still apply.

## Workflow

- Work on the appropriate machine branch (`desktop` now; `laptop` later). Do not
  push experimental changes directly to `main`.
- Keep machine-specific overrides separate from the common base so they can be
  split cleanly into `main` later.
- Test first, then commit: run `./tests/run.sh`, `./setup.sh --dry-run`, and any
  command-specific checks before declaring a change done.
- Every manual system change should be represented in this repo (config file,
  manifest entry, or setup module).

## Conventions

- Configs live under `config/` and are linked by `links.manifest`.
- Setup scripts are Bash with `set -euo pipefail`, idempotent, and respect
  `DRY_RUN=1`. Back up any collision before replacing it.
- Never hardcode `/home/<user>`; use `$HOME` or XDG variables.
- Follow XDG: config in `~/.config`, data in `~/.local/share`, state in
  `~/.local/state`, cache in `~/.cache`. Do not add new dot entries to `$HOME`;
  changes to `xdg-exceptions.txt` need a reason.
- Do not store secrets or runtime state in the repo.
