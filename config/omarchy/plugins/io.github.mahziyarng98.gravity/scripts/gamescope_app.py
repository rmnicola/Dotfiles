#!/usr/bin/env python3
"""Resolve a gamescope window to the desktop entry it is actually running.

Hyprland only ever sees one outer window of class "gamescope"; the game
inside is invisible to the compositor, so Gravity's window-open counter
would record a useless "gamescope" blob with no entry to rank. The
identity is still recoverable from the process tree:

  resolve  the newest gamescope process's command (after its "--") matched
           against desktop entries' Exec lines. A NoDisplay entry that
           matches (e.g. a generic "<runner> run" shim) defers to a visible
           entry declaring the same StartupWMClass, when one exists.
  watch    games launched *inside* an already-open gamescope (Steam Big
           Picture spawns a nested gamescope per game; Hyprland sees
           nothing) appear as new Steam appids in the gamescope process
           tree -- a compatdata/<appid> path or a steamapps/common/<dir>
           path among descendant cmdlines/environments. Each new appid
           that has a steam://rungameid/<appid> desktop entry is recorded
           once per appearance via `omarchy-shell gravity-usage record`.

Usage: gamescope_app.py resolve|watch   (resolve prints a desktop id or "")
"""
import os
import re
import shlex
import subprocess
import sys
import time
from pathlib import Path

PROC = Path("/proc")
POLL_SECONDS = 2.0


# --------------------------------------------------------------------- /proc

def read_cmdline(pid):
    try:
        raw = (PROC / str(pid) / "cmdline").read_bytes()
    except OSError:
        return []
    return [p.decode("utf-8", "surrogateescape") for p in raw.split(b"\0") if p]


def read_environ(pid):
    try:
        raw = (PROC / str(pid) / "environ").read_bytes()
    except OSError:
        return ""
    return raw.replace(b"\0", b" ").decode("utf-8", "surrogateescape")


def read_stat(pid):
    """(ppid, starttime) for pid, or (0, 0). comm may contain spaces/parens,
    so parse from the last ')' onward (starttime is field 22 overall)."""
    try:
        text = (PROC / str(pid) / "stat").read_text()
    except OSError:
        return 0, 0
    rest = text[text.rindex(")") + 2:].split()
    try:
        return int(rest[1]), int(rest[19])
    except (IndexError, ValueError):
        return 0, 0


def snapshot():
    """pid -> {ppid, start, argv} for every readable process."""
    out = {}
    try:
        names = os.listdir(PROC)
    except OSError:
        return out
    for name in names:
        if not name.isdigit():
            continue
        pid = int(name)
        ppid, start = read_stat(pid)
        out[pid] = {"ppid": ppid, "start": start, "argv": read_cmdline(pid)}
    return out


def is_gamescope(pid, info):
    argv = info.get("argv") or []
    if not argv:
        return False
    base = os.path.basename(argv[0])
    if base == "gamescopereaper":
        return False
    if base == "gamescope":
        return True
    # A shell-script wrapper shows up as "<shell> <path>/gamescope ...".
    if base in ("bash", "sh", "dash") and len(argv) > 1 and os.path.basename(argv[1]) == "gamescope":
        return True
    try:
        exe = os.readlink(PROC / str(pid) / "exe")
    except OSError:
        return False
    return os.path.basename(exe) == "gamescope"


def newest_gamescope(procs):
    best = None
    for pid, info in procs.items():
        if is_gamescope(pid, info) and (best is None or info["start"] > procs[best]["start"]):
            best = pid
    return best


def descendant_pids(root, procs):
    children = {}
    for pid, info in procs.items():
        children.setdefault(info["ppid"], []).append(pid)
    seen = []
    stack = [root]
    visited = {root}
    while stack:
        cur = stack.pop()
        seen.append(cur)
        for child in children.get(cur, []):
            if child not in visited:
                visited.add(child)
                stack.append(child)
    return seen


# ------------------------------------------------------------------ entries

def application_dirs():
    dirs = []
    data_home = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local" / "share")
    dirs.append(data_home / "applications")
    for base in (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":"):
        if base:
            dirs.append(Path(base) / "applications")
    out = []
    for d in dirs:
        if d not in out:
            out.append(d)
    return out


def parse_desktop(path):
    entry = {"id": path.stem, "name": "", "exec": "", "icon": "",
             "startupwmclass": "", "nodisplay": False}
    section = None
    try:
        lines = path.read_text(errors="replace").splitlines()
    except OSError:
        return entry
    for line in lines:
        line = line.strip()
        if line.startswith("["):
            section = line.strip("[]")
            continue
        if section != "Desktop Entry" or "=" not in line:
            continue
        key, value = line.split("=", 1)
        key = key.strip()
        value = value.strip()
        # Localized keys (Name[pt_BR]) only fill in what the plain key lacks.
        base = key.split("[")[0]
        if base == "Name" and (key == "Name" or not entry["name"]):
            entry["name"] = value
        elif key == "Exec" and not entry["exec"]:
            entry["exec"] = value
        elif key == "Icon" and not entry["icon"]:
            entry["icon"] = value
        elif key == "StartupWMClass":
            entry["startupwmclass"] = value
        elif key == "NoDisplay":
            entry["nodisplay"] = value.lower() == "true"
    return entry


def load_entries():
    """Desktop entries, first (user) dir winning per id."""
    entries = {}
    for directory in application_dirs():
        try:
            paths = sorted(directory.glob("*.desktop"))
        except OSError:
            continue
        for path in paths:
            entry = parse_desktop(path)
            entries.setdefault(entry["id"], entry)
    return entries


# ----------------------------------------------------------------- matching

def exec_tokens(exec_str):
    try:
        tokens = shlex.split(exec_str or "")
    except ValueError:
        tokens = (exec_str or "").split()
    # Drop desktop field codes and leading VAR=value assignments.
    tokens = [t for t in tokens if not re.fullmatch(r"%[fFuUdDnNickm]", t)]
    while tokens and re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*=.*", tokens[0]):
        tokens.pop(0)
    # uwsm-app -- <real command>, same unwrapping as a gamescope "--".
    if tokens and os.path.basename(tokens[0]) in ("uwsm-app", "gamescope") and "--" in tokens:
        tokens = tokens[tokens.index("--") + 1:]
    return tokens


def inner_tokens(entry):
    """The command an entry actually runs: after any gamescope "--" wrapper."""
    return exec_tokens(entry.get("exec", ""))


def tokens_match(want, have):
    """want = the gamescope child's argv; have = an entry's inner argv.
    Binary and first positional argument must agree (flags are free)."""
    if not want or not have:
        return False
    if os.path.basename(want[0]) != os.path.basename(have[0]) and want[0] != have[0]:
        return False
    want_pos = [t for t in want[1:] if not t.startswith("-")]
    have_pos = [t for t in have[1:] if not t.startswith("-")]
    if have_pos and want_pos and have_pos[0] != want_pos[0]:
        return False
    return True


def resolve_argv(inner, entries):
    """Desktop id for a gamescope child argv, or "" when nothing matches."""
    if not inner:
        return ""
    joined = " ".join(inner)
    m = re.search(r"rungameid/(\d+)", joined)
    if m:
        hit = entry_for_appid(m.group(1), entries)
        if hit:
            return hit
    matches = [e for e in entries.values() if tokens_match(inner, inner_tokens(e))]
    if not matches:
        return ""
    # Visible beats NoDisplay; among equals, the longest Exec is the most
    # specific claim on this exact command line.
    matches.sort(key=lambda e: (e["nodisplay"], -len(e["exec"]), e["id"]))
    chosen = matches[0]
    if chosen["nodisplay"] and chosen["startupwmclass"]:
        wm = chosen["startupwmclass"].lower()
        siblings = sorted(
            e["id"] for e in entries.values()
            if not e["nodisplay"] and e["startupwmclass"].lower() == wm
        )
        if siblings:
            return siblings[0]
    return chosen["id"]


# -------------------------------------------------------------------- steam

def steam_roots():
    roots = []
    data_home = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local" / "share")
    for root in (data_home / "Steam", Path.home() / ".steam" / "steam"):
        if root not in roots:
            roots.append(root)
    return roots


def installdir_appids():
    """steamapps installdir -> appid, from appmanifests ({} when absent)."""
    out = {}
    for root in steam_roots():
        apps_dir = root / "steamapps"
        try:
            manifests = list(apps_dir.glob("appmanifest_*.acf"))
        except OSError:
            continue
        for manifest in manifests:
            try:
                text = manifest.read_text(errors="replace")
            except OSError:
                continue
            app = re.search(r'"appid"\s+"(\d+)"', text)
            inst = re.search(r'"installdir"\s+"([^"]+)"', text)
            if app and inst:
                out[inst.group(1)] = app.group(1)
    return out


def appids_in_blob(blob, installdirs):
    found = set(re.findall(r"compatdata/(\d+)", blob))
    for directory in re.findall(r"steamapps/common/([^/\s]+)", blob):
        if directory in installdirs:
            found.add(installdirs[directory])
    return found


def entry_for_appid(appid, entries):
    needle = "rungameid/" + appid
    for entry in entries.values():
        if needle in entry.get("exec", ""):
            return entry["id"]
    return ""


def tree_blob(root, procs):
    parts = []
    for pid in descendant_pids(root, procs):
        info = procs.get(pid)
        if not info:
            continue
        parts.append(" ".join(info["argv"]))
        parts.append(read_environ(pid))
    return "\n".join(parts)


# --------------------------------------------------------------------- modes

def cmdline_call(args):
    exe = "omarchy-shell"
    for directory in (os.environ.get("PATH") or "").split(":"):
        if directory and (Path(directory) / exe).is_file():
            exe = str(Path(directory) / exe)
            break
    else:
        fallback = Path.home() / ".local" / "bin" / "omarchy-shell"
        if fallback.is_file():
            exe = str(fallback)
    try:
        subprocess.run([exe] + args, timeout=15,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except (OSError, subprocess.SubprocessError):
        pass


def do_resolve():
    procs = snapshot()
    pid = newest_gamescope(procs)
    if pid is None:
        print("")
        return 0
    argv = procs[pid]["argv"]
    inner = argv[argv.index("--") + 1:] if "--" in argv else argv[1:]
    print(resolve_argv(inner, load_entries()))
    return 0


def state_dir():
    base = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local" / "state")
    return base / "omarchy" / "gravity"


def do_watch():
    procs = snapshot()
    pid = newest_gamescope(procs)
    if pid is None:
        return 0
    lock = state_dir() / f"gamescope-watch-{pid}.lock"
    try:
        lock.parent.mkdir(parents=True, exist_ok=True)
        fd = os.open(lock, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
        os.close(fd)
    except OSError:
        return 0  # a watcher for this gamescope is already running
    entries = load_entries()
    installdirs = installdir_appids()
    active = set()
    try:
        while (PROC / str(pid)).exists():
            procs = snapshot()
            if pid not in procs:
                break
            appids = appids_in_blob(tree_blob(pid, procs), installdirs)
            for appid in sorted(appids - active):
                desktop_id = entry_for_appid(appid, entries)
                if not desktop_id:
                    # The shortcut may have been created after we started.
                    entries = load_entries()
                    installdirs = installdir_appids()
                    desktop_id = entry_for_appid(appid, entries)
                if desktop_id:
                    cmdline_call(["gravity-usage", "record", desktop_id])
            active = appids
            time.sleep(POLL_SECONDS)
    finally:
        try:
            lock.unlink()
        except OSError:
            pass
    return 0


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in ("resolve", "watch"):
        print("usage: gamescope_app.py resolve|watch", file=sys.stderr)
        return 2
    return do_resolve() if sys.argv[1] == "resolve" else do_watch()


if __name__ == "__main__":
    sys.exit(main())
