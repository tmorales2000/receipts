---
name: receipts-phase0
description: Phase 0 — maintainer setup checklist (toolchain, EDGAR contact, hooks; optional accounts)
disable-model-invocation: true
---

# Phase 0: Setup

Phase 0 is performed by the MAINTAINER. Your role is to guide and verify, not implement.
Reference: docs/agent-spec.md §14 (Phase 0) and §15 (open questions).

## Required for v0.1

Nothing in v0.1 needs a paid Apple account, an API key, or the PCC entitlement (ADRs 0004, 0007).

1. Xcode 27 installed. Record `xcodebuild -version` and `swift --version`.
2. `swift build` and `swift test` pass; `swift run receipts --version` prints the package version.
3. SEC EDGAR contact saved in the per-user config file
   `~/Library/Application Support/Receipts/config.json` as `{"secUserAgent": "Receipts/0.1 name@example.com"}`
   (docs/development-setup.md §2). Check with
   `plutil -extract secUserAgent raw -o - "$HOME/Library/Application Support/Receipts/config.json"`.
   Report only that it is set and well-formed (a name, a space, an email); do not repeat the
   email. If it is missing, show the maintainer the two commands in development-setup §3.
4. Repo hooks installed (`./scripts/install-hooks.sh`) and `scripts/tests/test_hooks.sh` passes.
5. `git status` shows no key material, no `.env`, no `Config/Local.xcconfig`.

## Optional now (start early; does not gate Phase 0)

- **PCC entitlement:** Apple Developer Program membership (Tony Morales), App Store Small
  Business Program enrollment, then request the entitlement at
  developer.apple.com/private-cloud-compute. Record dates under "Entitlement status" in
  docs/decisions/0007-pcc-optional.md. Needed only for PCC paths (agent-spec §6.1).
- **App signing:** `cp Config/Local.xcconfig.example Config/Local.xcconfig` and fill in team ID and
  bundle ID prefix (docs/development-setup.md §4). Needed before app phase A1.
- **Price provider:** account and API key, stored in Keychain only. Needed before Phase 8 (v0.2).

## Phase 0 complete when

- [ ] Xcode 27 toolchain recorded; `swift build` and `swift test` pass
- [ ] SEC contact present and well-formed in `~/Library/Application Support/Receipts/config.json` (not in the repo)
- [ ] Hooks installed; `scripts/tests/test_hooks.sh` passes
- [ ] `git status` clean of secrets and personal config
- [ ] Optional items noted as done, started, or deferred (no item blocks completion)

## Commit
Phase 0 usually changes few files (for example the entitlement-status table in ADR 0007). When
the checklist passes, follow the commit-plan skill: propose any commits, and the `phase-0-done`
tag, for the maintainer. If nothing changed, propose only the tag. Do not stage, commit, push,
or tag.
