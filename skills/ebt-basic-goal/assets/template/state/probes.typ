#import "../lib/schema.typ": probe-run

= Probe Execution Log

#probe-run(
  id: "PRB-001",
  ts: "20261222T073000Z",
  targets: ("TODO-001", "REQ-RNG-001"),
  cmd: "cargo test -p core rng::seed_repro_and_zero_alloc",
  status: "pass",
  metrics: (heap_allocs: 0, elapsed_ms: 14),
  note: "Baseline L0 kernel verified deterministic across 10k seeds.",
)
