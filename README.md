# Dotfiles

Personal configuration for Omarchy 4.6.1+ on two machines: **desktop** and **laptop**.

The repo stores only user-owned overrides and setup automation. Omarchy owns the
system defaults, themes, and runtime state; generated state stays under XDG
directories (`~/.config`, `~/.local/share`, `~/.local/state`, `~/.cache`).

## Branches

- `main` — common base shared by both machines (populated once `desktop` is stable).
- `desktop` — current work branch; desktop testing and desktop-specific overrides.
- `laptop` — created later from `main` for laptop-specific overrides.

Keep machine-specific changes in clearly separated files/commits so the common
base can be promoted to `main` cleanly.

## Layout

```text
config/            # user configs linked into ~/.config (or XDG state/cache)
setup/             # installer helpers and modules
scripts/           # one-off machine prep scripts (e.g. format Steam drive)
tests/             # automated tests for setup logic
links.manifest     # explicit mapping: config/<source> -> $HOME/<target>
xdg-exceptions.txt # dot entries allowed directly in $HOME
setup.sh           # entrypoint
```

## Setup

The setup is idempotent, supports dry-run, backs up collisions under
`~/.local/state/dotfiles/backups/<timestamp>/`, and verifies links, XDG hygiene,
and Zsh configuration.

```sh
./setup.sh --dry-run
./setup.sh                 # cleanup + links + Zsh module + verify
./setup.sh --only cleanup
./setup.sh --only links
./setup.sh --only zsh
./setup.sh --only verify
```

## XDG policy

- Only `~/.config`, `~/.local`, and `~/.cache` should be standard directories in `$HOME`.
- User shell configs live in `~/.config` (Zsh via `ZDOTDIR` set in `/etc/zsh/zshenv`).
- Zsh history goes to `~/.local/state/zsh/history`; completion cache to `~/.cache/zsh`.
- Shared environment lives in `config/uwsm/env.d/20-user`, sourced by both UWSM
  (Hyprland session) and Zsh.
- Remaining dot entries are documented, tested exceptions in `xdg-exceptions.txt`.

## Tests

```sh
./tests/run.sh
```
