#import "../lib/schema.typ": req

= Normative Requirements (RFC 2119 + `req-code`)

#req(
  id: "REQ-RNG-001",
  goal: "GOAL-001",
  rfc: "MUST",
  statement: "SplitMix64 PRNG state transition x_{k+1} = (x_k + 0x9e3779b97f4a7c15) mod 2^64 MUST be bijective for a fixed seed and execute with zero heap allocation.",
  owners: ("mod.rng::coin",),
  algo: none,
  evidence: ("EV-CODE-01",),
  verify-method: ("A", "T"),
  verify-tier: "fv",
  binary: false,
  formula: true,
  verify-level: "proof",
  probe: "cargo kani --harness rng::splitmix64_bijection_and_zero_alloc",
  probe-rev: 1,
  metrics: (heap_allocs: 0),
)

#req(
  id: "REQ-ALGO-001",
  goal: "GOAL-001",
  rfc: "MUST",
  statement: "Sketch update MUST complete with p99 latency <= 500 ns and resident shard footprint <= 64 KiB under live target workload.",
  owners: ("mod.sketch::update",),
  algo: "ALGO-KLL-01",
  evidence: ("EV-PAPER-01", "EV-PROBE-01"),
  verify-method: ("D", "T"),
  verify-tier: "live",
  binary: false,
  formula: false,
  verify-level: "live-bench",
  probe: "cargo bench --bench sketch_update",
  probe-rev: 1,
  metrics: (p99_ns_max: 500, shard_kib_max: 64),
)

#req(
  id: "REQ-ALGO-002",
  goal: "GOAL-001",
  rfc: "MUST",
  statement: "Shard reduction MUST satisfy associative merge invariants and KLL additive rank error |rank_hat(q) - rank(q)| <= 0.01 * n w.p. >= 1 - 1e-4.",
  owners: ("mod.sketch::merge", "mod.aggregator::reduce_tree"),
  algo: "ALGO-KLL-01",
  evidence: ("EV-PAPER-01", "EV-OSS-01"),
  verify-method: ("A", "T"),
  verify-tier: "fv",
  binary: false,
  formula: true,
  verify-level: "proof",
  probe: "cargo kani --harness aggregator::merge_invariants_and_rank_bound",
  probe-rev: 1,
  metrics: (rank_err_max: 0.01, delta: 0.0001),
)

#req(
  id: "REQ-IO-001",
  goal: "GOAL-001",
  rfc: "SHOULD",
  statement: "Binary wire framing SHOULD satisfy bijective varint + CRC32C framing equation decode(encode(s)) == s and stream real shard binary files via target CLI.",
  owners: ("mod.codec::encode_sketch",),
  algo: "ALGO-CODEC-01",
  evidence: ("EV-CODE-01", "EV-OSS-01"),
  verify-method: ("A", "D", "T"),
  verify-tier: ("fv", "live"),
  binary: true,
  formula: true,
  verify-level: "proof+live-binary",
  probes: (
    fv: "cargo kani --harness codec::varint_crc32c_bijection",
    live: "./target/release/kll-codec verify-wire --file fixtures/shard-64k.bin",
  ),
  probe-rev: 1,
)
