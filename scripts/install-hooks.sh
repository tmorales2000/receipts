#!/bin/bash
# Install versioned git hooks into this checkout's .git/hooks.
set -euo pipefail
ROOT="$(git rev-parse --show-toplevel)"
install -m 0755 "$ROOT/scripts/hooks/pre-commit" "$ROOT/.git/hooks/pre-commit"
echo "Installed pre-commit hook."
