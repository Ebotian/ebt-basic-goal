#import "../lib/schema.typ": probe-run

= Probe Execution Log

// Illustrative fixture entry only (represents an example FV run; not executed Rust output).
#probe-run(
  id: "PRB-001",
  ts: "20261222T073000Z",
  seq: 0,
  targets: ("TODO-001", "REQ-RNG-001"),
  tier: "fv",
  cmd: "cargo kani --harness rng::splitmix64_bijection_and_zero_alloc",
  probe-rev: 1,
  status: "pass",
  artifact: "ci:example-run/prb-001-kani.log",
  metrics: (kani_harnesses: 1, heap_allocs: 0, elapsed_ms: 420),
  note: "Illustrative example: symbolic bounded model check proves SplitMix64 bijection and zero heap alloc.",
)
