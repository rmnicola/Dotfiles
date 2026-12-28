#!/usr/bin/env python3
"""Guard the knowledge-layer sizes: SKILL.md is a router, not a diary.

Fails (exit 1) on: SKILL.md over the line/byte cap, any references/*.md
over the line cap, AGENTS.md over its cap, or session-state markers
(layered "vale esta" decisions, migration-state sections, in-progress
test notes) creeping back into the versioned skill files. Ephemeral
knowledge belongs in ~/.local/share/agent-notes/, never here.

Usage:
  check_knowledge.py [REPO ...]     (default: this repo)
"""

import sys
from pathlib import Path

SKILL_REL = "config/agents/skills/rn-setup/SKILL.md"
REFS_REL = "config/agents/skills/rn-setup/references"
AGENTS_REL = "config/agents/AGENTS.md"

SKILL_MAX_LINES = 200
SKILL_MAX_BYTES = 16 * 1024
REF_MAX_LINES = 200
AGENTS_MAX_LINES = 60

BANNED_MARKERS = (
    "vale esta",
    "teste em andamento",
    "estado atual da migração",
    "falta validar",
    "pendências conhecidas",
    "atualizar conforme avança",
)


def check_file(path: Path, rel: str, max_lines: int, max_bytes: int | None, findings: list[str]):
    try:
        text = path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as e:
        findings.append(f"{rel}: unreadable ({e})")
        return
    lines = text.splitlines()
    if len(lines) > max_lines:
        findings.append(f"{rel}: {len(lines)} lines > cap {max_lines}")
    if max_bytes is not None and len(text.encode()) > max_bytes:
        findings.append(f"{rel}: {len(text.encode())} bytes > cap {max_bytes}")
    low = text.lower()
    for marker in BANNED_MARKERS:
        if marker in low:
            findings.append(f"{rel}: banned session-state marker {marker!r}")


def scan(root: Path) -> int:
    findings: list[str] = []
    skill = root / SKILL_REL
    if not skill.is_file():
        findings.append(f"{SKILL_REL}: missing")
    else:
        check_file(skill, SKILL_REL, SKILL_MAX_LINES, SKILL_MAX_BYTES, findings)
    refs_dir = root / REFS_REL
    if refs_dir.is_dir():
        for ref in sorted(refs_dir.glob("*.md")):
            check_file(ref, str(ref.relative_to(root)), REF_MAX_LINES, None, findings)
    agents = root / AGENTS_REL
    if agents.is_file():
        check_file(agents, AGENTS_REL, AGENTS_MAX_LINES, None, findings)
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
