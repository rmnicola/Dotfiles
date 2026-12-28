#!/usr/bin/env python3
"""Add a window class to Gravity's `ignored` setting in shell.json.

Usage: ignore_app.py <class>   (idempotent; atomic write via rename)
The shell hot-reloads shell.json, so the panel and service pick the change
up live. The entry is found in the bar layout or the plugins list.
"""
import json
import os
import sys
from pathlib import Path

WIDGET_ID = "io.github.mahziyarng98.gravity"


def main():
    if len(sys.argv) != 2 or not sys.argv[1].strip():
        print("usage: ignore_app.py <class>", file=sys.stderr)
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
    cur = [x.strip() for x in str(entry.get("ignored", "")).split(",") if x.strip()]
    if cls not in cur:
        cur.append(cls)
    entry["ignored"] = ", ".join(cur)
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(data, indent=2) + "\n")
    os.replace(tmp, path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
