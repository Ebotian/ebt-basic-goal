---
name: ebt-basic-goal
description: >-
  Create and maintain formal, spec-driven goal-todo engineering projects as multi-module
  Typst (>= 0.15) workspaces in strict ISO 8601 basic UTC directories (<YYYYMMDDTHHMMSSZ>-todo/).
  Enforces target-program objectives min(T_exec, S_space, -SNR), algorithmic priors
  (Parallel > Serial, Probabilistic > Deterministic, Rolling > Static, Continuous > Discrete)
  with deviation proofs, dual strict DAGs (file imports + function calls), anti-flat layering,
  RFC 2119 + req-code traceability, 4-source evidence intake, and auto-derived RVTM/VCRM (IADT)
  with pre/sync/post gates via `typst eval --in`. Use when planning non-trivial programs or
  refactors requiring rigorous specs and live verification; skip trivial edits or quick Q&A.
license: Apache-2.0
compatibility: Requires typst >= 0.15 (uses `typst eval --in`; the deprecated `typst query` CLI is forbidden).
---

# ebt-basic-goal

Pure, language-agnostic, spec-driven `goal-todo` workflow. **No MCP server, no Node/Bun/Python runtime dependencies inside the skill** — only `typst >= 0.15`. Concrete codebase inspection, import-DAG verification, literature search, and benchmarks are performed by the Agent using the target repository's native tools.

## Core Contract

- **Workspace directory**: strict ISO 8601 basic UTC format to the second: `$(date -u +%Y%m%dT%H%M%SZ)-todo/` (no colons, sortable, cross-platform).
- **Content priority**: Mathematical / Formal > Code-as-IaC > Structured KV-pair > minimal prose.
- **Form**: Typst `>= 0.15` AST-introspectable metadata + RFC 2119 keywords + unique `req-code`.
- **CLI rule**: NEVER invoke the deprecated `typst query` CLI. Always use `typst eval --in main.typ ...` (the built-in `query(<label>)` function inside eval expressions IS required).
- **Target program objectives**: `min(T_exec, S_space, -SNR)` covering both **runtime SNR** (information density, compression, error fidelity) and **static SNR** (zero-redundancy code, minimal API, structured logs/errors).
- **Target program algorithmic priors** (see [algorithm-priors.md](./references/algorithm-priors.md)):
  1. `Parallel > Serial`
  2. `Probabilistic > Deterministic`
  3. `Rolling > Static`
  4. `Continuous > Discrete`
  - Every `#algo` MUST record all four priors. Any `mode: "deviated"` MUST include a non-empty quantified `justification`.
- **Target program structural invariants** (see [rvtm-vcrm.md](./references/rvtm-vcrm.md)):
  - **Dual strict DAG**: file/module import graph AND function call graph MUST be acyclic.
  - **Anti-flat layered abstraction**: ranked layers (`L0 < L1 < ... < Lk`), `L0` has zero efferent deps, zero upward deps, no root-level flat dumps.
  - **High Cohesion / Low Coupling**: auto-derived into **VCRM (IADT)**, **RVTM**, scatter, $C_a$, $C_e$, instability $I$, and intra-module cohesion.

## Workflow

### 1. Initialize Workspace
Create the UTC timestamped directory and copy the bundled template from `./assets/template/` relative to this `SKILL.md`:

```bash
DIR="$(date -u +%Y%m%dT%H%M%SZ)-todo"
mkdir -p "$DIR"
cp -r "<skill-dir>/assets/template/." "$DIR/"
```

Preserve the 3-layer separation inside `$DIR/`:
- `lib/` — immutable Typst kernel (`schema.typ`, `graph.typ`, `rvtm.typ`, `checks.typ`)
- `spec/` — low-frequency design spec (`00-goal`, `10-evidence`, `20-algorithm`, `30-topology`, `40-requirements`)
- `state/` — high-frequency execution log (`todo.typ`, `probes.typ`, `changelog.typ`)

### 2. 4-Source Parallel Evidence Intake
Gather all four evidence kinds in parallel using the target repo's tools, search, and shell probes:
1. `code`: inspect real repository modules, hot paths, and constraints (`file:line` pointers).
2. `paper`: check primary literature, RFCs, or formal bounds relevant to the algorithm.
3. `probe`: run fast empirical probes/benchmarks against the current environment or baseline.
4. `oss`: compare mature open-source implementations (complexity, bounds, API footprint).

**High-input, low-output compression**: record only structured conclusions, metric KV pairs, and pointers in `spec/10-evidence.typ`. Do NOT dump raw logs into `.typ` files.

### 3. Author Target Spec (`spec/*.typ` + initial `state/todo.typ`)
1. `spec/00-goal.typ`: define numeric budgets for `time-budget`, `space-budget`, `snr-runtime`, `snr-static`, and explicit `tradeoffs`.
2. `spec/20-algorithm.typ`: formalize each core operator with complexity bounds, error bound, all 4 priors (`adopted` or `deviated` + `justification`), and cited `evidence` IDs.
3. `spec/30-topology.typ`: define ranked layers (`L0` = foundation, zero deps), modules with POSIX paths and `deps`, and function-level `deps` (`"local_fn"` or `"mod.id::fn"`). Ensure cross-module function deps also appear in `module.deps`.
4. `spec/40-requirements.typ`: write RFC 2119 requirements with unique `req-code`, `owners`, `algo`, `evidence`, `verify-method` (subset of `I`, `A`, `D`, `T`), `verify-level`, and a deterministic `probe` command.
5. `state/todo.typ`: decompose execution into a DAG of `#todo` items covering every mandatory `req-code`.

### 4. Pre-Execution Static Gate (`phase=pre`)
Before writing production code, run the gate inside `$DIR/` (full command reference in [typst-eval.md](./references/typst-eval.md)):

```bash
typst eval --in main.typ --input phase=pre \
  '{ let r = query(<check-report>).first().value; assert(r.ok, message: r.errors.join("\n")); r }' --pretty
```

Resolve every error (DAG cycles, upward layer edges, flat layout, missing evidence kinds, unjustified prior deviations, uncovered `MUST` reqs). Review warnings (same-layer coupling, high scatter, high $C_e$, low cohesion); pass `--input strict=true` when enforcing zero warnings.

### 5. In-Flight Dynamic Sync (`phase=sync`)
While implementing the target program:
1. Run real, language-native verification and import-DAG checks for the repository's actual language (do NOT rely only on the declared spec graph — verify code matches spec!).
2. Append a `#probe-run` entry to `state/probes.typ` with strict UTC basic timestamp `$(date -u +%Y%m%dT%H%M%SZ)`, exact `cmd`, `status` (`pass`/`fail`/`skip`), and measured `metrics`.
3. Update `#todo` status in `state/todo.typ` (`pending` → `active` → `verified` or `blocked`/`dropped`). Never mark a TODO `verified` without a chronologically latest `pass` probe and verified upstream deps.
4. If empirical probes invalidate a spec assumption or budget, update `spec/*.typ` in place and append a `#delta` entry in `state/changelog.typ` (rolling horizon; keep `spec/` truthful, never append-only clutter).
5. Re-run the `sync` gate:

```bash
typst eval --in main.typ --input phase=sync \
  '{ let r = query(<check-report>).first().value; assert(r.ok, message: r.errors.join("\n")); r }' --pretty
```

### 6. Delivery Closure Gate (`phase=post`) & Archive
Before completing delivery:
1. Run `phase=post` gate (requires zero `blocked` TODOs, every mandatory `req-code` covered by `verified` TODOs and latest `pass` probe):

```bash
typst eval --in main.typ --input phase=post \
  '{ let r = query(<check-report>).first().value; assert(r.ok, message: r.errors.join("\n")); r }' --pretty
```

2. Export/inspect derived matrices as needed (`query(<rvtm>)`, `query(<vcrm>)`, `query(<metrics>)`) and compile the archived report:

```bash
typst compile main.typ report.pdf
```

## Validation Checklist
- [ ] Workspace directory matches `YYYYMMDDTHHMMSSZ-todo` (UTC, exact to second, no colons).
- [ ] `typst query` CLI is never used; all introspection uses `typst eval --in`.
- [ ] `phase=pre` passes before editing target production code.
- [ ] Real codebase import/call structure matches `spec/30-topology.typ` (drift checked via target-language tools).
- [ ] `phase=post` passes and `typst compile main.typ report.pdf` exits `0`.

## References
- [algorithm-priors.md](./references/algorithm-priors.md) — Target-program 4 priors, dual-SNR, deviation proof standard, anti-pseudo-formalism rules.
- [rvtm-vcrm.md](./references/rvtm-vcrm.md) — High-cohesion / low-coupling diagnostics, IADT definitions, RVTM/VCRM derivation, and language-agnostic drift checks.
- [typst-eval.md](./references/typst-eval.md) — Typst `>= 0.15` `typst eval --in` recipes and metadata pitfall notes.
