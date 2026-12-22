# High Cohesion / Low Coupling → RVTM & VCRM Derivation

In `ebt-basic-goal`, **VCRM** and **RVTM** are never hand-maintained tables. They are **deterministically derived** inside `lib/rvtm.typ` from single-source `#req`, `#module`, `#todo`, and `#probe-run` declarations.

## 1. VCRM (Verification Cross-Reference Matrix)

Maps each requirement to its normative strength and **IADT** verification methods:

| Code | Method | Typical Use |
| :--- | :--- | :--- |
| `I` | Inspection | Code/config review, static schema audit, DAG/layer inspection |
| `A` | Analysis | Asymptotic complexity proof, $(\varepsilon, \delta)$ error bound derivation, memory budget arithmetic |
| `D` | Demonstration | Interactive/end-to-end scenario output observed against expected behavior |
| `T` | Test | Automated unit, property, integration, or benchmark probe returning exit code `0` + metrics |

Every mandatory requirement (`MUST`, `MUST NOT`, `SHALL`, `SHALL NOT`, `REQUIRED`) MUST define at least one method in `IADT`, at least one owner, at least one evidence ID, a non-empty `probe` command, and at least one non-dropped `#todo`.

## 2. RVTM (Requirements Verification Traceability Matrix)

Connects the full verification chain:

$$\text{Goal} \;\longrightarrow\; \text{req-code} \;\longrightarrow\; \text{Owner (mod::fn)} \;\longrightarrow\; \text{TODO status} \;\longrightarrow\; \text{Latest probe-run (by UTC ts)}$$

Because `probe-run.ts` uses strict ISO 8601 basic UTC (`YYYYMMDDTHHMMSSZ`), lexicographic ordering equals chronological ordering. A newer `fail` probe automatically overrides an older `pass` probe and blocks `phase=sync` / `phase=post`.

## 3. Cohesion & Coupling Diagnostics

| Metric | Formula | Target / Diagnostic |
| :--- | :--- | :--- |
| **Requirement Scatter** | $\| \{ m : (m \text{ or } m::f) \in \text{owners}(r) \} \|$ | Ideal: `1`. Warning when `> 2` (indicates split responsibility / high coupling across modules). |
| **Afferent Coupling ($C_a$)** | Number of distinct modules depending on $m$ | High $C_a$ is expected and healthy at `L0` foundation modules. |
| **Efferent Coupling ($C_e$)** | Number of distinct modules $m$ depends on | Ideal: low (`0` at `L0`). Warning when `> 4`. |
| **Instability ($I$)** | $C_e / (C_a + C_e)$ (`0.0` if isolated) | `L0` foundation targets $I \to 0$; top-level entry/adapters tolerate higher $I$. |
| **Intra-module Cohesion** | $E_{\text{in}} / (E_{\text{in}} + E_{\text{out}})$ (`1.0` if no fn edges) | Higher is better (logic collaborates internally rather than reaching outside). Warning when `< 0.3`. |

In a well-factored, high-cohesion / low-coupling architecture, the RVTM exhibits a near-block-diagonal pattern: each requirement lands inside a single cohesive module and can be verified by an isolated probe.

## 4. Anti-Flat Layered Abstraction Rules

- Assign every module a ranked layer (`L0` deepest foundation, strictly increasing rank upward).
- `L0` modules MUST have `deps: ()` (`C_e = 0`).
- Upward edges (`rank(src) < rank(dst)`) are hard errors.
- Same-layer edges (`rank(src) == rank(dst)` for `rank > 0`) emit warnings (prefer extracting shared primitives down to a lower rank or merging tightly coupled peers).
- Avoid both extremes:
  - **Flat dump** (error: `>= 3` modules in `< 2` layers, or `>= 4` modules at path depth `<= 1`; warning: `> 6` direct modules in one dir).
  - **Empty pass-through layers** (every layer must own real invariants or complexity boundaries, never zero-value wrapper forwarding).

## 5. Language-Agnostic Spec-vs-Code Drift Check (Agent Responsibility)

Because `ebt-basic-goal` is NOT an MCP server and ships no language-specific parser, the Agent MUST verify that the real codebase honors `spec/30-topology.typ` during `phase=sync` and `phase=post`, using the repository's native tooling (examples):
- **Rust**: `cargo tree` / `cargo metadata` / `ast-grep` for `use`/`mod` edges.
- **TypeScript/JS**: `madge --circular`, `dependency-cruiser`, or `ast-grep` for `import`/`export`.
- **Python**: `import-linter`, `pydeps`, `ruff`, or AST scan of `import`/`from`.
- **Go**: `go list -f '{{.ImportPath}} {{.Imports}}' ./...` (Go enforces acyclic packages natively).

Record any drift probe result in `state/probes.typ` or adjust `spec/30-topology.typ` + `state/changelog.typ` (`#delta`).
