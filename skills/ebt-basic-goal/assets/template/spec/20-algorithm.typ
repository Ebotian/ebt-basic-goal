#import "../lib/schema.typ": algo

= Target Algorithmic Specification

#algo(
  id: "ALGO-KLL-01",
  name: "Windowed Mergeable Quantile Sketch",
  domain: "streaming-telemetry",
  complexity: (
    update: "O(1) amortized",
    merge: "O(k)",
    span: "O(log P)",
    space: "O(k * log(n/k))",
  ),
  error-bound: "Pr[|rank_hat(q) - rank(q)| <= eps * n] >= 1 - delta",
  priors: (
    parallel: (
      mode: "adopted",
      spec: "Associative merge monoid (S, (+), 0) over shard sketches; tree reduction span O(log P).",
      justification: "",
    ),
    probabilistic: (
      mode: "adopted",
      spec: "Randomized compaction coins with bounded rank error (eps=0.01, delta=1e-4).",
      justification: "",
    ),
    rolling: (
      mode: "adopted",
      spec: "Exponentially decayed sliding window state s_{t+1} = F(s_t, x_t) with bounded memory.",
      justification: "",
    ),
    continuous: (
      mode: "adopted",
      spec: "Piecewise-linear CDF interpolation between retained centroids for smooth quantile response.",
      justification: "",
    ),
  ),
  evidence: ("EV-PAPER-01", "EV-PROBE-01", "EV-OSS-01"),
  body: [
    State transition: $s_(t+1) = "compact"(s_t union {x_t})$, with shard merge $s_A plus.o s_B = "compact"(s_A union s_B)$.
  ],
)

#algo(
  id: "ALGO-CODEC-01",
  name: "Canonical Binary Wire Framing",
  domain: "serialization-boundary",
  complexity: (
    encode: "O(k)",
    decode: "O(k)",
    space: "O(k) bytes",
  ),
  error-bound: "exact (bit-identical round-trip)",
  priors: (
    parallel: (
      mode: "deviated",
      spec: "Single-pass sequential framing per <= 64 KiB shard buffer.",
      justification: "Buffer size k <= 64 KiB; thread/SIMD framing overhead exceeds sequential encode cost (~1.8 us).",
    ),
    probabilistic: (
      mode: "deviated",
      spec: "Deterministic checksummed wire format with zero lossy encoding.",
      justification: "Protocol contract invariant requires bit-exact cross-node replay and CRC integrity verification.",
    ),
    rolling: (
      mode: "adopted",
      spec: "Streaming varint encoder emitting directly into caller-owned ring buffer.",
      justification: "",
    ),
    continuous: (
      mode: "deviated",
      spec: "Discrete tagged record frames (version, length, payload, crc32c).",
      justification: "Wire framing state machine requires unambiguous discrete version boundaries for schema evolution.",
    ),
  ),
  evidence: ("EV-CODE-01", "EV-OSS-01"),
)
