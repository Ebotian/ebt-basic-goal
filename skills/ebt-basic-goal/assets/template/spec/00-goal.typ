#import "../lib/schema.typ": goal

= Goals & Objective Function

#goal(
  id: "GOAL-001",
  title: "Streaming Windowed Quantile Aggregator",
  time-budget: "p99 update <= 500 ns; merge <= 20 us (span O(log P))",
  space-budget: "O((1/eps) * log(1/delta)) <= 64 KiB per shard",
  snr-runtime: "relative quantile error <= 0.01 w.p. >= 1 - 1e-4; zero raw sample retention",
  snr-static: "3-layer DAG, <= 4 public API fns, zero redundant wrappers, structured KV errors",
  evidence-kinds: ("code", "paper", "probe", "oss"),
  tradeoffs: (
    "Memory vs. precision: trade exact order stats for mergeable (eps, delta) sketch",
    "Latency vs. determinism: deterministic wire codec retained at L2 boundary",
  ),
  body: [
    $min_(x in cal(X)) (T_"exec" (x), space S_"space" (x), space -"SNR"_"rt" (x), space -"SNR"_"st" (x))$
  ],
)
