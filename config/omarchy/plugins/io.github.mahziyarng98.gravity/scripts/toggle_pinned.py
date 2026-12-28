#!/usr/bin/env python3
"""Toggle a window class in Gravity's `pinned` setting in shell.json.

Usage: toggle_pinned.py <class>   (idempotent toggle; atomic write)
Pinned apps always hold a ring slot regardless of launch count; the
remaining slots fill by rank. The shell hot-reloads shell.json.
"""
import json
import os
import sys
from pathlib import Path

WIDGET_ID = "io.github.mahziyarng98.gravity"


def main():
    if len(sys.argv) != 2 or not sys.argv[1].strip():
        print("usage: toggle_pinned.py <class>", file=sys.stderr)
        return 2
    cls = sys.argv[1].strip()
    cfg_home = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    path = cfg_home / "omarchy" / "shell.json"
    data = json.loads(path.read_text())
    entry = None
    layout = data.get("bar", {}).get("layout", {})
    for items in layout.values():
        if isinstance(items, list):
            for it in items:
                if isinstance(it, dict) and it.get("id") == WIDGET_ID:
                    entry = it
    if entry is None:
        for it in data.get("plugins", []) or []:
            if isinstance(it, dict) and it.get("id") == WIDGET_ID:
                entry = it
    if entry is None:
        entry = {"id": WIDGET_ID}
        data.setdefault("plugins", []).append(entry)
    cur = [x.strip() for x in str(entry.get("pinned", "")).split(",") if x.strip()]
    if cls in cur:
        cur = [x for x in cur if x != cls]
    else:
        cur.append(cls)
    entry["pinned"] = ", ".join(cur)
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(data, indent=2) + "\n")
    os.replace(tmp, path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
