---
name: receipts-setup
description: Check and fix this Mac's setup for building Receipts (toolchain, build, tests, SEC contact, hooks, git identity, no personal files tracked). Use on a new machine, after a toolchain update, or when the user asks to set up or verify their environment. Never commits or tags.
---

# Receipts machine setup

Every machine that builds Receipts needs a few things a clone does not carry (docs/development-setup.md
§6). This skill checks them and helps fix what is missing. It is safe to run any number of times.

## Steps

1. Run `scripts/check-setup.sh` and show the maintainer its table. (Use `--quick` only if the
   maintainer asks to skip build and tests.)
2. For each FAIL, explain the fix and offer to do it where it is safe:
   - **pre-commit hook:** rerun with `scripts/check-setup.sh --fix` (installs the hook).
   - **SEC contact:** ask the maintainer for the contact (name/version and email), then show the
     two commands in development-setup §3.1 for them to run, or run them if they ask. Never
     invent an email. Afterwards, confirm only that it is set; do not repeat the email.
   - **Git identity:** show `git config user.name "…"` and `git config user.email "…"` for the
     maintainer to run with their own values. (Changing git config is blocked for you.)
   - **Xcode / Swift:** explain what to install; do not attempt it.
   - **python3 / uv:** say which is missing or too old (python3 must be 3.9 or later). The
     maintainer installs them however they like (pyenv, python.org, Homebrew, Xcode's python3;
     uv per https://docs.astral.sh/uv/); do not install them or prescribe a method. An INFO row
     for `/usr/bin/python3` is not a failure.
   - **swift build / test failures:** show the first error from the log named in the table. Do
     not change code to make them pass.
   - **Personal files tracked:** stop and tell the maintainer; do not modify history.
3. Rerun the script after fixes and report the final table.

## Never
- Never commit, push, or tag, and never suggest a phase tag. Setup is not a phase.
- Never write personal values into a committed file.
