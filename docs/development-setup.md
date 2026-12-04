# Development setup

How to build Receipts from source, and how personal settings (signing team, bundle IDs, API keys,
Private Cloud Compute) stay out of the repository.

**The rule:** nothing that identifies a person or an account is committed. Shared settings live in
committed files; personal values live in a git-ignored file or in the Keychain, and the committed
files reference them.

---

## 1. Requirements

- macOS 27 on Apple Silicon, Xcode 27, an Apple Intelligence–capable Mac (and iPhone for the iOS
  app).
- python3 (3.9 or later) and [uv](https://docs.astral.sh/uv/), on your `PATH`. Install them any
  way you like. python3 runs the git hooks (standard library only); uv runs scripts with
  dependencies, such as `uv run scripts/validate-schemas.py`. The repository does not pin a
  Python version and has no requirements file or virtual environment.
- For the Swift package, CLI, and testbench (v0.1): nothing else. No Apple developer account, no
  API keys, no entitlement.
- For the Mac + iOS app: an Apple Developer account (free or paid) to sign it.
- For Private Cloud Compute: Apple's PCC entitlement on your developer team. Optional; see §5.

## 2. Where each kind of setting lives

| Setting | Lives in | Committed? | Read by |
|---|---|---|---|
| Shared build settings (Swift version, deployment targets, compilation conditions) | `Config/Base.xcconfig` | Yes | Xcode targets |
| Per-target build settings (product name, bundle ID pattern, entitlements file) | `Config/App.xcconfig`, `Config/PCCHost.xcconfig` | Yes | Xcode targets |
| **Your** signing team, bundle ID prefix, PCC opt-in | `Config/Local.xcconfig` | **No** (git-ignored) | `Base.xcconfig` via `#include?` |
| Template for the above | `Config/Local.xcconfig.example` | Yes | You, once |
| Entitlements | `Config/Entitlements/*.entitlements` | Yes (no personal data in them) | `CODE_SIGN_ENTITLEMENTS` |
| SEC EDGAR contact (CLI, bench recording, `receiptsd`) | `~/Library/Application Support/Receipts/config.json` (`secUserAgent`). Overrides: `--sec-user-agent` flag, then `RECEIPTS_SEC_USER_AGENT` | No | `receipts`, `ReceiptsBench --record`, `receiptsd` |
| SEC EDGAR contact (app you build and distribute) | `RECEIPTS_SEC_USER_AGENT` in `Config/Local.xcconfig`, compiled into the app | No | App |
| Price-provider API key (v0.2+) | Keychain (app Settings, or `receipts config set-key`) | No | App, CLI |
| `receiptsd` token (v0.2+) | Keychain | No | `receiptsd` and its clients |

The Swift package (`Package.swift`) needs none of this: it has no signing and no bundle IDs.

## 3. Swift package, CLI, and testbench (no setup)

```
git clone https://github.com/tmorales2000/receipts.git
cd receipts
swift build
swift test
swift run receipts --help
swift run ReceiptsBench --sets retrieval                         # profile: local
```

When the rest of this section is done, `scripts/check-setup.sh` confirms the machine is ready.

### 3.1 SEC contact (once per Mac)

SEC asks every program that downloads from EDGAR to identify itself with a name and a contact
email in the `User-Agent` header, so it can reach whoever runs a misbehaving tool. When you run
the CLI or record bench data, that is you. Save it once:

```
mkdir -p ~/Library/Application\ Support/Receipts
printf '{ "secUserAgent": "Receipts/0.1 you@example.com" }\n' > ~/Library/Application\ Support/Receipts/config.json
```

Check it (should print your value):

```
plutil -extract secUserAgent raw -o - ~/Library/Application\ Support/Receipts/config.json
```

From Phase 2 on, `swift run receipts config set sec-user-agent "Receipts/0.1 you@example.com"`
does the same. The file lives outside the repository and is shared by every Receipts
command-line tool. For a one-off value, pass `--sec-user-agent` or set `RECEIPTS_SEC_USER_AGENT`.
Tests and normal bench runs never contact EDGAR and need no contact.

## 4. Xcode app: one-time setup

### 4.1 Create your local config

```
cp Config/Local.xcconfig.example Config/Local.xcconfig
```

Edit `Config/Local.xcconfig`:

| Key | Value |
|---|---|
| `DEVELOPMENT_TEAM` | Your 10-character Team ID (developer.apple.com → Account → Membership details) |
| `BUNDLE_ID_PREFIX` | A reverse-DNS prefix you control, e.g. `com.yourdomain`. The app becomes `<prefix>.Receipts` |
| `RECEIPTS_PCC_ENABLED` | `NO` unless your team holds the PCC entitlement (§5) |
| `RECEIPTS_SEC_USER_AGENT` | The SEC contact your built app sends, e.g. `Receipts/1.0 support@yourdomain`. For an app you distribute this is **your** project contact, not each user's; use an address you can redirect later |

`git status` must not show `Config/Local.xcconfig`. If it does, `.gitignore` is missing the entry.

### 4.2 How the files connect

```
Config/App.xcconfig ──#include──▶ Config/Base.xcconfig ──#include?──▶ Config/Local.xcconfig (yours)
   PRODUCT_BUNDLE_IDENTIFIER = $(BUNDLE_ID_PREFIX).Receipts
   CODE_SIGN_ENTITLEMENTS    = Receipts.entitlements, or Receipts-PCC.entitlements when PCC is enabled
```

- `Base.xcconfig` sets safe defaults (`com.example`, no team, PCC off), then includes
  `Local.xcconfig` if it exists. Later values win, so yours override the defaults.
- `#include?` (with the question mark) makes the include optional, so a fresh clone still opens and
  builds; signing simply asks for a team.

### 4.3 Wiring a target to its xcconfig (done once, when a target is created)

For each Xcode target (the app in phase A1, PCCHost in Phase 6):

1. Select the project in the navigator → **Info** tab → **Configurations**.
2. Expand **Debug** and **Release**; for the target, set the configuration file to
   `Config/App.xcconfig` (or `Config/PCCHost.xcconfig`).
3. In the target's **Build Settings**, find any of these with a value set at the target level and
   delete that value so the xcconfig's value is used:
   `PRODUCT_BUNDLE_IDENTIFIER`, `DEVELOPMENT_TEAM`, `CODE_SIGN_ENTITLEMENTS`, `CODE_SIGN_STYLE`.
   Target-level values override xcconfig values.
4. Build. Signing should pick up your team, and the bundle ID should read `<prefix>.Receipts`.

### 4.4 Don't use the Signing & Capabilities team picker

Choosing a team, or adding a capability, in **Signing & Capabilities** writes the value into
`project.pbxproj`, which is committed. Set the team in `Local.xcconfig` instead, and add
entitlements by editing the files in `Config/Entitlements/`.

The pre-commit hook blocks commits that add a literal `DEVELOPMENT_TEAM` or a literal
`PRODUCT_BUNDLE_IDENTIFIER` (one not built from `$(BUNDLE_ID_PREFIX)`) to any committed file. If it
fires, remove the value from the target's build settings (§4.3 step 3) and commit again.

### 4.5 Schemes and environment variables

Shared schemes (`xcshareddata/xcschemes/`) are committed, including their environment variables
and launch arguments. Put only non-personal values there (for example `RECEIPTS_LOG_LEVEL=debug`).
For anything personal, add it to a **non-shared** copy of the scheme (Manage Schemes → uncheck
**Shared**), which lives under `xcuserdata/` and is git-ignored.

## 5. Private Cloud Compute (optional)

Apple requires its PCC entitlement on your developer team to build or run anything that uses PCC,
during development as well as distribution. PCC does not currently work in simulators; test on a
physical device. Background: `docs/decisions/0007-pcc-optional.md`.

Without the entitlement, leave `RECEIPTS_PCC_ENABLED = NO`. The app uses the on-device model and,
on macOS, a local model; nothing else changes.

With the entitlement:

1. Enable the Private Cloud Compute capability for your App IDs (`<prefix>.Receipts`, and
   `<prefix>.Receipts.PCCHost` if you run PCC experiments) in your developer account.
2. Set `RECEIPTS_PCC_ENABLED = YES` in `Config/Local.xcconfig`.

That switches the app to `Config/Entitlements/Receipts-PCC.entitlements` and defines the Swift
compilation condition `PCC_ENABLED`. Code that constructs the PCC model is wrapped in
`#if PCC_ENABLED`, because constructing it in a build without the entitlement fails at run time.
`PCCHost` always uses PCC and is only built by people with the entitlement.

## 6. Setting up another Mac

Everything needed to build is in the repository except what is deliberately kept out of it.
After cloning on a new machine:

| Step | Who needs it | Command or action |
|---|---|---|
| Clone | Everyone | `git clone https://github.com/tmorales2000/receipts.git` |
| Git identity for this repo | Everyone (your own values) | `git config user.name "…"` and `git config user.email "…"` |
| Pre-commit hook | Everyone | `./scripts/install-hooks.sh`, then `scripts/tests/test_hooks.sh` |
| SEC contact | Everyone using the CLI or bench | Save it in `~/Library/Application Support/Receipts/config.json` (§3.1) |
| Signing config | Anyone building the app | `cp Config/Local.xcconfig.example Config/Local.xcconfig` and fill in (§4.1) |
| Keychain entries | Anyone using v0.2+ features | Price-provider key; `receiptsd` token is generated on first run |
| Maintainer-only extras | The maintainer | Any local, untracked hooks the maintainer uses for publishing checks; these live outside this repo |
| python3 and uv | Everyone | Install them your own way (§1); `scripts/check-setup.sh` verifies both |
| Verify | Everyone | `scripts/check-setup.sh` (add `--fix` to install the hook), or `/receipts-setup` in Claude Code |

Git hooks, `Config/Local.xcconfig`, the SEC contact file, and Keychain entries never travel with
a clone; that is by design. Repeat this table on each machine.

**Checking a machine.** `scripts/check-setup.sh` verifies the toolchain (Xcode, Swift, python3
3.9 or later, and uv; these run even with `--quick`), build and tests, SEC
contact, git identity, hooks, and that no personal files are tracked. It is safe to run any time
and never commits or tags. In Claude Code, `/receipts-setup` runs it and helps fix failures.

**Phases are not part of setup.** The project is built in phases (§7), each run once in the
project's history, with its results committed. Contributors and new machines never run phases.

## 7. Phases and tags

The project is built in phases (agent-spec.md §14). Each phase's instructions are a committed
Claude Code skill in `.claude/skills/receipts-phaseN/`, and each completed phase is tagged:

```
git tag -l 'phase-*'                 # completed phases
git checkout phase-3-done            # the repository exactly as Phase 3 left it
git show phase-3-done                # tag message and the commit it points to
```

To see what a phase was asked to do and how it was checked, read its skill at the tag where the
previous phase finished (for Phase 4: `git show phase-3-done:.claude/skills/receipts-phase4/SKILL.md`).
Rerunning a phase with an agent will not produce identical code, but it uses the same inputs and
must pass the same checklist.

## 8. Checklist before committing

- `git status` shows no `Config/Local.xcconfig`, no `xcuserdata/`, no `.env`.
- `git diff --cached project.pbxproj` contains no `DEVELOPMENT_TEAM = ` with a value and no literal
  bundle ID.
- If a schema or example in `schemas/` changed: `uv run scripts/validate-schemas.py` passes.
- No API key, token, or personal email in any staged file. (The pre-commit hook checks key-shaped
  values; it cannot catch everything.)
