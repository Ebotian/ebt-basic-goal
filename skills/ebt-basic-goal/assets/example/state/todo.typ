#import "../lib/schema.typ": todo

= Execution Task DAG

// Worked reference example only (do not copy into new projects).
#todo(
  id: "TODO-001",
  title: "Implement zero-alloc splitmix64 PRNG kernel",
  reqs: ("REQ-RNG-001",),
  modules: ("mod.rng",),
  deps: (),
  status: "verified",
)

#todo(
  id: "TODO-002",
  title: "Implement KLL compaction sketch & continuous CDF query",
  reqs: ("REQ-ALGO-001",),
  modules: ("mod.sketch",),
  deps: ("TODO-001",),
  status: "active",
)

#todo(
  id: "TODO-003",
  title: "Implement parallel tree-reduction shard aggregator",
  reqs: ("REQ-ALGO-002",),
  modules: ("mod.aggregator",),
  deps: ("TODO-002",),
  status: "pending",
)

#todo(
  id: "TODO-004",
  title: "Implement streaming canonical varint wire codec",
  reqs: ("REQ-IO-001",),
  modules: ("mod.codec",),
  deps: ("TODO-002",),
  status: "pending",
)
