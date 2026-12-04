#!/usr/bin/env bash
# Tests for this repo's safety hooks. Self-contained: builds throwaway git repos in a temp dir.
#   - .claude/hooks/block_git_writes.py       (Claude Code PreToolUse)
#   - scripts/hooks/pre-commit                (git: secrets, signing IDs, bench results allowlist)
# Usage: scripts/tests/test_hooks.sh      Exit 0 when every case passes.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
PASS=0; FAIL=0

check() {  # check <description> <expected: block|allow> <actual exit code>
  local want="$2" got="$3" ok=0
  if [ "$want" = block ] && [ "$got" -ne 0 ]; then ok=1; fi
  if [ "$want" = allow ] && [ "$got" -eq 0 ]; then ok=1; fi
  if [ "$ok" = 1 ]; then PASS=$((PASS + 1)); else FAIL=$((FAIL + 1)); echo "FAIL  [$want] $1 (exit $got)"; fi
}

tool_hook() {  # tool_hook <hook.py> <tool> <field> <value> -> exit code
  python3 -c 'import json,sys; print(json.dumps({"tool_name": sys.argv[1], "tool_input": {sys.argv[2]: sys.argv[3]}}))' \
    "$2" "$3" "$4" | python3 "$1" >/dev/null 2>&1
  echo $?
}

new_repo() {  # new_repo <dir>
  git init -q -b main "$1"
  git -C "$1" config user.email test@example.com
  git -C "$1" config user.name "Test User"
}

# ── block_git_writes.py ───────────────────────────────────────────────────────
H="$ROOT/.claude/hooks/block_git_writes.py"
while IFS='|' read -r want cmd; do
  [ -z "$want" ] && continue
  check "git hook: $cmd" "$want" "$(tool_hook "$H" Bash command "$cmd")"
done <<'CASES'
allow|git status
allow|git status --short
allow|git diff --stat -- docs/add.md
allow|git log -5 --oneline
allow|git show HEAD
allow|git branch -a
allow|git -C ../x status
allow|git config user.email
allow|git config --get user.email
allow|swift test && git diff
allow|grep -r "git commit" docs
allow|echo "remember: git push later"
allow|gh repo view x/y
allow|git --no-pager log
block|git add .
block|git commit -m "fix; then push"
block|git push
block|git push -u origin main
block|git -C /tmp/x commit -m y
block|cd app && git add -A && git commit -m z
block|bash -c "git commit -m x"
block|sh -c 'cd x; git push'
block|eval git push
block|/usr/bin/git reset --hard
block|git stash
block|git checkout -- file
block|git branch -D old
block|git config user.email a@b
block|git config --unset user.name
block|gh pr create --fill
block|gh repo delete x/y --yes
block|echo hi; git tag v1
block|git tag v1 HEAD
block|git tag -a phase-0-done -m "Phase 0 complete"
block|git tag -d phase-0-done
block|git tag -f phase-0-done HEAD
allow|git tag
allow|git tag -l 'phase-*'
allow|git tag --list
allow|git tag -n
allow|git tag --contains HEAD
allow|git tag -v phase-0-done
allow|git tag --sort=-creatordate
block|git restore --staged x
block|git pull
CASES

# ── pre-commit ────────────────────────────────────────────────────────────────
R="$TMP/precommit"; new_repo "$R"
cp "$ROOT/scripts/hooks/pre-commit" "$R/.git/hooks/pre-commit"; chmod +x "$R/.git/hooks/pre-commit"
commit_file() {  # commit_file <path> <content> -> exit code; always resets afterwards
  mkdir -p "$(dirname "$R/$1")"; printf '%s\n' "$2" > "$R/$1"
  git -C "$R" add -f "$1" >/dev/null 2>&1
  git -C "$R" commit -q -m "t" >/dev/null 2>&1; local rc=$?
  [ $rc -ne 0 ] && git -C "$R" reset -q >/dev/null 2>&1
  echo $rc
}
check "pre-commit: Swift field named token"          allow "$(commit_file Sources/X.swift '    let tokenCount: Int')"
check "pre-commit: Local.xcconfig.example placeholder" allow "$(commit_file Config/Local.xcconfig.example 'DEVELOPMENT_TEAM = YOURTEAMID')"
check "pre-commit: prefix-based bundle ID"           allow "$(commit_file Config/App.xcconfig 'PRODUCT_BUNDLE_IDENTIFIER = $(BUNDLE_ID_PREFIX).Receipts')"
check "pre-commit: allowed bench result files"       allow "$(commit_file Bench/Results/2027-01-01-local/metrics.json '{}')"
check "pre-commit: real-looking secret"              block "$(commit_file leak.txt "SERVICE_API_SECRET=$(python3 -c 'import secrets;print(secrets.token_hex(12))')")"
check "pre-commit: AWS key format"                   block "$(commit_file aws.txt "AKIA$(python3 -c 'import random,string;print("".join(random.choices(string.ascii_uppercase+string.digits,k=16)))')")"
check "pre-commit: .env file"                        block "$(commit_file .env 'X=1')"
# Built at run time so this file never contains the literal patterns the hook blocks.
TEAM_LINE="$(printf '\t\t\t\t%s = %s;' DEVELOPMENT_TEAM ABCDE12345)"
BUNDLE_LINE="$(printf '\t\t\t\t%s = %s;' PRODUCT_BUNDLE_IDENTIFIER com.example.Receipts)"
check "pre-commit: literal team ID in pbxproj"       block "$(commit_file App.xcodeproj/project.pbxproj "$TEAM_LINE")"
check "pre-commit: literal bundle ID in pbxproj"     block "$(commit_file App.xcodeproj/project.pbxproj "$BUNDLE_LINE")"
check "pre-commit: stray file under Bench/Results"   block "$(commit_file Bench/Results/2027-01-01-local/dump.sqlite 'x')"

echo
echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
