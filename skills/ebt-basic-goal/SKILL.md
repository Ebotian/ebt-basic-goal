---
name: ebt-basic-goal
description: >-
  Create and maintain formal, spec-driven goal-todo engineering projects as multi-module
  Typst (>= 0.15) workspaces in strict ISO 8601 basic UTC directories (<YYYYMMDDTHHMMSSZ>-todo/).
  Enforces target-program objectives min(T_exec, S_space, -SNR), algorithmic priors
  (Parallel > Serial, Probabilistic > Deterministic, Rolling > Static, Continuous > Discrete)
  with structured deviation proofs, dual strict DAGs (file imports + function calls, exact SCC),
  anti-flat layering, RFC 2119 + globally unique req-code traceability, fixed 4-source evidence
  per goal, and auto-derived RVTM/VCRM (IADT) with pre/sync/post gates via `typst eval --in`.
  Use when planning non-trivial programs or refactors requiring rigorous specs and live
  verification; skip trivial edits or quick Q&A.
license: Apache-2.0
compatibility: Requires typst >= 0.15 (uses `typst eval --in`; the deprecated `typst query` CLI is forbidden).
---

# ebt-basic-goal

Pure, language-agnostic, spec-driven `goal-todo` workflow. **No MCP server, no Node/Bun/Python runtime dependencies inside the skill** — only `typst >= 0.15`. Concrete codebase inspection, import-DAG verification, literature search, and benchmarks are performed by the Agent using the target repository's native tools.

## Core Contract

- **Workspace directory**: strict ISO 8601 basic UTC format to the second: `$(date -u +%Y%m%dT%H%M%SZ)-todo/` (no colons, sortable, cross-platform). Always create exclusively with `mkdir "$DIR" || exit 1`.
- **Starter vs. Example**: `./assets/template/` is a **blank fail-closed starter** (zero fake goals, `verified` TODOs, or `pass` probes). Refer to `./assets/example/` for a worked KLL quantile reference (`spec/` + `state/`).
- **Content priority**: Mathematical / Formal > Code-as-IaC > Structured KV-pair > minimal prose.
- **Form**: Typst `>= 0.15` AST-introspectable metadata + RFC 2119 keywords + **globally unique IDs** across all 9 entity tables.
- **CLI rule**: NEVER invoke the deprecated `typst query` CLI. Always use `typst eval --in main.typ ...` with `if not r.ok { panic((r.errors + r.warnings).join("\n")) }` (never `assert(..., message: r.errors.join("\n"))`, because `().join("\n")` returns `none` in Typst 0.15).
- **Target program objectives**: `min(T_exec, S_space, -SNR)` covering both **runtime SNR** and **static SNR**.
- **Target program algorithmic priors** (see [algorithm-priors.md](./references/algorithm-priors.md)):
  1. `Parallel > Serial`
  2. `Probabilistic > Deterministic`
  3. `Rolling > Static`
  4. `Continuous > Discrete`
  - Every `#algo` MUST record all four priors. Any `mode: "deviated"` MUST include `basis` (`complexity | probe | invariant | budget`), substantive `justification` (non-placeholder, `>= 12` chars), and cited `evidence` IDs (mandatory for `complexity`, `probe`, `budget`). Typst checks structure; human/peer review validates semantic soundness.
- **Target program structural invariants** (see [rvtm-vcrm.md](./references/rvtm-vcrm.md)):
  - **Dual strict DAG**: file/module import graph AND function call graph MUST be acyclic (Kosaraju SCC isolates exact cycle members; duplicate function names per module are hard errors).
  - **Anti-flat layered abstraction**: unique non-negative integer layer ranks (`L0 < L1 < ... < Lk`), `L0` has zero efferent deps, zero upward deps, no root-level flat dumps.
  - **High Cohesion / Low Coupling**: auto-derived into **VCRM (IADT)**, **RVTM** (declared vs. executed probe command & `rev`), scatter, $C_a$, $C_e$, instability $I$, and intra-module cohesion.

## Workflow

### 1. Initialize Workspace (Fail-Closed & Atomic)
Create the UTC timestamped directory exclusively so re-running within the same second never overwrites edits, then copy the clean starter from `./assets/template/`:

```bash
DIR="$(date -u +%Y%m%dT%H%M%SZ)-todo"
mkdir "$DIR" || { echo "Refusing to overwrite existing $DIR" >&2; exit 1; }
cp -r "<skill-dir>/assets/template/." "$DIR/"
```

Preserve the 3-layer separation inside `$DIR/`:
- `lib/` — immutable Typst kernel (`schema.typ`, `graph.typ`, `rvtm.typ`, `checks.typ`)
- `spec/` — low-frequency design spec (`00-goal`, `10-evidence`, `20-algorithm`, `30-topology`, `40-requirements`)
- `state/` — high-frequency execution log (`todo.typ`, `probes.typ`, `changelog.typ`)

### 2. 4-Source Parallel Evidence Intake
Gather all four evidence kinds in parallel for **every `#goal`** using the target repo's tools, search, and shell probes:
1. `code`: inspect real repository modules, hot paths, and constraints (`file:line` pointers).
2. `paper`: check primary literature, RFCs, or formal bounds relevant to the algorithm (verify exact theorem assumptions).
3. `probe`: run fast empirical probes/benchmarks against the current environment or baseline.
4. `oss`: compare mature open-source implementations (complexity, bounds, API footprint).

Link each `#evidence` record to its goal(s) via `goals: ("GOAL-001",)`. Record only structured conclusions, metric KV pairs, and pointers — do NOT dump raw logs into `.typ` files.

### 3. Author Target Spec (`spec/*.typ` + initial `state/todo.typ`)
1. `spec/00-goal.typ`: define non-empty numeric budgets for `time-budget`, `space-budget`, `snr-runtime`, `snr-static`, and explicit `tradeoffs`.
2. `spec/20-algorithm.typ`: formalize each core operator with complexity bounds, exact error bound (state whether error acts on *rank* or *value*), all 4 priors (`adopted` or `deviated` with `basis`, `evidence`, `justification`), and cited `evidence` IDs.
3. `spec/30-topology.typ`: define layers with unique non-negative integer `rank` (`L0` = foundation, zero deps), modules with POSIX paths and `deps`, and unique functions with `deps` (`"local_fn"` or `"mod.id::fn"`). Ensure cross-module function deps also appear in `module.deps`.
4. `spec/40-requirements.typ`: write RFC 2119 requirements with globally unique `req-code`, `owners`, `algo`, `evidence`, `verify-method` (`I`/`A`/`D`/`T`), `verify-level`, deterministic `probe` command, and `probe-rev` (integer `>= 1`; bump whenever command or acceptance thresholds change).
5. `state/todo.typ`: decompose execution into an acyclic DAG of `#todo` items covering every mandatory `req-code` (or add a `#delta(kind: "scope", targets: ("GOAL-001",))` waiver if zero mandatory reqs are intentional).

### 4. Pre-Execution Static Gate (`phase=pre`)
Before writing production code, run the gate inside `$DIR/` (full command reference in [typst-eval.md](./references/typst-eval.md)):

```bash
typst eval --in main.typ --input phase=pre '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty
```

Resolve every error. Pass `--input strict=true` to fail on warnings too.

### 5. In-Flight Dynamic Sync (`phase=sync`)
While implementing the target program:
1. Run real, language-native verification and import-DAG checks for the repository's actual language (verify real code matches `spec/30-topology.typ`!).
2. **Threshold responsibility**: the external test/benchmark command enforces pass/fail thresholds (exit `0` = `pass`, non-zero = `fail`). Store raw output pointers in `#probe-run.artifact`; `#probe-run.metrics` is display/reporting metadata only.
3. Append a `#probe-run` entry to `state/probes.typ` with:
   - valid Gregorian UTC `ts` (`$(date -u +%Y%m%dT%H%M%SZ)`),
   - `seq` (`0, 1, 2, ...` to disambiguate multiple probes sharing the same target and second),
   - explicit `targets` (include each verified `req-code` directly; TODO-only probes never satisfy a requirement!),
   - explicit `status` (`"pass"` | `"fail"` | `"skip"`; default is `""` and fails),
   - non-empty `cmd` matching the requirement's declared `probe` and `probe-rev` (for `pass`/`fail`), or non-empty `note` (for `skip`).
4. Update `#todo` status in `state/todo.typ` (`pending` → `active` → `verified` or `blocked`/`dropped`). Never mark a TODO `verified` without direct matching `pass` probes on its requirements and verified upstream deps.
5. If empirical probes invalidate a spec assumption or threshold, update `spec/*.typ` in place (bump `probe-rev` when acceptance criteria change) and append a `#delta` entry in `state/changelog.typ`.
6. Re-run the `sync` gate:

```bash
typst eval --in main.typ --input phase=sync '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty
```

### 6. Delivery Closure Gate (`phase=post`) & Phase-Matched Archive
Chain the `post` gate directly to compilation with the **same** `--input phase=post` (and `--input strict=true` if strict) so archived PDFs never display `PRE PASS` on an unverified project:

```bash
typst eval --in main.typ --input phase=post '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty && typst compile main.typ --input phase=post report.pdf
```

## Validation Checklist
- [ ] Workspace directory matches `YYYYMMDDTHHMMSSZ-todo` and was created exclusively (`mkdir "$DIR" || exit 1`).
- [ ] Started from clean blank `./assets/template/` (no inherited example `verified`/`pass` records).
- [ ] `typst query` CLI is never used; all gates use the unified `panic(...)` expression via `typst eval --in`.
- [ ] `phase=pre` passes before editing target production code.
- [ ] Real codebase import/call structure matches `spec/30-topology.typ` (drift checked via target-language tools).
- [ ] External probe commands enforce thresholds; raw output pointers live in `artifact`; `probe-rev` matches.
- [ ] `phase=post` gate AND phase-matched `typst compile main.typ --input phase=post report.pdf` both exit `0`.

## References
- [algorithm-priors.md](./references/algorithm-priors.md) — Target-program 4 priors, dual-SNR, structured deviation proofs, and anti-pseudo-formalism rules.
- [rvtm-vcrm.md](./references/rvtm-vcrm.md) — High-cohesion / low-coupling diagnostics, IADT, direct probe rules, RVTM/VCRM derivation, and language-agnostic drift checks.
- [typst-eval.md](./references/typst-eval.md) — Typst `>= 0.15` `typst eval --in` recipes, unified `panic` gate pattern, and metadata pitfalls.
