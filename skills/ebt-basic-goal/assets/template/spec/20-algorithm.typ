#import "../lib/schema.typ": algo

= Target Algorithmic Specification

// Record explicit `formula: true | false` and all 4 priors (parallel, probabilistic, rolling, continuous) on every #algo.
// - If `formula: true` (explicit mathematical equation, state recurrence, algebraic law, or error bound),
//   at least one linked `#req(algo: "<algo-id>", formula: true, ...)` MUST verify it via `"fv"` (Formal Verification).
// - Any prior with `mode: "deviated"` MUST provide:
//     basis: "complexity" | "probe" | "invariant" | "budget"
//     evidence: ("EV-...",)   // required for complexity, probe, budget
//     justification: "substantive quantitative or invariant reason (>= 12 chars)"
