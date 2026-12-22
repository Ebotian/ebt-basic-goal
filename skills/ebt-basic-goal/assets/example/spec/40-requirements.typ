#import "../lib/schema.typ": req

= Normative Requirements (RFC 2119 + `req-code`)

#req(
  id: "REQ-RNG-001",
  goal: "GOAL-001",
  rfc: "MUST",
  statement: "PRNG coin generation MUST be deterministic for a fixed seed and execute with zero heap allocation.",
  owners: ("mod.rng::coin",),
  algo: none,
  evidence: ("EV-CODE-01",),
  verify-method: ("A", "T"),
  verify-level: "unit",
  probe: "cargo test -p core rng::seed_repro_and_zero_alloc",
  probe-rev: 1,
  metrics: (heap_allocs: 0),
)

#req(
  id: "REQ-ALGO-001",
  goal: "GOAL-001",
  rfc: "MUST",
  statement: "Sketch update MUST complete with p99 latency <= 500 ns and bounded memory <= 64 KiB per shard (enforced by benchmark probe).",
  owners: ("mod.sketch::update",),
  algo: "ALGO-KLL-01",
  evidence: ("EV-PAPER-01", "EV-PROBE-01"),
  verify-method: ("A", "T"),
  verify-level: "bench",
  probe: "cargo bench --bench sketch_update",
  probe-rev: 1,
  metrics: (p99_ns_max: 500, shard_kib_max: 64),
)

#req(
  id: "REQ-ALGO-002",
  goal: "GOAL-001",
  rfc: "MUST",
  statement: "Shard reduction MUST satisfy KLL additive rank error |rank_hat(q) - rank(q)| <= 0.01 * n w.p. >= 1 - 1e-4 across 8 shards.",
  owners: ("mod.sketch::merge", "mod.aggregator::reduce_tree"),
  algo: "ALGO-KLL-01",
  evidence: ("EV-PAPER-01", "EV-OSS-01"),
  verify-method: ("D", "T"),
  verify-level: "integration",
  probe: "cargo test -p io aggregator::merge_error_bound",
  probe-rev: 1,
  metrics: (rank_err_max: 0.01, delta: 0.0001),
)

#req(
  id: "REQ-IO-001",
  goal: "GOAL-001",
  rfc: "SHOULD",
  statement: "Wire framing SHOULD stream directly into caller buffers with round-trip CRC integrity verification.",
  owners: ("mod.codec::encode_sketch",),
  algo: "ALGO-CODEC-01",
  evidence: ("EV-CODE-01", "EV-OSS-01"),
  verify-method: ("I", "T"),
  verify-level: "unit",
  probe: "cargo test -p io codec::roundtrip_crc",
  probe-rev: 1,
)
