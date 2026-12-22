# ebt-basic-goal

A pure, language-agnostic, spec-driven `goal-todo` Agent Skill powered by **Typst >= 0.15**.

It turns fuzzy engineering goals into a versioned, multi-module Typst project at `<YYYYMMDDTHHMMSSZ>-todo/` (strict ISO 8601 basic UTC format) with **zero Node/Bun/Python runtime dependencies** inside the skill itself. All deterministic validation, graph checking, and **RVTM / VCRM (IADT)** derivation run natively inside Typst via `typst eval --in` (the deprecated `typst query` CLI is forbidden).

## Install

```bash
# Install
bunx skills add Ebotian/ebt-basic-goal

# Install globally & update later
bunx skills add Ebotian/ebt-basic-goal -g
bunx skills update -g
```

### Requirements

- `typst >= 0.15` (uses `typst eval --in`, `--input`, and `query(...)` inside expressions).
- Not an MCP server: concrete language parsing, import-graph inspection, literature search, and benchmark probes are delegated to the Agent using the target repository's native toolchain.

## Core Design Pillars

### 1. Target Program Objectives
Optimize the target program under explicit budgets and trade-offs:

$$\min\bigl(T_{\text{exec}},\; S_{\text{space}},\; -\text{SNR}\bigr)$$

SNR covers **both** surfaces:
- **Runtime SNR**: information density, compression ratio, signal fidelity over state/wire/features.
- **Static SNR**: zero-redundancy code, minimal API surface, high-signal logs/configs/errors.

### 2. Target Program Algorithmic Priors
Apply four default search priors to core target-program operators:

- **Parallel > Serial** (associative reductions, divide-and-conquer, data parallelism, pipelines)
- **Probabilistic > Deterministic** (bounded $(\varepsilon, \delta)$ sketches, randomized/sampling/approximate methods)
- **Rolling > Static** (online/streaming/bounded sliding window, incremental $s_{t+1} = F(s_t, x_t)$)
- **Continuous > Discrete** (continuous relaxation, smooth kernels, monotonic/differentiable tuning)

Any deviation from a prior (`mode: "deviated"`) **MUST** include a structured `basis` (`complexity | probe | invariant | budget`), substantive `justification` (non-placeholder, `>= 12` chars), and cited `evidence` IDs (required for `complexity`, `probe`, `budget`). Typst checks structure; human/peer review checks semantic soundness.

### 3. Structural Invariants & Auto-Derived RVTM / VCRM
- **Dual Strict DAG (exact SCC cycle diagnostics)**: file/module dependency graph AND function call graph MUST be acyclic; iterative Kosaraju SCC isolates exact cycle members without blaming downstream acyclic tail nodes.
- **Monotonic Layered Abstraction (Anti-Flat)**: every layer has a unique non-negative integer rank (`L0 < L1 < ... < Lk`); `L0` has zero efferent dependencies; upward dependencies are hard errors; flat layouts trigger errors/warnings; duplicate function names within a module are hard errors.
- **Global ID Uniqueness & Non-Empty Plan**: IDs are unique across all 9 entity tables; empty projects fail closed unless populated (zero mandatory requirements require an explicit `#delta(kind: "scope", ...)` targeting a goal).
- **High Cohesion / Low Coupling**: single-source specs auto-derive:
  - **VCRM** (`req-code` × RFC 2119 × `I/A/D/T` × verify level × `probe-rev` × declared probe)
  - **RVTM** (`Goal` → `req-code` → `Module/Fn` → `TODO` → direct latest `probe-run`, displaying both **declared** and **executed** command/`rev`)
  - Diagnostics: **Requirement Scatter**, **Afferent/Efferent Coupling** ($C_a, C_e$), **Instability** ($I = C_e / (C_a + C_e)$), and **Intra-module Cohesion**.

### 4. Document Contract & Traceable Probes
- **Content priority**: Mathematical / Formal > Code-as-IaC > Structured KV-pair > minimal prose.
- **Normative form**: RFC 2119 keywords + globally unique `req-code`, machine-introspectable via Typst compiler AST (`typst eval --in`).
- **Fixed 4-Source evidence per goal**: every `#goal` MUST link all four kinds (`code`, `paper`, `probe`, `oss`) via `evidence.goals`.
- **Safe-by-default probe records**: `#probe-run` defaults `status: ""` (fails unless explicitly `pass | fail | skip`), requires non-empty `cmd` for `pass`/`fail` (and `note` for `skip`), validates real Gregorian UTC timestamps (`YYYYMMDDTHHMMSSZ`), enforces unique `(target, ts, seq)` ordering, and requires direct command-matching & `probe-rev`-matching probes for requirements. External test/benchmark commands enforce numeric pass/fail thresholds; `#probe-run.artifact` points to raw logs; `metrics` KV fields are structured reporting metadata.
- **Separated static spec vs. dynamic state**: `assets/template/` is a clean fail-closed starter; `assets/example/` holds a worked reference example (`spec/` + `state/`).

## Quick Verification Commands

Inside any `<YYYYMMDDTHHMMSSZ>-todo/` directory:

```bash
# Pre-execution static gate (must pass before writing production code)
typst eval --in main.typ --input phase=pre '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty

# In-flight dynamic sync gate
typst eval --in main.typ --input phase=sync '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty

# Strict mode (warnings also fail)
typst eval --in main.typ --input phase=sync --input strict=true '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty

# Closure gate + phase-matched PDF archive (never renders PRE PASS on unverified POST)
typst eval --in main.typ --input phase=post '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty && typst compile main.typ --input phase=post report.pdf

# Extract derived matrices as JSON
typst eval --in main.typ 'query(<rvtm>).first().value' --pretty
typst eval --in main.typ 'query(<vcrm>).first().value' --pretty
typst eval --in main.typ 'query(<metrics>).first().value' --pretty
```

## Repository Structure

```text
ebt-basic-goal/
├── LICENSE
├── README.md
└── skills/
    └── ebt-basic-goal/
        ├── SKILL.md
        ├── references/
        │   ├── algorithm-priors.md
        │   ├── rvtm-vcrm.md
        │   └── typst-eval.md
        └── assets/
            ├── template/       # Clean fail-closed starter (main.typ + lib/ + blank spec/ & state/)
            │   ├── main.typ
            │   ├── lib/        # schema.typ, graph.typ, rvtm.typ, checks.typ
            │   ├── spec/       # Blank starter scaffolds
            │   └── state/      # Blank starter scaffolds
            └── example/        # Worked streaming KLL quantile reference (spec/ + state/ only)
```

## License

Licensed under the [Apache License, Version 2.0](./LICENSE).
