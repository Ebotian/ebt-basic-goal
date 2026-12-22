#import "../lib/schema.typ": layer, module

= Architecture Topology (Dual DAG & Anti-Flat Layers)

== Layers ($L_0 < L_1 < L_2$)

#layer(
  id: "L0",
  rank: 0,
  name: "core-primitives",
  dir: "src/core/",
  responsibility: "Zero-dependency deterministic math, hashing, and bounded buffer primitives.",
)

#layer(
  id: "L1",
  rank: 1,
  name: "streaming-kernels",
  dir: "src/algo/",
  responsibility: "Mergeable quantile sketch and rolling window state transitions.",
)

#layer(
  id: "L2",
  rank: 2,
  name: "boundary-adapters",
  dir: "src/io/",
  responsibility: "Deterministic wire codec and shard aggregator facade.",
)

== Modules & Function Call DAG

#module(
  id: "mod.rng",
  layer: "L0",
  path: "src/core/rng.rs",
  deps: (),
  fns: (
    (name: "mix64", deps: ()),
    (name: "coin", deps: ("mix64",)),
  ),
  responsibility: "Seeded splitmix64 PRNG for reproducible randomized compaction.",
)

#module(
  id: "mod.sketch",
  layer: "L1",
  path: "src/algo/sketch.rs",
  deps: ("mod.rng",),
  fns: (
    (name: "compact_level", deps: ("mod.rng::coin",)),
    (name: "update", deps: ("compact_level",)),
    (name: "merge", deps: ("compact_level",)),
    (name: "quantile", deps: ()),
  ),
  responsibility: "KLL-style compaction buffer, associative merge, and continuous CDF interpolation.",
)

#module(
  id: "mod.codec",
  layer: "L2",
  path: "src/io/codec.rs",
  deps: ("mod.sketch",),
  fns: (
    (name: "encode_varint", deps: ()),
    (name: "crc32c", deps: ()),
    (name: "encode_sketch", deps: ("encode_varint", "crc32c", "mod.sketch::quantile")),
  ),
  responsibility: "Streaming canonical wire encoder with version tags and integrity checksum.",
)

#module(
  id: "mod.aggregator",
  layer: "L2",
  path: "src/io/aggregator.rs",
  deps: ("mod.sketch",),
  fns: (
    (name: "partition_shards", deps: ()),
    (name: "ingest_shard", deps: ("mod.sketch::update",)),
    (name: "reduce_tree", deps: ("partition_shards", "ingest_shard", "mod.sketch::merge", "mod.sketch::quantile")),
  ),
  responsibility: "Parallel shard reduction driver exposing minimal public API.",
)
