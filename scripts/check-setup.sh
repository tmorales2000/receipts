#!/usr/bin/env bash
# Check (and optionally fix) this Mac's setup for building Receipts. Safe to run any time, on any
# machine. Never commits, pushes, or tags. See docs/development-setup.md.
#
# Usage:
#   scripts/check-setup.sh            # all checks, including swift build and swift test
#   scripts/check-setup.sh --quick    # skip build and tests (toolchain checks still run)
#   scripts/check-setup.sh --fix      # also install or update the pre-commit hook
# Exit 0 when every required check passes.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
QUICK=0; FIX=0
for arg in "$@"; do
  case "$arg" in
    --quick) QUICK=1 ;;
    --fix) FIX=1 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "unknown option: $arg"; exit 2 ;;
  esac
done

FAILED=0
row() {  # row <PASS|FAIL|INFO|SKIP> <check> <detail>
  printf '%-4s  %-26s  %s\n' "$1" "$2" "$3"
  [ "$1" = FAIL ] && FAILED=$((FAILED + 1))
  return 0
}

echo "Receipts setup check ($ROOT)"
echo

# ── Toolchain ─────────────────────────────────────────────────────────────────
if XCV="$(xcodebuild -version 2>/dev/null | head -1)"; then
  MAJOR="$(echo "$XCV" | sed -E 's/^Xcode ([0-9]+).*/\1/')"
  if [ "${MAJOR:-0}" -ge 27 ] 2>/dev/null; then row PASS "Xcode" "$XCV"; else row FAIL "Xcode" "$XCV (need 27 or later)"; fi
else
  row FAIL "Xcode" "xcodebuild not found (install Xcode 27 and run xcode-select)"
fi
if SV="$(swift --version 2>/dev/null | head -1)"; then row PASS "Swift" "$SV"; else row FAIL "Swift" "swift not found"; fi

# python3 and uv are user-provided, installed any way you like (development-setup §1).
# python3 runs the stdlib-only hooks; uv runs scripts with dependencies (validate-schemas.py).
if PY="$(command -v python3)"; then
  PYV="$(python3 --version 2>&1)"
  if [ "$(python3 -c 'import sys; print(sys.version_info >= (3, 9))' 2>/dev/null)" = True ]; then
    row PASS "python3" "$PY ($PYV)"
  else
    row FAIL "python3" "$PY ($PYV); need 3.9 or later"
  fi
  if [ "$PY" = /usr/bin/python3 ]; then
    row INFO "python3" "Xcode's Python; fine, but GUI-launched apps may not see pyenv shims"
  fi
else
  row FAIL "python3" "not found on PATH (need 3.9 or later)"
fi
if UVP="$(command -v uv)"; then
  row PASS "uv" "$UVP ($(uv --version 2>&1))"
else
  row FAIL "uv" "not found on PATH; install uv (https://docs.astral.sh/uv/)"
fi

# ── Build and tests ───────────────────────────────────────────────────────────
if [ "$QUICK" = 1 ]; then
  row SKIP "swift build / test" "--quick"
else
  if swift build >/tmp/receipts-setup-build.log 2>&1; then row PASS "swift build" "ok"
  else row FAIL "swift build" "see /tmp/receipts-setup-build.log"; fi
  if swift test >/tmp/receipts-setup-test.log 2>&1; then row PASS "swift test" "ok"
  else row FAIL "swift test" "see /tmp/receipts-setup-test.log"; fi
fi

# ── SEC contact (docs/development-setup.md §3.1) ──────────────────────────────
CONFIG="$HOME/Library/Application Support/Receipts/config.json"
if [ -f "$CONFIG" ]; then
  UA="$(plutil -extract secUserAgent raw -o - "$CONFIG" 2>/dev/null || true)"
  if echo "$UA" | grep -Eq '^[^ ]+ +[^ @]+@[^ @]+\.[^ @]+$'; then
    row PASS "SEC contact" "set in config.json"
  elif [ -n "$UA" ]; then
    row FAIL "SEC contact" "malformed; expected \"Receipts/0.1 you@example.com\""
  else
    row FAIL "SEC contact" "config.json has no secUserAgent (development-setup §3.1)"
  fi
elif [ -n "${RECEIPTS_SEC_USER_AGENT:-}" ]; then
  row PASS "SEC contact" "from RECEIPTS_SEC_USER_AGENT (consider saving it in config.json)"
else
  row FAIL "SEC contact" "not set (development-setup §3.1)"
fi

# ── Git identity ──────────────────────────────────────────────────────────────
if [ -n "$(git config user.name)" ] && [ -n "$(git config user.email)" ]; then
  row PASS "Git identity" "user.name and user.email set"
else
  row FAIL "Git identity" "set git config user.name and user.email for this repo"
fi

# ── Hooks ─────────────────────────────────────────────────────────────────────
HOOK=".git/hooks/pre-commit"
if [ -f "$HOOK" ] && cmp -s "$HOOK" scripts/hooks/pre-commit; then
  row PASS "pre-commit hook" "installed and current"
elif [ "$FIX" = 1 ]; then
  ./scripts/install-hooks.sh >/dev/null && row PASS "pre-commit hook" "installed (--fix)"
else
  row FAIL "pre-commit hook" "missing or outdated; rerun with --fix"
fi
if scripts/tests/test_hooks.sh >/tmp/receipts-setup-hooks.log 2>&1; then
  row PASS "hook tests" "$(tail -1 /tmp/receipts-setup-hooks.log)"
else
  row FAIL "hook tests" "$(tail -1 /tmp/receipts-setup-hooks.log)"
fi

# ── Personal files never tracked ──────────────────────────────────────────────
TRACKED="$(git ls-files | grep -E '(^|/)\.env$|^Config/Local\.xcconfig$|\.p8$|\.p12$|\.mobileprovision$' || true)"
if [ -z "$TRACKED" ]; then row PASS "personal files" "none tracked"
else row FAIL "personal files" "tracked: $(echo "$TRACKED" | tr '\n' ' ')"; fi

# ── Optional (informational) ──────────────────────────────────────────────────
if [ -f Config/Local.xcconfig ]; then row INFO "app signing config" "Config/Local.xcconfig present"
else row INFO "app signing config" "not set up (needed only to build the app; §4)"; fi

echo
if [ "$FAILED" -eq 0 ]; then echo "Setup OK."; else echo "$FAILED required check(s) failed."; fi
[ "$FAILED" -eq 0 ]
