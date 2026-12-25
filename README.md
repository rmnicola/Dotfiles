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
setup/             # retired Bash modules, kept as reference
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

### New machine

On a fresh Omarchy install:

```sh
git clone -b desktop https://github.com/rmnicola/Dotfiles ~/Documents/Dotfiles
curl -fsSLO https://raw.githubusercontent.com/rmnicola/rn-setup/main/install.sh
bash install.sh
~/.local/bin/rn-setup           # shows each root command before running it
```

Reboot, then the parts that never go into a repository:

```sh
rn-agenda-contas                    # Google accounts, signing in through Evolution
rn-agenda-contas --padrao Inteli    # account for new events
rn-setup apply --only bitwarden     # password typed by the controller chord
rn-setup apply --only aircon        # LG sign-in
```

- TV: copy `config/rn-pad-tv/config.json` to `~/.config/rn-pad-tv/config.json`
  and fill in its MAC address, then accept the pairing on the TV.
- Bluetooth devices are paired by hand.
- By hand for now: Steam and `gamescope`, Hydra
  (`omarchy pkg aur add hydra-launcher-bin`), LACT, and the Emby add-on in Kodi.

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
