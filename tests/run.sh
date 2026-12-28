#!/usr/bin/env bash
# Automated tests for setup logic. Runs against temporary HOME directories.

set -euo pipefail

TEST_ROOT="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
pass=0
fail=0

ok() { printf 'ok - %s\n' "$1"; ((pass += 1)); }
not_ok() { printf 'not ok - %s\n' "$1" >&2; ((fail += 1)); }

fail_test() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

run_test() {
  local name="$1" fn="$2"
  if ( set -euo pipefail; "$fn" ); then
    ok "$name"
  else
    not_ok "$name"
  fi
}

test_bash_syntax() {
  local f
  for f in "$TEST_ROOT"/setup/lib.sh "$TEST_ROOT"/setup/modules/*.sh \
    "$TEST_ROOT/setup/verify.sh" "$TEST_ROOT/tests/run.sh"; do
    bash -n "$f" || fail_test "bash -n failed: $f"
  done
  sh -n "$TEST_ROOT/config/uwsm/env.d/20-user" || fail_test "sh -n failed: env file"
}

test_links_and_idempotency() {
  local tmp backup
  tmp=$(mktemp -d)
  trap "rm -rf -- $tmp" EXIT

  export HOME="$tmp/home"
  export XDG_STATE_HOME="$HOME/.local/state"
  export REPO_ROOT="$TEST_ROOT"
  export DRY_RUN=0
  export RUN_ID=test
  export BACKUP_DIR="$XDG_STATE_HOME/dotfiles/backups/$RUN_ID"
  mkdir -p -- "$HOME"

  source "$REPO_ROOT/setup/lib.sh"
  source "$REPO_ROOT/setup/modules/links.sh"

  module_links >/dev/null
  [[ -L "$HOME/.config/zsh" ]] || fail_test "zsh symlink missing"
  [[ "$(readlink -- "$HOME/.config/zsh")" == "$REPO_ROOT/config/zsh" ]] || fail_test "zsh symlink wrong"
  [[ -L "$HOME/.config/uwsm/env.d/20-user" ]] || fail_test "env symlink missing"
  [[ "$(readlink -- "$HOME/.config/uwsm/env.d/20-user")" == "$REPO_ROOT/config/uwsm/env.d/20-user" ]] || fail_test "env symlink wrong"

  module_links >/dev/null
  [[ ! -d "$BACKUP_DIR" ]] || fail_test "second link run should not create backups"

  rm -- "$HOME/.config/uwsm/env.d/20-user"
  printf 'old env\n' >"$HOME/.config/uwsm/env.d/20-user"
  module_links >/dev/null
  [[ -L "$HOME/.config/uwsm/env.d/20-user" ]] || fail_test "collision was not re-linked"
  backup="$BACKUP_DIR/.config/uwsm/env.d/20-user"
  [[ -f "$backup" && "$(cat -- "$backup")" == "old env" ]] || fail_test "collision backup missing"
}

test_dry_run() {
  local tmp
  tmp=$(mktemp -d)
  trap "rm -rf -- $tmp" EXIT

  export HOME="$tmp/home"
  export XDG_STATE_HOME="$HOME/.local/state"
  export REPO_ROOT="$TEST_ROOT"
  export DRY_RUN=1
  export BACKUP_DIR="$XDG_STATE_HOME/dotfiles/backups/dry"
  mkdir -p -- "$HOME"

  source "$REPO_ROOT/setup/lib.sh"
  source "$REPO_ROOT/setup/modules/links.sh"

  module_links >/dev/null
  [[ ! -e "$HOME/.config" ]] || fail_test "dry-run created links"
}

test_xdg_check() {
  local tmp
  tmp=$(mktemp -d)
  trap "rm -rf -- $tmp" EXIT

  export HOME="$tmp/home"
  export REPO_ROOT="$TEST_ROOT"
  mkdir -p -- "$HOME/.config" "$HOME/.local" "$HOME/.cache" "$HOME/.agents"
  touch -- "$HOME/.claude.json" "$HOME/.unexpected"
  cat >"$tmp/exceptions" <<'EOF'
.config
.local
.cache
.agents
.claude.json
EOF
  export XDG_EXCEPTIONS_FILE="$tmp/exceptions"

  source "$REPO_ROOT/setup/lib.sh"
  source "$REPO_ROOT/setup/verify.sh"

  if verify_xdg >/dev/null 2>&1; then
    fail_test "verify_xdg should have failed on .unexpected"
  fi
  rm -- "$HOME/.unexpected"
  verify_xdg >/dev/null
}

test_zshenv_block() {
  local tmp file count
  tmp=$(mktemp -d)
  trap "rm -rf -- $tmp" EXIT

  export HOME="$tmp/home"
  export REPO_ROOT="$TEST_ROOT"
  export OMARCHY_SETUP_ETC_ROOT="$tmp/root"
  export DRY_RUN=0
  mkdir -p -- "$OMARCHY_SETUP_ETC_ROOT/etc/zsh" "$HOME"
  printf 'preexisting line\n' >"$OMARCHY_SETUP_ETC_ROOT/etc/zsh/zshenv"
  file="$OMARCHY_SETUP_ETC_ROOT/etc/zsh/zshenv"

  source "$REPO_ROOT/setup/lib.sh"
  source "$REPO_ROOT/setup/modules/zsh.sh"

  configure_zshenv >/dev/null
  grep -q '^preexisting line$' "$file" || fail_test "existing zshenv content lost"
  grep -q 'export ZDOTDIR=' "$file" || fail_test "ZDOTDIR line missing"

  configure_zshenv >/dev/null
  count=$(grep -c '>>> dotfiles zsh >>>' "$file")
  [[ "$count" == 1 ]] || fail_test "managed block duplicated ($count)"
}

test_remove_bash_dotfiles() {
  local tmp
  tmp=$(mktemp -d)
  trap "rm -rf -- $tmp" EXIT

  export HOME="$tmp/home"
  export XDG_STATE_HOME="$HOME/.local/state"
  export REPO_ROOT="$TEST_ROOT"
  export DRY_RUN=0
  export BACKUP_DIR="$XDG_STATE_HOME/dotfiles/backups/test"
  mkdir -p -- "$HOME"
  touch -- "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.bash_logout" "$HOME/.bash_history" "$HOME/.keepme"

  source "$REPO_ROOT/setup/lib.sh"
  source "$REPO_ROOT/setup/modules/zsh.sh"

  remove_bash_dotfiles >/dev/null
  [[ ! -e "$HOME/.bashrc" && ! -e "$HOME/.bash_profile" && ! -e "$HOME/.bash_logout" && ! -e "$HOME/.bash_history" ]] || fail_test "bash files still present"
  [[ -e "$HOME/.keepme" ]] || fail_test "unrelated dotfile touched"
  [[ -f "$BACKUP_DIR/.bashrc" && -f "$BACKUP_DIR/.bash_profile" && -f "$BACKUP_DIR/.bash_logout" && -f "$BACKUP_DIR/.bash_history" ]] || fail_test "bash backups missing"
}

test_cleanup_desktop_files() {
  local tmp apps
  tmp=$(mktemp -d)
  trap "rm -rf -- $tmp" EXIT

  export HOME="$tmp/home"
  export REPO_ROOT="$TEST_ROOT"
  export DRY_RUN=0
  apps="$HOME/.local/share/applications"
  mkdir -p -- "$apps"
  touch -- "$apps/ChatGPT.desktop" "$apps/Discord.desktop" "$apps/Basecamp.desktop" \
    "$apps/HEY.desktop" "$apps/WhatsApp.desktop" "$apps/Game Vibes.desktop" \
    "$apps/Activity Monitor.desktop" "$apps/Obsidian.desktop" "$apps/Herdr.desktop"

  source "$REPO_ROOT/setup/lib.sh"
  source "$REPO_ROOT/setup/modules/cleanup.sh"

  remove_cleanup_desktop_files >/dev/null
  for f in ChatGPT.desktop Discord.desktop Basecamp.desktop HEY.desktop WhatsApp.desktop "Game Vibes.desktop"; do
    [[ ! -e "$apps/$f" ]] || fail_test "cleanup launcher still present: $f"
  done
  for f in "Activity Monitor.desktop" Obsidian.desktop Herdr.desktop; do
    [[ -e "$apps/$f" ]] || fail_test "kept launcher was removed: $f"
  done

  touch -- "$apps/Basecamp.desktop"
  DRY_RUN=1 remove_cleanup_desktop_files >/dev/null
  [[ -e "$apps/Basecamp.desktop" ]] || fail_test "dry-run removed launcher"
  remove_cleanup_desktop_files >/dev/null
  [[ ! -e "$apps/Basecamp.desktop" ]] || fail_test "second cleanup did not remove launcher"
}

test_hardware_module() {
  local tmp root
  tmp=$(mktemp -d)
  trap "rm -rf -- $tmp" EXIT
  root="$tmp/root"

  export HOME="$tmp/home"
  export REPO_ROOT="$TEST_ROOT"
  export DRY_RUN=0
  export OMARCHY_SETUP_SYSTEM_ROOT="$root"
  mkdir -p -- "$HOME" "$root/etc/udev/rules.d" "$root/etc/keyd" "$root/usr/lib/firmware/updates/rtl_bt"

  source "$REPO_ROOT/setup/lib.sh"
  source "$REPO_ROOT/setup/modules/hardware.sh"
  source "$REPO_ROOT/setup/verify.sh"

  module_hardware >/dev/null
  cmp -s "$REPO_ROOT/config/hardware/firmware/rtl8761bu_fw.bin" \
    "$root/usr/lib/firmware/updates/rtl_bt/rtl8761bu_fw.bin" \
    || fail_test "hardware firmware not installed"
  for rule in 60-disable-onboard-bluetooth.rules 60-flydigi-vader4-wakeup.rules 60-cidoo-qk61.rules; do
    cmp -s "$REPO_ROOT/config/udev/$rule" "$root/etc/udev/rules.d/$rule" \
      || fail_test "hardware udev rule not installed: $rule"
  done
  cmp -s "$REPO_ROOT/config/keyd/default.conf" "$root/etc/keyd/default.conf" \
    || fail_test "hardware keyd config not installed"
  verify_hardware >/dev/null || fail_test "verify_hardware failed after install"

  rm -- "$root/etc/udev/rules.d/60-disable-onboard-bluetooth.rules" "$root/etc/keyd/default.conf"
  DRY_RUN=1 module_hardware >/dev/null
  [[ ! -e "$root/etc/udev/rules.d/60-disable-onboard-bluetooth.rules" ]] \
    || fail_test "dry-run installed hardware rule"
  [[ ! -e "$root/etc/keyd/default.conf" ]] \
    || fail_test "dry-run installed keyd config"
}

test_aircon_capture() {
  local tmp url pid page nonce tokenfile
  tmp=$(mktemp -d)
  trap "rm -rf -- $tmp" EXIT

  export HOME="$tmp/home"
  export AIRCON_CONFIG_DIR="$HOME/.config/omarchy/aircon"
  export AIRCON_SKIP_VALIDATION=1
  mkdir -p -- "$HOME"

  python3 -m py_compile "$TEST_ROOT/config/local/bin/rn-aircon" \
    "$TEST_ROOT/config/local/bin/rn-aircon-token" \
    || fail_test "aircon python syntax failed"

  "$TEST_ROOT/config/local/bin/rn-aircon-token" --check-only >/dev/null 2>&1 \
    && fail_test "--check-only passed without a token"

  "$TEST_ROOT/config/local/bin/rn-aircon-token" --no-browser --skip-validate --timeout 15 \
    >"$tmp/server.log" 2>&1 &
  pid=$!

  for _ in $(seq 1 40); do
    grep -q "paste your LG ThinQ PAT" "$tmp/server.log" 2>/dev/null && break
    sleep 0.1
  done
  url=$(grep -o 'http://127.0.0.1:[0-9]*/?k=[^ ]*' "$tmp/server.log" | head -1)
  [[ -n $url ]] || { kill "$pid" 2>/dev/null || true; fail_test "capture server did not print its URL: $(cat "$tmp/server.log")"; }

  page=$(curl -fsS "$url") || fail_test "capture page did not load"
  grep -q 'name="pat"' <<<"$page" || fail_test "capture form missing pat field"
  nonce=$(grep -o 'name="k" value="[^"]*"' <<<"$page" | sed 's/.*value="//; s/"//')
  [[ -n $nonce ]] || fail_test "capture form missing nonce"

  curl -fsS -X POST --data-urlencode "pat=test-token-123" --data-urlencode "k=$nonce" \
    "${url%%\?*}/" >/dev/null || fail_test "capture POST failed"

  wait "$pid" || fail_test "capture server exited nonzero: $(cat "$tmp/server.log")"
  tokenfile="$AIRCON_CONFIG_DIR/token"
  [[ -f $tokenfile ]] || fail_test "capture did not save the token"
  [[ $(cat "$tokenfile") == "test-token-123" ]] || fail_test "saved token differs"
  [[ $(stat -c %a "$tokenfile") == 600 ]] || fail_test "saved token is not 0600: $(stat -c %a "$tokenfile")"
}

test_aircon_helper() {
  python3 -B - "$TEST_ROOT/config/local/bin/rn-aircon" <<'PY' || fail_test "aircon helper checks failed"
import importlib.machinery, importlib.util, sys
loader = importlib.machinery.SourceFileLoader("aircon", sys.argv[1])
ac = importlib.util.module_from_spec(importlib.util.spec_from_loader("aircon", loader))
loader.exec_module(ac)

def setpoint(low):
    return {"mode": ["w"], "value": {"w": {"min": low, "max": 30, "step": 0.5}}}
profile = {"property": {
    "temperature": {"targetTemperature": setpoint(18), "coolTargetTemperature": setpoint(18), "heatTargetTemperature": setpoint(16)},
    "windDirection": {"rotateUpDown": {"mode": ["r", "w"]}},
}}
def state(mode):
    return {"airConJobMode": {"currentJobMode": mode}, "operation": {"airConOperationMode": "POWER_ON"},
            "temperatureInUnits": [{"unit": "C", "currentTemperature": 24.5, "targetTemperature": 23}]}
ac.load_profiles = lambda: {"a": profile, "b": profile}
ac.save_profiles = ac.save_status_cache = lambda _: None
ac.get_devices = lambda: [{"deviceId": "a"}, {"deviceId": "b"}]
def get_state(did):
    if did == "b":
        raise ac.ThinQError("1222", "not connected")
    return state("COOL")
ac.get_state = get_state

a, b = ac.fetch_status()["devices"]
assert (a["on"], a["currentTemp"], a["tempMin"]) == (True, 24.5, 18), a
assert b["error"] == "1222", b
assert ac.normalize_status({}, state("HEAT"), profile)["tempMin"] == 16
assert ac.control_payload("a", "temp", "10") == {"temperature": {"coolTargetTemperature": 18}}
assert ac.control_payload("a", "swing", "on") == {"windDirection": {"rotateUpDown": True}}
try:
    ac.control_payload("a", "louver", "up")
    raise SystemExit("louver up must be refused without windStep")
except ac.ThinQError:
    pass

# Cooling and heating never run together; fan only goes with both.
import os, tempfile
os.environ["AIRCON_STATE_DIR"] = tempfile.mkdtemp()
modes = ["COOL", "FAN", "AUTO", "AIR_DRY", "HEAT"]
profile["property"]["airConJobMode"] = {"currentJobMode": {"mode": ["r", "w"], "value": {"w": modes}}}
units, sent = {}, []
def fake_state(did):
    if units[did] == "offline":
        raise ac.ThinQError("1222", "not connected")
    if units[did] == "broken":
        raise ac.ThinQError("NETWORK", "timed out")
    on, mode = units[did]
    return {"airConJobMode": {"currentJobMode": mode}, "operation": {"airConOperationMode": "POWER_ON" if on else "POWER_OFF"}}
ac.get_state = fake_state
ac.request = lambda method, endpoint, payload=None: sent.append(payload)
def attempt(a, b, action, value, keep=False):
    if not keep:
        (ac.state_dir() / "intents.json").unlink(missing_ok=True)
    units.update(a=a, b=b)
    sent.clear()
    try:
        ac.control("a", action, value)
    except ac.ThinQError as exc:
        assert not sent, "a refused command was sent"
        return exc.code
    assert len(sent) == 1
    return "sent"
on, off = True, False
for a_unit, b_unit, action, value, expected in [
    ((on, "COOL"), (on, "COOL"), "mode", "heat", "MODE_CONFLICT"),
    ((on, "FAN"), (on, "HEAT"), "mode", "cool", "MODE_CONFLICT"),
    ((on, "FAN"), (on, "HEAT"), "mode", "air_dry", "MODE_CONFLICT"),
    ((off, "HEAT"), (on, "COOL"), "power", "on", "MODE_CONFLICT"),
    ((off, "HEAT"), (on, "AIR_DRY"), "power", "on", "MODE_CONFLICT"),
    ((on, "COOL"), "broken", "mode", "heat", "NETWORK"),
    ((on, "COOL"), "offline", "mode", "heat", "sent"),
    ((on, "COOL"), (off, "COOL"), "mode", "heat", "sent"),
    ((on, "COOL"), (on, "FAN"), "mode", "heat", "sent"),
    ((on, "COOL"), (on, "COOL"), "mode", "fan", "sent"),
    ((on, "HEAT"), (on, "HEAT"), "mode", "fan", "sent"),
    ((off, "FAN"), (on, "HEAT"), "power", "on", "sent"),
    ((off, "COOL"), (on, "COOL"), "power", "on", "sent"),
    ((on, "HEAT"), (on, "COOL"), "power", "off", "sent"),
]:
    got = attempt(a_unit, b_unit, action, value)
    assert got == expected, (a_unit, b_unit, action, value, got)
# The cloud still says b is off right after b was told to cool.
(ac.state_dir() / "intents.json").unlink(missing_ok=True)
ac.save_intent("b", True, "COOL")
assert attempt((off, "HEAT"), (off, "COOL"), "power", "on", keep=True) == "MODE_CONFLICT"
PY
}

test_zsh_syntax() {
  local f
  if ! command -v zsh >/dev/null 2>&1; then
    echo "skip: zsh not installed" >&2
    return 0
  fi
  for f in "$TEST_ROOT"/config/zsh/.zshenv "$TEST_ROOT"/config/zsh/.zshrc "$TEST_ROOT"/config/zsh/*.zsh; do
    [[ -f "$f" ]] || continue
    zsh -n "$f" || fail_test "zsh -n failed: $f"
  done
}

test_secrets_scan() {
  local tmpleak
  python3 -m py_compile "$TEST_ROOT/tests/check_secrets.py" || fail_test "check_secrets.py syntax failed"
  python3 "$TEST_ROOT/tests/check_secrets.py" "$TEST_ROOT" >/dev/null \
    || fail_test "secrets scan found a secret or machine-specific identifier in tracked files"
  tmpleak=$(mktemp -d)
  trap "rm -rf -- $tmpleak" EXIT
  mkdir -p -- "$tmpleak/repo"
  # Build the planted leak at runtime so this file holds no literal MAC/IP.
  { printf 'mac = "%s:%s:%s:%s:%s:%s"\n' 10 22 33 44 55 66
    printf 'host = "http://%s.%s.%s.%s:3000"\n' 192 168 99 99; } >"$tmpleak/repo/leak.txt"
  git -C "$tmpleak/repo" init -q
  if python3 "$TEST_ROOT/tests/check_secrets.py" "$tmpleak/repo" >/dev/null 2>&1; then
    fail_test "secrets scan missed a planted MAC/IP leak"
  fi
  # Alone in the file, so that only the IPv6 rule can catch it.
  printf 'url = "http://[%s:%s:%s::%s]:3000/"\n' 2804 14c ffff 1 >"$tmpleak/repo/leak.txt"
  if python3 "$TEST_ROOT/tests/check_secrets.py" "$tmpleak/repo" >/dev/null 2>&1; then
    fail_test "secrets scan missed a planted IPv6 leak"
  fi
  printf 'a = "::1"\nb = "12:30:45"\nc = "std::fs"\nd = "2001:db8::1"\n' >"$tmpleak/repo/leak.txt"
  python3 "$TEST_ROOT/tests/check_secrets.py" "$tmpleak/repo" >/dev/null 2>&1 \
    || fail_test "secrets scan flags harmless text as IPv6"
}

test_knowledge_limits() {
  local tmpleak skilldir
  python3 -m py_compile "$TEST_ROOT/tests/check_knowledge.py" || fail_test "check_knowledge.py syntax failed"
  python3 "$TEST_ROOT/tests/check_knowledge.py" "$TEST_ROOT" >/dev/null \
    || fail_test "knowledge limits tripped (skill/references/AGENTS size or session-state marker)"
  tmpleak=$(mktemp -d)
  trap "rm -rf -- $tmpleak" EXIT
  skilldir="$tmpleak/repo/config/agents/skills/rn-setup"
  mkdir -p -- "$skilldir/references"
  python3 -c "print('x'); print('\n'.join('linha %d' % i for i in range(201)))" >"$skilldir/SKILL.md"
  if python3 "$TEST_ROOT/tests/check_knowledge.py" "$tmpleak/repo" >/dev/null 2>&1; then
    fail_test "knowledge check missed an oversized SKILL.md"
  fi
  printf '# skill\n\nTeste em andamento: nada.\n' >"$skilldir/SKILL.md"
  if python3 "$TEST_ROOT/tests/check_knowledge.py" "$tmpleak/repo" >/dev/null 2>&1; then
    fail_test "knowledge check missed a banned session-state marker"
  fi
  # Missing AGENTS.md / references must fail too.
  python3 -c "print('x'); print('\n'.join('ok %d' % i for i in range(20)))" >"$skilldir/SKILL.md"
  printf 'name: rn-setup\ndescription: >\n  teste\n\n# skill\n\nreferences/setup.md\n' >"$skilldir/SKILL.md"
  if python3 "$TEST_ROOT/tests/check_knowledge.py" "$tmpleak/repo" >/dev/null 2>&1; then
    fail_test "knowledge check missed missing AGENTS/references"
  fi
  # Broken index link (cites a reference that does not exist) must fail.
  mkdir -p -- "$tmpleak/repo/config/agents/skills/rn-setup/references"
  printf 'name: rn-setup\ndescription: >\n  teste\n\n# skill\n\nreferences/ghost.md\n' >"$skilldir/SKILL.md"
  if python3 "$TEST_ROOT/tests/check_knowledge.py" "$tmpleak/repo" >/dev/null 2>&1; then
    fail_test "knowledge check missed a broken index link"
  fi
}

test_manifest_sources_exist() {
  # Cheap guard for the retired Bash engine's blind spot: every entry of the
  # *committed* links.manifest (HEAD, so uncommitted WIP lines don't count)
  # must have its source tracked in HEAD under config/. The Go links step
  # parses the working-tree manifest, but a committed entry pointing at a
  # missing source would break a fresh machine.
  local src dst
  while read -r src dst; do
    [[ -n "${src:-}" && "${src:0:1}" != "#" ]] || continue
    [[ -n "${dst:-}" ]] || fail_test "links.manifest (HEAD) malformed line for source: $src"
    git -C "$TEST_ROOT" cat-file -e "HEAD:config/$src" \
      || fail_test "links.manifest (HEAD) source missing in HEAD: config/$src"
  done < <(git -C "$TEST_ROOT" show HEAD:links.manifest)
}

run_test "bash/sh syntax" test_bash_syntax
run_test "committed links.manifest sources exist in HEAD" test_manifest_sources_exist
run_test "secrets scan (repo + planted leak)" test_secrets_scan
run_test "knowledge limits (repo + planted overflow)" test_knowledge_limits
run_test "links module + idempotency + backup" test_links_and_idempotency
run_test "dry-run does not create files" test_dry_run
run_test "XDG home check" test_xdg_check
run_test "managed zshenv block is idempotent" test_zshenv_block
run_test "bash dotfiles moved to backup" test_remove_bash_dotfiles
run_test "cleanup launchers removed selectively" test_cleanup_desktop_files
run_test "hardware module installs firmware, udev rules and keyd config" test_hardware_module
run_test "aircon token capture page saves a 0600 token" test_aircon_capture
run_test "aircon helper reads and controls units" test_aircon_helper
run_test "zsh config syntax" test_zsh_syntax

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[[ "$fail" == 0 ]]
