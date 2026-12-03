---
name: receipts-phase0
description: Phase 0 — maintainer setup checklist (accounts, entitlement, keys)
disable-model-invocation: true
---

# Phase 0: Setup

Phase 0 is performed by the MAINTAINER. Your role is to guide and verify, not implement.
Reference: docs/agent-spec.md §14 (Phase 0) and §15 (open questions).

## Walk the maintainer through

1. Apple Developer Program membership active under Tony Morales.
2. App Store Small Business Program enrollment (needed for no-cost Private Cloud Compute access).
3. Request the Private Cloud Compute managed entitlement (developer.apple.com/private-cloud-compute).
   Record the request date, and later the answer, under "Entitlement status" in
   docs/decisions/0007-pcc-optional.md. Nothing in v0.1 waits on it (agent-spec §6.1).
4. Xcode 27 installed; `xcodebuild -version` and `swift --version` recorded.
5. SEC EDGAR contact string decided (format: "Receipts/0.1 name@example.com"). Not committed:
   exported as `RECEIPTS_SEC_USER_AGENT` in the maintainer's shell profile for the CLI and bench,
   and entered in the app's Settings later.
5a. Optional now, required before app phase A1: `cp Config/Local.xcconfig.example
   Config/Local.xcconfig` and fill in team ID and bundle ID prefix (docs/development-setup.md §4).
   Confirm `git status` does not list it.
6. Price-provider account and API key created. Stored in Keychain only, never in the repo.
7. Repo hooks installed: `./scripts/install-hooks.sh`.

## Verify

- `swift build` and `swift test` succeed on the maintainer's Mac.
- `swift run receipts --version` prints the package version.
- `git status` shows no key material anywhere in the working tree.

## Phase 0 complete when

- [ ] Developer Program and Small Business Program active
- [ ] PCC entitlement requested (date recorded)
- [ ] Xcode 27 toolchain verified; `swift build` and `swift test` pass
- [ ] EDGAR contact string and price-provider key ready (not in repo)
- [ ] Hooks installed

## Commit
When the checklist passes, follow the commit-plan skill: propose commits and messages for the
maintainer. Do not stage, commit, or push.
