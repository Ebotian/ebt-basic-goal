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

### 3. Verification Priority & Hard Domain Mandates
Every `#req` and `#probe-run` enforces a strict 4-tier verification priority hierarchy:

$$\text{FV (形式化验证, \texttt{fv})} \;>\; \text{实测 (实际环境实际工具真实运行, \texttt{live})} \;>\; \text{回归测试 (已有, \texttt{regression})} \;>\; \text{构造点测 (\texttt{point})}$$

- **Fail-closed surface declarations**: every `#algo` declares `formula: true | false`, and every `#req` declares `binary: true | false`, `formula: true | false`, and `verify-tier` (defaulting to `none`/`()` and failing closed if omitted).
- **Involving binary files $\implies$ MUST run `live` (`涉及二进制文件的必须实测`)**: requirements touching binary files, binary wire/storage formats, bytecode/firmware, or compiled executables (`binary: true`) **MUST** include `"live"` in `verify-tier` (real execution with real tools on real binary artifacts in the target environment; never mocked or waived by `fv` alone).
- **Involving explicit mathematical formulas $\implies$ MUST run `fv` (`涉及明确数学公式的必须FV`)**: operators and requirements involving explicit mathematical formulas, state recurrences, algebraic laws, or error inequalities (`formula: true`) **MUST** include `"fv"` in `verify-tier` (machine-checked proof/solver/model-check such as Lean 4, Coq/Rocq, Isabelle, Kani, CBMC, Z3/CVC5, TLA+, or Alive2; finite point tests or random sampling do not count as `fv`).
- **Dual mandate intersection**: when both `binary: true` and `formula: true` hold, `verify-tier` **MUST** be `("fv", "live")` with distinct per-tier commands in `probes: (fv: "...", live: "...")` and separate passing `#probe-run` records per tier.
- **Degradation proof & anti-gaming**: dropping below `"live"` to `"regression"` or `"point"` (allowed only when `binary: false` and `formula: false`) requires a substantive `tier-justification` (`>= 12` chars). `"regression"` requires citing pre-existing `code`/`probe` `#evidence` so newly written point tests cannot masquerade as existing regression suites.

### 4. Structural Invariants & Auto-Derived RVTM / VCRM
- **Dual Strict DAG (exact SCC cycle diagnostics)**: file/module dependency graph AND function call graph MUST be acyclic; iterative Kosaraju SCC isolates exact cycle members without blaming downstream acyclic tail nodes.
- **Monotonic Layered Abstraction (Anti-Flat)**: every layer has a unique non-negative integer rank (`L0 < L1 < ... < Lk`); `L0` has zero efferent dependencies; upward dependencies are hard errors; flat layouts trigger errors/warnings; duplicate function names within a module are hard errors.
- **Global ID Uniqueness & Non-Empty Plan**: IDs are unique across all 11 entity tables; empty projects fail closed unless populated (zero mandatory requirements require an explicit `#delta(kind: "scope", ...)` targeting a goal).
- **High Cohesion / Low Coupling**: single-source specs auto-derive:
  - **VCRM** (`req-code` × RFC 2119 × `binary`/`formula` surfaces × `verify-tier` × `I/A/D/T` × verify level × `probe-rev` × declared probes)
  - **RVTM** (`Goal` → `req-code` → `verify-tier` → `Module/Fn` → `TODO` → direct per-tier `probe-run`s, displaying both **declared** and **executed** commands/`rev`)
  - **Delivery Matrix** (`#cicd` live status + ordered `#commit` abstraction chain)
  - Diagnostics: **Requirement Scatter**, **Afferent/Efferent Coupling** ($C_a, C_e$), **Instability** ($I = C_e / (C_a + C_e)$), and **Intra-module Cohesion**.

### 5. Commit Chain & Mandatory CI/CD Discipline
- **Abstraction-level commit chain (`#commit`)**: commits MUST form a linear, bottom-up topological chain aligned with abstraction layers (`L0` -> `L1` -> ... -> `Lk`, plus isolated `spec | ci | docs | release` commits and justified `cross-layer` commits). Monolithic mega-commits collapsing all layers, WIP/fixup noise, layer-inverted commits, and unverified commits fail validation.
- **Mandatory CI/CD pipeline (`#cicd`)**: every `#goal` MUST define a real CI + CD specification (`ci-steps`, `cd-mode`, `cd-steps`, substantive `rollback`, `probe`) and pass workflow lint + a real `"live"` `#probe-run` (with non-empty run/log `artifact`) before `phase=post` closure.

### 6. Document Contract & Traceable Probes
- **Content priority**: Mathematical / Formal > Code-as-IaC > Structured KV-pair > minimal prose.
- **Normative form**: RFC 2119 keywords + globally unique `req-code`, machine-introspectable via Typst compiler AST (`typst eval --in`).
- **Fixed 4-Source evidence per goal**: every `#goal` MUST link all four kinds (`code`, `paper`, `probe`, `oss`) via `evidence.goals`.
- **Safe-by-default probe records**: `#probe-run` defaults `status: ""` and `tier: ""` (fails unless explicitly `pass | fail | skip` and `fv | live | regression | point` matching the target `#req.verify-tier`), requires non-empty `cmd` for `pass`/`fail` (and `note` for `skip`), validates real Gregorian UTC timestamps (`YYYYMMDDTHHMMSSZ`), enforces unique `(target, ts, seq)` ordering, and requires direct per-tier command-matching & `probe-rev`-matching probes across every declared tier on a requirement. External prover/live/test commands enforce pass/fail thresholds; `#probe-run.artifact` points to raw logs; `metrics` KV fields are structured reporting metadata.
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
typst eval --in main.typ 'query(<delivery>).first().value' --pretty
```

## Repository Structure

```text
ebt-basic-goal/
├── .github/
│   └── workflows/
│       └── ci.yml              # Automated lint, commit-chain, Typst gate & CD release pipeline
├── LICENSE
├── README.md
├── tests/
│   └── verify-skill.sh         # Typst >= 0.15 positive/negative gate & commit-chain test suite
└── skills/
    └── ebt-basic-goal/
        ├── SKILL.md
        ├── references/
        │   ├── algorithm-priors.md
        │   ├── commit-cicd.md
        │   ├── rvtm-vcrm.md
        │   └── typst-eval.md
        └── assets/
            ├── template/       # Clean fail-closed starter (main.typ + lib/ + blank spec/ & state/)
            │   ├── main.typ
            │   ├── lib/        # schema.typ, graph.typ, rvtm.typ, checks.typ
            │   ├── spec/       # Blank starter scaffolds (00-goal .. 50-delivery)
            │   └── state/      # Blank starter scaffolds (todo, probes, commits, changelog)
            └── example/        # Worked streaming KLL quantile reference (spec/ + state/ only)
```

## License

Licensed under the [Apache License, Version 2.0](./LICENSE).
