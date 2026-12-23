# Target-Program Algorithmic Priors & Dual-SNR Guide

These rules govern the **target program being designed**, NOT the process of writing the document.

## 1. Objective Function: Dual-Surface SNR

Optimize the target program for:

$$\min\bigl(T_{\text{exec}},\; S_{\text{space}},\; -\text{SNR}_{\text{rt}},\; -\text{SNR}_{\text{st}}\bigr)$$

- **Runtime SNR (`snr-runtime`)**: information density per byte/cycle — e.g., rank/value error vs. memory, compression ratio, discarded redundancy, signal fidelity over features/state/wire payloads.
- **Static SNR (`snr-static`)**: engineering clarity per LOC — minimal public API surface, orthogonal modules, zero pass-through wrappers, structured KV errors/logs without boilerplate.

State measurable targets and explicit trade-offs in `spec/00-goal.typ`. Avoid vague labels like "fast", "clean", or "low memory".

## 2. The Four Default Search Priors

For every core operator in `spec/20-algorithm.typ`, evaluate all four priors before accepting a baseline design:

| Prior | Default Pattern to Prefer | When `mode: "deviated"` Is Legitimate (MUST Prove) |
| :--- | :--- | :--- |
| **Parallel > Serial** | Associative monoids, map-reduce trees, divide-and-conquer, SIMD/data-parallel batches, pipelined stages. Report Work $W$ and Span $D$. | Small fixed $N$ where synchronization/spawn overhead dominates sequential runtime (cite benchmark or latency bound). |
| **Probabilistic > Deterministic** | Sketches (KLL/DDSketch/HLL/Bloom), randomized hashing, importance/reservoir sampling, LSH with explicit $(\varepsilon, \delta)$ bounds. | Hard correctness/protocol/security invariants requiring exact bit-identical replay, lossless codecs, or strict invariants. |
| **Rolling > Static** | Streaming/online algorithms, bounded sliding windows, exponential decay, incremental state transition $s_{t+1} = F(s_t, x_t)$ in $O(1)$ or $O(W)$ space. | Global offline optimization or regulatory snapshot requiring complete materialized input (prove bounded input size or justify batching). |
| **Continuous > Discrete** | Continuous relaxation, smooth kernels, piecewise-linear interpolation, monotonic control curves, soft thresholds avoiding cliff oscillations. | Protocol framing, version tags, algebraic types, or finite state machines requiring unambiguous discrete states. |

### Structured Deviation Proof Contract
When setting `mode: "deviated"`, provide:
- **`basis`**: one of `"complexity"`, `"probe"`, `"invariant"`, `"budget"`.
- **`evidence`**: array of valid `#evidence` or `#probe-run` IDs (mandatory when `basis` is `"complexity"`, `"probe"`, or `"budget"`; encouraged and validated when `"invariant"`).
- **`justification`**: substantive non-placeholder text (`>= 12` chars) explaining the concrete bound, measurement, or invariant. Placeholder words (`"simpler"`, `"easier"`, `"tbd"`, `"n/a"`, etc.) are rejected.

**Boundary of machine checking**: Typst enforces structural completeness (valid `basis`, cited evidence IDs, non-placeholder text). **Semantic validity** of the argument is reviewed by human/peer reviewers.

## 3. Anti-Pseudo-Formalism Rules & Mandatory FV for Formulas

- Every `#algo` in `spec/20-algorithm.typ` MUST explicitly declare `formula: true | false`.
- Whenever an operator involves an **explicit mathematical formula** (`formula: true` — state-transition equations, recurrence invariants, algebraic laws such as monoid associativity or encode/decode bijections, closed-form arithmetic/CRC/ULP identities, or $(\varepsilon, \delta)$ error inequalities), it MUST link to at least one non-dropped `#req(algo: "<algo-id>", formula: true, ...)` verified via **`"fv"` (Formal Verification)**. Finite constructed point tests (`"point"`), random fuzzing/property sampling, or prose LaTeX derivations NEVER satisfy `formula: true`.
- Every formula in `spec/20-algorithm.typ` MUST correspond to an actual state variable, transition, complexity bound, or error inequality implemented in code and discharged by its `"fv"` proof/solver probe (plus `"live"` execution whenever binary files or physical hardware latency budgets are involved).
- Specify **exact error semantics** (e.g., KLL bounds *additive rank error* $|\hat{r}(q) - r(q)| \le \varepsilon n$; DDSketch bounds *relative value error* — never conflate the two).
- Cite theorem-exact space bounds (e.g., KLL FOCS 2016 Theorem 4 gives $O(\frac{1}{\varepsilon}\log\log(\frac{1}{\delta}))$ for single-quantile mergeable summaries, with all-quantiles union bound in Sec. 4.1).
- Keep **static dependency DAGs** separate from **runtime feedback**: iterative/rolling updates ($s_{t+1} = F(s_t, x_t)$) live inside a single module/operator's explicit bounded loop or state transition — NEVER as cyclic cross-file imports or mutually recursive module calls.
