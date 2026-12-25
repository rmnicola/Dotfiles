# AGENTS.md — Dotfiles repo

Repo-specific instructions for coding agents. Global system rules in
`~/.agents/AGENTS.md` still apply.

## Workflow

- Work on the appropriate machine branch (`desktop` now; `laptop` later). Do not
  push experimental changes directly to `main`.
- Keep machine-specific overrides separate from the common base so they can be
  split cleanly into `main` later.
- Test first, then commit: run `./tests/run.sh`, `rn-setup plan`, and any
  command-specific checks before declaring a change done.
- Every manual system change should be represented in this repo (config file,
  manifest entry) or as a step of `rn-setup`, the only setup engine
  (Go, `~/Documents/rn-setup`). Do not add setup scripts to this repo.

## Conventions

- Configs live under `config/` and are linked by `links.manifest`.
- `setup/` holds the retired Bash modules, kept only until the ones without an
  `rn-setup` step (`hardware`) are ported. Do not extend them.
- Never hardcode `/home/<user>`; use `$HOME` or XDG variables.
- Follow XDG: config in `~/.config`, data in `~/.local/share`, state in
  `~/.local/state`, cache in `~/.cache`. Do not add new dot entries to `$HOME`;
  changes to `xdg-exceptions.txt` need a reason.
- Do not store secrets or runtime state in the repo.
