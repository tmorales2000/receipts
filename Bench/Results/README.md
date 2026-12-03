# Results

One folder per run: `YYYY-MM-DD-<profile>/` containing `report.md`, `metrics.json`, and optionally
`traces/*.json` from cassette replay. **Nothing else may be committed here**; the pre-commit hook
enforces this allowlist (testbench-spec §8.2). Every `metrics.json` must carry full provenance
(§8.1). The README results table is generated from the latest release run. Scratch runs go in
`local/` (git-ignored).
