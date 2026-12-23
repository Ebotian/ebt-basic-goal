# High Cohesion / Low Coupling → RVTM & VCRM Derivation

In `ebt-basic-goal`, **VCRM** and **RVTM** are never hand-maintained tables. They are **deterministically derived** inside `lib/rvtm.typ` from single-source `#req`, `#module`, `#todo`, and `#probe-run` declarations.

## 1. Verification Priority Hierarchy & Hard Domain Mandates

Every `#req` is governed by a strict 4-tier verification priority order:

$$\text{FV (`fv`: 形式化验证)} \;>\; \text{Live (`live`: 实测—实际环境实际工具真实运行)} \;>\; \text{Regression (`regression`: 回归测试—已有)} \;>\; \text{Point (`point`: 构造点测)}$$

| Tier (`verify-tier`) | Meaning | Qualifying Execution / Tooling | Forbidden Pseudo-Equivalents | Required `IADT` |
| :--- | :--- | :--- | :--- | :--- |
| **`fv`** | Formal Verification (`形式化验证`) | Machine-checked theorem provers (Lean 4, Coq/Rocq, Isabelle, Verus, Creusot, Dafny, F\*), bounded/symbolic model checkers & SMT solvers (Kani, CBMC, Z3, CVC5, Bitwuzla, TLA+, Alloy, Alive2, CrossHair exhaustive), or proven-complete finite-domain exhaustion. | Random fuzzing / finite-sample `proptest` / `Hypothesis`, ordinary typecheckers/linters, or prose LaTeX proofs without an executable proof command. | Must include `A` |
| **`live`** | Live Empirical Execution (`实测：实际环境实际工具真实运行`) | Executing the real compiled artifact/service/CLI with real target tools against real files/workloads in the actual target OS/hardware/ABI environment. | In-memory mocks/stubs, fake byte buffers substituting real binary files, `--dry-run`, or isolated unit harnesses bypassing real binary/IO boundaries. | Must include `T` or `D` |
| **`regression`** | Pre-existing Regression Suite (`回归测试：已有`) | Running test suites, golden corpora, or conformance harnesses that **already existed** in the repository/baseline prior to the change (MUST cite `code` or `probe` `#evidence`). | Newly authored unit/example tests written alongside the new code (those are `point`, NEVER `regression`). | Must include `T` |
| **`point`** | Constructed Point Test (`构造点测`) | Hand-crafted discrete input/output assertions authored for isolated new logic (lowest strength; proves behavior only at sampled points). | Never valid as a substitute for `fv` on explicit formulas or `live` on binary files. | Must include `T` |

### Non-Negotiable Hard Domain Floors (`lib/checks.typ`)
1. **Binary Files Mandate (`binary: true` $\implies$ `"live"` in `verify-tier`)**:
   - Applies whenever a requirement produces, consumes, parses, links, patches, inspects, or executes **binary files or binary formats** (ELF/PE/Mach-O, `.so`/`.dll`/`.a`/`.o`, DWARF, Wasm/bytecode/SPIR-V/PTX/eBPF, firmware, binary wire/disk codecs such as custom binary framing/Protobuf/Parquet/SQLite/archives/media, or standalone compiled binary CLIs).
   - Must execute with real tools in the real target environment (`live`). Formal verification (`fv`) alone does NOT waive `live` on binary files because formal models abstract away real ABI, endianness, alignment, loader, and syscall behavior.
2. **Explicit Mathematical Formula Mandate (`formula: true` $\implies$ `"fv"` in `verify-tier`)**:
   - Applies whenever an `#algo` or `#req` involves an **explicit mathematical formula, equation, recurrence ($s_{t+1} = F(s_t, x_t)$), algebraic law (e.g., monoid associativity, encode/decode bijection), conservation invariant, exact bit/modular/CRC/ULP arithmetic identity, or $(\varepsilon, \delta)$ error bound**.
   - Every `#algo` explicitly sets `formula: true | false`; any `formula: true` `#algo` MUST be covered by at least one non-dropped `#req` with `formula: true` and `"fv"`. Empirical/point tests never waive `fv` on explicit formulas.
3. **Intersection (`binary: true` AND `formula: true` $\implies$ `verify-tier: ("fv", "live")`)**:
   - Multi-tier requirements MUST declare distinct commands per tier via `probes: (fv: "<prover-cmd>", live: "<real-env-binary-cmd>")` (reusing identical commands across tiers is rejected) and record passing `#probe-run` entries for **both** tiers.
4. **Degradation Justification**:
   - Every `#req` explicitly sets `binary: true | false` and `formula: true | false` (defaults are `none` and fail closed).
   - Choosing only `"regression"` or `"point"` (neither `"fv"` nor `"live"`) is permitted ONLY when `binary: false` and `formula: false`, and MUST provide a substantive `tier-justification` (`>= 12` chars, non-placeholder).

## 2. VCRM (Verification Cross-Reference Matrix)

Maps each requirement to its normative strength, `binary`/`formula` surfaces (`Surf`: `B`, `F`, `B+F`, `—`), ordered `verify-tier`, **IADT** verification methods, and verification revision (`probe-rev`):

| Code | Method | Typical Use |
| :--- | :--- | :--- |
| `I` | Inspection | Code/config review, static schema audit, DAG/layer inspection |
| `A` | Analysis | Formal verification proof (`fv`), SMT/model-checker discharge, asymptotic complexity & $(\varepsilon, \delta)$ bound proof |
| `D` | Demonstration | Live real-environment end-to-end tool execution (`live`) observed against expected behavior |
| `T` | Test | Automated `live`, `regression`, or `point` probe (or solver harness) returning exit code `0` + raw artifacts |

Every mandatory requirement (`MUST`, `MUST NOT`, `SHALL`, `SHALL NOT`, `REQUIRED`) MUST define explicit `binary`/`formula` booleans, non-empty `verify-tier` in priority order, coherent `IADT` methods, at least one owner, at least one evidence ID, non-empty declared probe command(s) for every tier, `probe-rev >= 1`, and at least one non-dropped `#todo`.

## 3. RVTM (Requirements Verification Traceability Matrix)

Connects the full verification chain:

$$\text{Goal} \;\longrightarrow\; \text{req-code (Surf + Tier)} \;\longrightarrow\; \text{Owner (mod::fn)} \;\longrightarrow\; \text{TODO status} \;\longrightarrow\; \text{Direct per-tier probe-runs (by (ts, seq))}$$

Key integrity guarantees enforced by `lib/rvtm.typ` and `lib/checks.typ`:
1. **Direct per-tier coverage only**: a requirement's status is aggregated strictly across every tier in `req.verify-tier` from probes whose `targets` explicitly include `req.id` AND whose `tier` matches that tier. A TODO-only probe or a `point` probe can NEVER satisfy or override an `fv` or `live` requirement.
2. **Per-tier command & revision matching**: each required tier `t` passes ONLY when its chronologically latest probe `p` (for `(req.id, t)`) has `p.status == "pass"`, `p.cmd == req.tier_probes[t]`, AND `p.probe_rev == req.probe_rev`. Multi-tier requirements (`("fv", "live")`) reach overall `pass` ONLY when **all** declared tiers pass and match; partial completion remains `untested`/`stale`/`fail`.
3. **Strict `(ts, seq)` ordering**: `probe-run.ts` is checked against the real Gregorian calendar (`YYYYMMDDTHHMMSSZ`, leap-year aware). Same `(target, ts, seq)` collisions are hard errors; increment `seq` (`0, 1, 2...`) for deterministic sub-second ordering.
4. **Threshold & closure responsibility**: pass/fail assertions belong to the **external prover/live/test command** (exit `0` = `pass`, non-zero = `fail`). At `phase=post`, all mandatory requirements — plus any active (non-dropped) `binary: true` (`live`) or `formula: true` (`fv`) requirements — MUST pass.

## 4. Cohesion & Coupling Diagnostics

| Metric | Formula | Target / Diagnostic |
| :--- | :--- | :--- |
| **Requirement Scatter** | $\| \{ m : (m \text{ or } m::f) \in \text{owners}(r) \} \|$ | Ideal: `1`. Warning when `> 2` (indicates split responsibility / high coupling across modules). |
| **Afferent Coupling ($C_a$)** | Number of distinct modules depending on $m$ | High $C_a$ is expected and healthy at `L0` foundation modules. |
| **Efferent Coupling ($C_e$)** | Number of distinct modules $m$ depends on | Ideal: low (`0` at `L0`). Warning when `> 4`. |
| **Instability ($I$)** | $C_e / (C_a + C_e)$ (`0.0` if isolated) | `L0` foundation targets $I \to 0$; top-level entry/adapters tolerate higher $I$. |
| **Intra-module Cohesion** | $E_{\text{in}} / (E_{\text{in}} + E_{\text{out}})$ (`1.0` if no fn edges) | Higher is better (logic collaborates internally rather than reaching outside). Warning when `< 0.3`. |

## 5. Exact Cycle Diagnostics & Anti-Flat Layered Abstraction

- **Exact cycle members (Kosaraju SCC)**: `lib/graph.typ` uses iterative Kahn's algorithm for topological order + blocked nodes, and iterative Kosaraju SCC so cycle errors report **only actual cycle members** (never downstream acyclic tail nodes).
- Assign every module a layer with a **unique non-negative integer `rank`** (`L0` deepest foundation, strictly increasing rank upward).
- `L0` modules MUST have `deps: ()` (`C_e = 0`).
- Upward edges (`rank(src) < rank(dst)`) are hard errors.
- Duplicate function names inside the same module are hard errors.
- Same-layer edges (`rank(src) == rank(dst)` for `rank > 0`) emit warnings.
- Avoid both flat dumps (error: `>= 3` modules in `< 2` layers, or `>= 4` modules at path depth `<= 1`; warning: `> 6` direct modules in one dir) and empty pass-through wrapper layers.

## 6. Language-Agnostic Spec-vs-Code Drift Check (Agent Responsibility)

Because `ebt-basic-goal` is NOT an MCP server and ships no language-specific parser, the Agent MUST verify that the real codebase honors `spec/30-topology.typ` during `phase=sync` and `phase=post`, using the repository's native tooling:
- **Rust**: `cargo tree` / `cargo metadata` / `ast-grep` for `use`/`mod` edges.
- **TypeScript/JS**: `madge --circular`, `dependency-cruiser`, or `ast-grep` for `import`/`export`.
- **Python**: `import-linter`, `pydeps`, `ruff`, or AST scan of `import`/`from`.
- **Go**: `go list -f '{{.ImportPath}} {{.Imports}}' ./...` (Go enforces acyclic packages natively).

Record any drift probe result in `state/probes.typ` or adjust `spec/30-topology.typ` + `state/changelog.typ` (`#delta`).
