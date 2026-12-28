#!/usr/bin/env python3
"""Scan tracked/untracked files for secrets and machine-specific identifiers.

Fails (exit 1) on: real MAC addresses, private or public IP addresses,
UUIDs that are not obviously fake, .local/.lan/.home hostnames, LG ThinQ
device ids, Slack workspace URLs, credential URLs, private keys, JWTs,
well-known token prefixes, and likely hardcoded secret assignments.
Values are reported masked (first/last chars + length) only.

Usage:
  check_secrets.py [REPO ...]     scan working trees (default: this repo)
  check_secrets.py --history REPO scan every blob in git history

Placeholders that are always OK: the classic documentation MACs, IPs in
127.0.0.0/8, 0.0.0.0, 255.255.255.255 and the documentation ranges
192.0.2.0/24, 198.51.100.0/24, 203.0.113.0/24, 2001:db8::/32, nil/repeated-digit UUIDs,
and the generic placeholder hostnames below.
The LG ThinQ Connect x-api-key is a fixed public constant published by
LG itself (not a user secret); it is allowlisted by SHA-256.
"""

import hashlib
import ipaddress
import re
import subprocess
import sys
from pathlib import Path

PLACEHOLDER_MACS = {
    "00:11:22:33:44:55", "00-11-22-33-44-55",
    "00:00:00:00:00:00", "ff:ff:ff:ff:ff:ff",
    "aa:bb:cc:dd:ee:ff", "02:00:4c:4f:4f:50",
}
PLACEHOLDER_HOSTS = {
    "sua-tv.local", "seu-host.local", "seu-emby.local",
    "home-gpt.local", "example.local", "host.local",
}
LG_PUBLIC_KEY_SHA256 = "29edcd9040ded76f9abf39773dc106f8fd1674884089f9ac35cd13a7dea5e22e"
BENIGN_IPS = {"127.0.0.1", "0.0.0.0", "255.255.255.255", "10.255.255.255"}
DOC_IP_PREFIXES = ("192.0.2.", "198.51.100.", "203.0.113.", "127.")
# Files that must never be tracked (runtime secret/state files).
BAD_BASENAMES = {"token", "client-id", "calendar-sync.json", "lg-tv-client-key"}
BAD_SUFFIXES = (".pem", ".key", ".client-key")
BAD_GLOBS = ("id_rsa*", "id_ed25519*", "credentials*.json", "auth.json", "servers_*.json")

MAC_RE = re.compile(r"\b(?:[0-9A-Fa-f]{2}[:\-]){5}[0-9A-Fa-f]{2}\b")
IPV4_RE = re.compile(r"\b(?:\d{1,3}\.){3}\d{1,3}\b")
# Candidates only: ipaddress decides, so times, MACs and "::" operators drop out.
IPV6_RE = re.compile(r"(?<![\w:.])[0-9A-Fa-f:]*:[0-9A-Fa-f:]*:[0-9A-Fa-f:]*(?![\w:])")
UUID_RE = re.compile(r"\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b")
HOST_RE = re.compile(r"(?<![\w.\-~])([A-Za-z0-9-]+\.(?:local|lan))(?![/\w\-])", re.I)
RAC_RE = re.compile(r"\bRAC_[A-Za-z0-9_]+\b")
SLACK_RE = re.compile(r"https?://app\.slack\.com/client/([A-Za-z0-9\-]+)")
CRED_URL_RE = re.compile(r"https?://[^\s/:@]+:[^\s/@]+@")
JWT_RE = re.compile(r"\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{5,}\b")
PRIVKEY_RE = re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----")
TOKEN_PREFIX_RE = re.compile(
    r"\b(?:ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[A-Z0-9]{16}"
    r"|xox[baprs]-[A-Za-z0-9-]{10,}|sk-(?:proj-|live-|test-)?[A-Za-z0-9\-_]{16,})\b")
# Quoted literal assigned to a secret-looking name (code and JSON).
SECRET_QUOTED_RE = re.compile(
    r"(?i)\b(password|passwd|senha|secret|api[_-]?key|apikey|access[_-]?token|"
    r"auth[_-]?token|private[_-]?key)\b\s*[:=]\s*[\"']([^\"']{8,})[\"']")
# Env-file style: NAME_WITH_KEY_TOKEN_SECRET_PASSWORD=value (unquoted).
SECRET_ENV_RE = re.compile(
    r"(?im)^[A-Z0-9_]*(?:API[_-]?KEY|TOKEN|SECRET|PASSWORD|PASSWD)[A-Z0-9_]*\s*=\s*(\S{8,})\s*$")
PLACEHOLDER_WORDS = ("...", "<", "example", "changeme", "placeholder", "your-",
                     "xxxx", "seu-", "sua-", "none", "null", "redacted", "removed")


def mask(value: str) -> str:
    if len(value) <= 6:
        return "***"
    return value[:2] + "…" + value[-2:] + f"({len(value)}ch)"


def is_private_ip(ip: str) -> bool:
    parts = ip.split(".")
    if not all(0 <= int(p) <= 255 for p in parts):
        return False
    return (parts[0] == "10" or ip.startswith("192.168.")
            or (parts[0] == "172" and 16 <= int(parts[1]) <= 31))


def ip_is_benign(ip: str) -> bool:
    return ip in BENIGN_IPS or ip.startswith(DOC_IP_PREFIXES) or ip == "192.168.0.255"


def ipv6_is_real(text: str) -> bool:
    """Global, unique-local or link-local address (not ::1, :: or 2001:db8::)."""
    try:
        ip = ipaddress.IPv6Address(text)
    except ValueError:
        return False
    if ip in ipaddress.ip_network("2001:db8::/32"):
        return False
    return ip.is_global or ip.is_link_local or ip in ipaddress.ip_network("fc00::/7")


def uuid_is_fake(value: str) -> bool:
    digits = value.replace("-", "").lower()
    return len(set(digits)) <= 2


def value_is_placeholder(value: str) -> bool:
    low = value.lower()
    if any(word in low for word in PLACEHOLDER_WORDS):
        return True
    if hashlib.sha256(value.encode()).hexdigest() == LG_PUBLIC_KEY_SHA256:
        return True
    return False


def bad_filename(rel: str) -> bool:
    name = rel.rsplit("/", 1)[-1]
    if name == ".env" or name in BAD_BASENAMES:
        return True
    if name.endswith(BAD_SUFFIXES):
        return True
    return any(re.fullmatch(pattern.replace("*", ".*"), name) for pattern in BAD_GLOBS)


def scan_line(line: str, rel: str):
    """Yield (kind, masked_value) for one line."""
    for m in MAC_RE.finditer(line):
        if m.group(0).lower() not in PLACEHOLDER_MACS:
            yield "MAC", mask(m.group(0))
    # SVG path/polygon data is numeric soup that mimics IPv4 addresses;
    # blank those attributes for the IP scan (text content still scanned).
    ip_line = re.sub(r'\b(?:d|points)="[^"]*"', 'z=""', line) if rel.endswith(".svg") else line
    for m in IPV4_RE.finditer(ip_line):
        ip = m.group(0)
        if ip_is_benign(ip):
            continue
        if is_private_ip(ip):
            yield "IP-privado", mask(ip)
        elif "Mozilla" not in line and "Chrome/" not in line \
                and "zsh-syntax-highlighting" not in rel:
            yield "IP", mask(ip)
    for m in IPV6_RE.finditer(line):
        if ipv6_is_real(m.group(0)):
            yield "IPv6", mask(m.group(0))
    for m in UUID_RE.finditer(line):
        if not uuid_is_fake(m.group(0)):
            yield "UUID", mask(m.group(0))
    for m in HOST_RE.finditer(line):
        if m.group(1).lower() not in PLACEHOLDER_HOSTS:
            yield "hostname-local", mask(m.group(1))
    for m in RAC_RE.finditer(line):
        if any(c.isdigit() for c in m.group(0)) and not value_is_placeholder(m.group(0)):
            yield "device-id-LG", mask(m.group(0))
    for m in SLACK_RE.finditer(line):
        if not m.group(1).upper().startswith(("SEU", "XXX")):
            yield "slack-workspace", mask(m.group(0))
    if CRED_URL_RE.search(line):
        yield "url-com-credencial", "***"
    if JWT_RE.search(line):
        yield "JWT", "***"
    if PRIVKEY_RE.search(line):
        yield "private-key", "***"
    for m in TOKEN_PREFIX_RE.finditer(line):
        yield "token-conhecido", mask(m.group(0))
    for m in SECRET_QUOTED_RE.finditer(line):
        value = m.group(2)
        if "$" not in value and "(" not in value and not value_is_placeholder(value):
            yield "segredo-atribuido", f"{m.group(1)}={mask(value)}"
    for m in SECRET_ENV_RE.finditer(line):
        value = m.group(1).strip("\"'")
        if "$" not in value and not value_is_placeholder(value):
            yield "segredo-atribuido", mask(value)


def scan_working_tree(root: Path):
    out = subprocess.run(
        ["git", "-C", str(root), "ls-files", "--cached", "--others", "--exclude-standard"],
        capture_output=True, text=True)
    if out.returncode != 0:
        print(f"erro: {root} nao parece um repositorio git", file=sys.stderr)
        return 1
    hits = 0
    try:
        self_rel = str(Path(__file__).resolve().relative_to(root.resolve()))
    except ValueError:
        self_rel = None
    for rel in out.stdout.splitlines():
        if rel == self_rel:
            continue
        if bad_filename(rel):
            print(f"{rel} [arquivo-proibido] ***")
            hits += 1
            continue
        path = root / rel
        if path.is_symlink() or not path.is_file():
            continue
        try:
            text = path.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            continue
        if "\x00" in text:
            continue
        for lineno, line in enumerate(text.splitlines(), 1):
            for kind, masked in scan_line(line, rel):
                print(f"{rel}:{lineno} [{kind}] {masked}")
                hits += 1
    return hits


def scan_history(root: Path):
    out = subprocess.run(["git", "-C", str(root), "rev-list", "--objects", "--all"],
                         capture_output=True, text=True)
    if out.returncode != 0:
        print(f"erro: {root} nao parece um repositorio git", file=sys.stderr)
        return 1
    blobpaths = {}
    for line in out.stdout.splitlines():
        parts = line.split(" ", 1)
        if len(parts) == 2:
            blobpaths.setdefault(parts[0], set()).add(parts[1])
    hits = 0
    seen = set()
    proc = subprocess.Popen(["git", "-C", str(root), "cat-file", "--batch"],
                            stdin=subprocess.PIPE, stdout=subprocess.PIPE)
    try:
        for oid, paths in blobpaths.items():
            proc.stdin.write((oid + "\n").encode())
            proc.stdin.flush()
            header = proc.stdout.readline().decode().split()
            if len(header) < 3 or header[1] == "missing":
                continue
            data = proc.stdout.read(int(header[2]))
            proc.stdout.read(1)
            if header[1] != "blob" or len(data) > 2_000_000 or "tests/check_secrets.py" in paths:
                continue
            try:
                text = data.decode("utf-8")
            except UnicodeDecodeError:
                continue
            rel = ",".join(sorted(paths)[:2])
            if any(bad_filename(p) for p in paths):
                key = ("arquivo-proibido", rel)
                if key not in seen:
                    seen.add(key)
                    print(f"[historico] {rel} [arquivo-proibido] ***")
                    hits += 1
            for line in text.splitlines():
                for kind, masked in scan_line(line, rel):
                    key = (kind, rel, masked)
                    if key not in seen:
                        seen.add(key)
                        print(f"[historico] {rel} [{kind}] {masked}")
                        hits += 1
    finally:
        proc.stdin.close()
    return hits


def main(argv):
    history = "--history" in argv
    args = [a for a in argv if a != "--history"]
    if args:
        repos = [Path(a) for a in args]
    else:
        repos = [Path(__file__).resolve().parent.parent]
    total = 0
    for repo in repos:
        total += scan_history(repo) if history else scan_working_tree(repo)
    if total:
        print(f"\ncheck_secrets: {total} achado(s) — nao publique ate corrigir", file=sys.stderr)
        return 1
    print("check_secrets: limpo")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
