# Target-Program Algorithmic Priors & Dual-SNR Guide

These rules govern the **target program being designed**, NOT the process of writing the document.

## 1. Objective Function: Dual-Surface SNR

Optimize the target program for:

$$\min\bigl(T_{\text{exec}},\; S_{\text{space}},\; -\text{SNR}_{\text{rt}},\; -\text{SNR}_{\text{st}}\bigr)$$

- **Runtime SNR (`snr-runtime`)**: information density per byte/cycle — e.g., relative error vs. memory, compression ratio, discarded redundancy, signal fidelity over features/state/wire payloads.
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

### Deviation Proof Requirement
When setting `mode: "deviated"`, the `justification` field **MUST** contain a quantitative or invariant-based reason (e.g., threshold $k \le 64\text{ KiB}$, measured overhead `1.8 us`, or hard RFC/CRC invariant). Strings like `"simpler"` or `"easier to implement"` are invalid.

## 3. Anti-Pseudo-Formalism Rules

- Every formula in `spec/20-algorithm.typ` MUST correspond to an actual state variable, transition, complexity bound, or error inequality implemented in code and tested by a probe.
- Do NOT write decorative Greek symbols that have no binding to `owners`, `metrics`, or `probe`.
- Keep **static dependency DAGs** separate from **runtime feedback**: iterative/rolling updates ($s_{t+1} = F(s_t, x_t)$) live inside a single module/operator's explicit bounded loop or state transition — NEVER as cyclic cross-file imports or mutually recursive module calls.
