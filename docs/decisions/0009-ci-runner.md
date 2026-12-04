# 0009 — CI runs on the `xcode-27` preview runner

**Status:** Accepted · **Date:** 2026-12-04 · **Phase:** 1

## Context

Receipts targets macOS 27 and needs Xcode 27 (agent-spec §3.1). Phase 0 left CI on manual
dispatch until a GitHub-hosted runner with Xcode 27 existed. As of 2026-12-04, the
`actions/runner-images` README lists an Xcode 27 image under the label `xcode-27` (macOS 27.0.1;
Xcode 27.0, 27.1 default, 27.2) as a **preview** image. `macos-latest` still points to macOS 26.

## Decision

- `.github/workflows/ci.yml` runs on `runs-on: xcode-27`, triggered on push to `main`, on pull
  requests, and on manual dispatch.
- Steps: toolchain versions, `swift build`, `swift test`, then `astral-sh/setup-uv` (pinned by
  commit SHA, as its README recommends) and `uv run scripts/validate-schemas.py` (docs/decisions/0008).
- `xcode-27` is a preview label and may change or be withdrawn. If it breaks, remove the
  `push` and `pull_request` triggers so the workflow falls back to `workflow_dispatch` only, and
  update this record. When a stable label ships Xcode 27 (for example `macos-27`), switch to it.
- The runner's default Xcode (27.1) may differ from local machines (27.2). No `xcode-select` step
  is added unless a build needs one.

## Consequences

- Every push and pull request gets build, test, and schema checks.
- CI may break for reasons outside the repository while the image is in preview.
