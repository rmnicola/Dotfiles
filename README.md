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
setup/             # retired Bash modules, until rn-setup covers hardware
tests/             # automated tests for setup logic
links.manifest     # explicit mapping: config/<source> -> $HOME/<target>
xdg-exceptions.txt # dot entries allowed directly in $HOME
```

## Setup

Done by [`rn-setup`](https://github.com/rmnicola/rn-setup), which reads
`links.manifest` from this checkout. There is no setup script here.

```sh
rn-setup                        # interactive
rn-setup plan
rn-setup apply --only links
rn-setup apply --only aircon    # LG sign-in of the air conditioner plugin
```

## XDG policy

- Only `~/.config`, `~/.local`, and `~/.cache` should be standard directories in `$HOME`.
- The login shell is bash (Omarchy default); its home dotfiles are documented
  exceptions in `xdg-exceptions.txt`. (An opt-in Zsh config lives in
  `config/zsh/` but is not wired up by default.)
- Shared environment lives in `config/uwsm/env.d/20-user`, sourced by UWSM
  (Hyprland session) and the shell.
- Remaining dot entries are documented, tested exceptions in `xdg-exceptions.txt`.

## Tests

```sh
./tests/run.sh
```
