#import "../lib/schema.typ": probe-run

= Probe Execution Log

// Append #probe-run records after running real commands (never inherit example runs).
// Required fields: id, ts (valid YYYYMMDDTHHMMSSZ), targets, tier ("fv"|"live"|"regression"|"point"), status ("pass"|"fail"|"skip").
// `tier` MUST be declared in each targeted #req's `verify-tier` (for #cicd targets, tier MUST be "live" with non-empty artifact).
// For pass|fail: cmd must be non-empty and match the target #req/#cicd's declared probe for that tier & probe-rev.
// For skip: note must explain why. Use seq (0, 1, 2...) to order probes in the same UTC second.
