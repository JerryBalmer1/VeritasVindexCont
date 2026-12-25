# Veritas Vindex — Three-Model Review Loop

## Human Gate
- **Human (Jerry)**  
  Sole input and output gate.  
  Pastes raw text only.  
  Signs commits.  
  Reads the ledger.

## Models (parallel roles, no direct model-to-model communication)

| Model   | Role                                      |
|---------|-------------------------------------------|
| Grok    | Translation / chaos / role-consistency    |
| Google  | Routing / technical filter / stable core  |
| Claude  | Coding / falsification / evidence producer|

## Single Source of Truth

**Ledger** (`findings/2026-12/review-loop.md`)
- Append-only
- Provenance tags required (`HUMAN_RAW`, `GROK`, `GOOGLE`, `CLAUDE`)
- No model rewrites another model's section
- Anything not checkable in the repo or in `runs/` is marked `[HYPOTHESIS]`

## Evidence Layer

**runs/**
- Raw execution output only
- No summaries
- Timestamped artifacts from live runs

## Rules
- Models only write to the ledger.
- Human only reads from the ledger and `runs/`.
- No direct model-to-model arrows.
- Trust is whatever survives a run and a signed commit.