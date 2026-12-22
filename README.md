# ebt-basic-goal

A pure, language-agnostic, spec-driven `goal-todo` Agent Skill powered by **Typst >= 0.15**.

It turns fuzzy engineering goals into a versioned, multi-module Typst project at `<YYYYMMDDTHHMMSSZ>-todo/` (strict ISO 8601 basic UTC format) with **zero Node/Bun/Python runtime dependencies** inside the skill itself. All deterministic validation, graph checking, and **RVTM / VCRM (IADT)** derivation run natively inside Typst via `typst eval --in` (the deprecated `typst query` CLI is forbidden).

## Install

```bash
npx skills add Ebotian/ebt-basic-goal
# or with bun
bunx skills add Ebotian/ebt-basic-goal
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

Any deviation from a prior (`mode: "deviated"`) **MUST** include a non-empty quantified `justification` (complexity bound, hard invariant, or probe measurement).

### 3. Structural Invariants & Auto-Derived RVTM / VCRM
- **Dual Strict DAG**: file/module dependency graph AND function call graph MUST be acyclic (`kahn-check`).
- **Monotonic Layered Abstraction (Anti-Flat)**: every module belongs to a ranked layer (`L0 < L1 < ... < Lk`); `L0` has zero efferent dependencies; upward dependencies are hard errors; flat layouts trigger errors/warnings.
- **High Cohesion / Low Coupling**: single-source specs auto-derive:
  - **VCRM** (`req-code` × RFC 2119 × `I/A/D/T` × verify level × probe)
  - **RVTM** (`Goal` → `req-code` → `Module/Fn` → `TODO` → latest `probe-run`)
  - Diagnostics: **Requirement Scatter**, **Afferent/Efferent Coupling** ($C_a, C_e$), **Instability** ($I = C_e / (C_a + C_e)$), and **Intra-module Cohesion**.

### 4. Document Contract
- **Content priority**: Mathematical / Formal > Code-as-IaC > Structured KV-pair > minimal prose.
- **Normative form**: RFC 2119 keywords + unique `req-code`, machine-introspectable via Typst compiler AST (`typst eval --in`).
- **4-Source evidence intake**: `code` (repo inspection), `paper` (literature/specs), `probe` (executed tests/benchmarks), `oss` (existing open-source comparison).
- **Separated static spec vs. dynamic state**: `spec/` changes infrequently (tracked with `#delta` in `state/changelog.typ`); `state/` updates incrementally during implementation.

## Quick Verification Commands

Inside any `<YYYYMMDDTHHMMSSZ>-todo/` directory:

```bash
# Pre-execution static gate (must pass before writing production code)
typst eval --in main.typ --input phase=pre \
  '{ let r = query(<check-report>).first().value; assert(r.ok, message: r.errors.join("\n")); r }' --pretty

# In-flight dynamic sync gate (enforces verified TODOs have passing latest probes & verified deps)
typst eval --in main.typ --input phase=sync \
  '{ let r = query(<check-report>).first().value; assert(r.ok, message: r.errors.join("\n")); r }' --pretty

# Strict mode (warnings also fail)
typst eval --in main.typ --input phase=sync --input strict=true \
  '{ let r = query(<check-report>).first().value; assert(r.ok, message: r.errors.join("\n") + "\n" + r.warnings.join("\n")); r }' --pretty

# Closure gate before delivery
typst eval --in main.typ --input phase=post \
  '{ let r = query(<check-report>).first().value; assert(r.ok, message: r.errors.join("\n")); r }' --pretty

# Extract derived matrices as JSON
typst eval --in main.typ 'query(<rvtm>).first().value' --pretty
typst eval --in main.typ 'query(<vcrm>).first().value' --pretty
typst eval --in main.typ 'query(<metrics>).first().value' --pretty

# Compile archived PDF with live dashboard, VCRM, RVTM & coupling tables
typst compile main.typ report.pdf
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
            └── template/
                ├── main.typ
                ├── lib/        # schema.typ, graph.typ, rvtm.typ, checks.typ
                ├── spec/       # 00-goal, 10-evidence, 20-algorithm, 30-topology, 40-requirements
                └── state/      # todo.typ, probes.typ, changelog.typ
```

## License

Licensed under the [Apache License, Version 2.0](./LICENSE).
