#import "../lib/schema.typ": probe-run

= Probe Execution Log

// Illustrative fixture entry only (represents an example run; not executed Rust output).
#probe-run(
  id: "PRB-001",
  ts: "20261222T073000Z",
  seq: 0,
  targets: ("TODO-001", "REQ-RNG-001"),
  cmd: "cargo test -p core rng::seed_repro_and_zero_alloc",
  probe-rev: 1,
  status: "pass",
  artifact: "ci:example-run/prb-001.log",
  metrics: (heap_allocs: 0, elapsed_ms: 14),
  note: "Illustrative example: baseline L0 kernel deterministic across 10k seeds.",
)
