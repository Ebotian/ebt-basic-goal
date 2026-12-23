#import "../lib/schema.typ": req

= Normative Requirements (RFC 2119 + `req-code`)

// Define at least one #req (and >= 1 mandatory MUST/SHALL/REQUIRED, or add a scope #delta).
// Verification Priority Hierarchy: "fv" (Formal Verification) > "live" (Real-Env Real-Tool Run) > "regression" (Pre-existing) > "point" (Constructed Point Test).
// Every #req MUST explicitly set:
//   binary: true | false     // involves binary files/formats/executables => verify-tier MUST include "live"
//   formula: true | false    // involves explicit mathematical formulas   => verify-tier MUST include "fv"
//   verify-tier: "fv"        // or ("fv", "live") in priority order; degrading to regression/point requires tier-justification (>= 12 chars)
// For single-tier reqs use `probe: "..."`; for multi-tier reqs use `probes: (fv: "...", live: "...")`.
// Bump probe-rev whenever a declared probe command or its acceptance thresholds change.
