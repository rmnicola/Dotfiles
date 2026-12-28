#!/usr/bin/env python3
"""Guard the knowledge-layer sizes: SKILL.md is a router, not a diary.

Fails (exit 1) on: SKILL.md / references / AGENTS.md over their line or
byte caps, missing required files (AGENTS.md, references dir, expected
reference set), a broken frontmatter or index link, or session-state
markers (layered "vale esta" decisions, migration-state sections,
in-progress test notes) creeping back into the versioned skill files.
Ephemeral knowledge belongs in ~/.local/share/agent-notes/, never here.

Usage:
  check_knowledge.py [REPO ...]     (default: this repo)
"""

import re
import sys
from pathlib import Path

SKILL_REL = "config/agents/skills/rn-setup/SKILL.md"
REFS_REL = "config/agents/skills/rn-setup/references"
AGENTS_REL = "config/agents/AGENTS.md"

EXPECTED_REFS = {
    "setup.md", "hw-desktop.md", "rn-pad.md", "apps.md",
    "desktop-ui.md", "aircon.md", "shell.md",
}

SKILL_MAX_LINES = 120
SKILL_MAX_BYTES = 16 * 1024
REF_MAX_LINES = 120
REF_MAX_BYTES = 8 * 1024
AGENTS_MAX_LINES = 30
AGENTS_MAX_BYTES = 4 * 1024

BANNED_MARKERS = (
    "teste em andamento",
    "estado atual da migração",
    "falta validar",
    "pendências conhecidas",
    "atualizar conforme avança",
    "ainda não testado",
    "decisão pendente",
    "validar persistência",
)
BANNED_REGEX = re.compile(r"\bvale esta\b")
REF_LINK_RE = re.compile(r"references/([A-Za-z0-9_-]+\.md)")


def check_file(path: Path, rel: str, max_lines: int, max_bytes: int, findings: list[str]):
    try:
        text = path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as e:
        findings.append(f"{rel}: unreadable ({e})")
        return None
    lines = text.splitlines()
    if len(lines) > max_lines:
        findings.append(f"{rel}: {len(lines)} lines > cap {max_lines}")
    nbytes = len(text.encode())
    if nbytes > max_bytes:
        findings.append(f"{rel}: {nbytes} bytes > cap {max_bytes}")
    low = text.lower()
    for marker in BANNED_MARKERS:
        if marker in low:
            findings.append(f"{rel}: banned session-state marker {marker!r}")
    if BANNED_REGEX.search(low):
        findings.append(f"{rel}: banned session-state marker 'vale esta'")
    return text


def scan(root: Path) -> int:
    findings: list[str] = []
    skill = root / SKILL_REL
    skill_text = None
    if not skill.is_file():
        findings.append(f"{SKILL_REL}: missing")
    else:
        skill_text = check_file(skill, SKILL_REL, SKILL_MAX_LINES, SKILL_MAX_BYTES, findings)
        if skill_text is not None:
            if "name: rn-setup" not in skill_text:
                findings.append(f"{SKILL_REL}: frontmatter missing 'name: rn-setup'")
            m = re.search(r"(?m)^description:\s*(.*)$", skill_text)
            if not m or not m.group(1).strip():
                findings.append(f"{SKILL_REL}: frontmatter missing description")
    refs_dir = root / REFS_REL
    if not refs_dir.is_dir():
        findings.append(f"{REFS_REL}: missing directory")
    else:
        present = {p.name for p in refs_dir.glob("*.md")}
        for name in sorted(EXPECTED_REFS - present):
            findings.append(f"{REFS_REL}/{name}: expected reference missing")
        for ref in sorted(refs_dir.glob("*.md")):
            check_file(ref, str(ref.relative_to(root)), REF_MAX_LINES, REF_MAX_BYTES, findings)
        if skill_text is not None:
            cited = set(REF_LINK_RE.findall(skill_text))
            for name in sorted(present):
                if name not in cited:
                    findings.append(f"{SKILL_REL}: index does not cite references/{name}")
            for name in sorted(cited):
                if name not in present:
                    findings.append(f"{SKILL_REL}: index cites missing references/{name}")
    agents = root / AGENTS_REL
    if not agents.is_file():
        findings.append(f"{AGENTS_REL}: missing")
    else:
        check_file(agents, AGENTS_REL, AGENTS_MAX_LINES, AGENTS_MAX_BYTES, findings)
    for f in findings:
        print(f)
    return len(findings)


def main(argv):
    repos = [Path(a) for a in argv] or [Path(__file__).resolve().parent.parent]
    total = 0
    for repo in repos:
        total += scan(repo)
    if total:
        print(f"\ncheck_knowledge: {total} achado(s) — corrija antes de publicar", file=sys.stderr)
        return 1
    print("check_knowledge: limpo")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
