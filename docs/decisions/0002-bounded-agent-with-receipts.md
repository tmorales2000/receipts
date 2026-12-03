# 0002 — Bounded agent, receipts on every claim

**Status:** Accepted · **Date:** 2026-12-02

## Context

Open-ended tool-calling agents are hard to evaluate, costly on quota, and prone to confident
answers built on the wrong evidence. Financial questions punish invented numbers.

## Decision

- Four of five interactive capabilities run fixed pipelines (parse → gather → select →
  synthesize → check). Only *Filing question* runs a tool-choosing loop, capped at 6 tool calls,
  24K input tokens, and 60 seconds.
- Tools compute every number and date. Models never produce figures that are not in evidence.
- A claim checker verifies each claim against its cited evidence (deterministic value matching,
  temporal check, on-device entailment) and removes what fails. Removed claims are shown to the
  user.
- Context is assembled cheapest-evidence-first under per-step token budgets. No step sends a
  whole filing to a model.

## Consequences

- Retrieval quality must be measured separately: the checker cannot detect that the right
  evidence was never gathered (testbench retrieval set).
- Some questions get `insufficientEvidence` rather than a fluent guess. That is intended.
