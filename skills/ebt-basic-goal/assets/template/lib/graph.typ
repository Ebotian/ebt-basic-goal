// L0a: Pure graph and path utilities for ebt-basic-goal.
// Uses iterative Kahn's algorithm to avoid deep recursion in Typst.
// No internal imports.

// Deduplicate an array while preserving first-seen order.
#let dedup-arr(items) = {
  let seen = (:)
  let out = ()
  for item in items {
    let k = str(item)
    if k not in seen {
      seen.insert(k, true)
      out.push(item)
    }
  }
  out
}

// Iterative Kahn's algorithm for DAG cycle detection.
// Edges are (from, to) pairs; direction does not affect cycle existence.
// Duplicate edges and edges referencing unknown nodes are ignored safely.
#let kahn-check(nodes, edges) = {
  let uniq-nodes = dedup-arr(nodes)
  let node-set = (:)
  let indeg = (:)
  let adj = (:)
  for n in uniq-nodes {
    node-set.insert(n, true)
    indeg.insert(n, 0)
    adj.insert(n, ())
  }

  // Deduplicate directed edges (ignoring self-loops separately so they stay flagged).
  let seen-edges = (:)
  let self-loops = ()
  for e in edges {
    let u = e.at(0)
    let v = e.at(1)
    if u in node-set and v in node-set {
      if u == v {
        self-loops.push(u)
      } else {
        let ek = u + "\u{0}" + v
        if ek not in seen-edges {
          seen-edges.insert(ek, true)
          let cur = adj.at(u)
          cur.push(v)
          adj.insert(u, cur)
          indeg.insert(v, indeg.at(v) + 1)
        }
      }
    }
  }

  let queue = ()
  for n in uniq-nodes {
    if indeg.at(n) == 0 {
      queue.push(n)
    }
  }

  let topo = ()
  let head = 0
  while head < queue.len() {
    let u = queue.at(head)
    head += 1
    topo.push(u)
    for v in adj.at(u) {
      let next-deg = indeg.at(v) - 1
      indeg.insert(v, next-deg)
      if next-deg == 0 {
        queue.push(v)
      }
    }
  }

  let topo-set = (:)
  for n in topo {
    topo-set.insert(n, true)
  }

  let cycle-nodes = uniq-nodes.filter(n => n not in topo-set)
  for s in dedup-arr(self-loops) {
    if s not in cycle-nodes {
      cycle-nodes.push(s)
    }
  }

  (
    acyclic: cycle-nodes.len() == 0,
    topo_order: topo,
    cycle_nodes: cycle-nodes,
  )
}

// Extract parent directory of a POSIX-style relative path.
#let parent-dir(path) = {
  let clean = path.trim("/").replace("\\", "/")
  let parts = clean.split("/").filter(p => p != "" and p != ".")
  if parts.len() <= 1 {
    "."
  } else {
    parts.slice(0, parts.len() - 1).join("/")
  }
}

// Number of directory segments above the filename (e.g. "a.rs" -> 0, "src/a.rs" -> 1, "src/core/a.rs" -> 2).
#let path-depth(path) = {
  let d = parent-dir(path)
  if d == "." { 0 } else { d.split("/").len() }
}
