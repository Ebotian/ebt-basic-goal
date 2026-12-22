// L0b: Pure RVTM, VCRM (IADT), and High-Cohesion / Low-Coupling derivations.
// All metrics derive strictly from single-source spec/ and state/ metadata.
// Ordering uses strict (ts, seq) — never probe ID tie-breaking.
// No internal imports (keeps lib/ strictly acyclic).

#let _dedup(items) = {
  let seen = (:)
  let out = ()
  for x in items {
    if x not in seen {
      seen.insert(x, true)
      out.push(x)
    }
  }
  out
}

#let owner-module(owner) = {
  owner.split("::").first()
}

// Strict chronological ordering by (ISO 8601 basic UTC ts, integer seq).
#let is-newer-probe(a, b) = {
  a.ts > b.ts or (a.ts == b.ts and a.seq > b.seq)
}

// Find chronologically latest probe whose targets explicitly include target-id.
#let latest-probe-for(target-id, probes) = {
  let best = none
  for p in probes {
    if target-id in p.targets {
      if best == none or is-newer-probe(p, best) {
        best = p
      }
    }
  }
  best
}

// Evaluate direct requirement probe status ONLY from probes targeting req.id.
// Never borrows TODO-only probes to pass or override a requirement.
// Status values: "pass" | "fail" | "skip" | "stale" | "untested".
#let latest-direct-req-probe(req, probes) = {
  let latest-any = latest-probe-for(req.id, probes)
  if latest-any == none {
    (
      probe: none,
      status: "untested",
      matched: false,
    )
  } else {
    let matched = (
      latest-any.cmd.trim() != ""
      and latest-any.cmd.trim() == req.probe.trim()
      and latest-any.probe_rev == req.probe_rev
    )
    if latest-any.status == "fail" {
      (
        probe: latest-any,
        status: "fail",
        matched: matched,
      )
    } else if not matched {
      (
        probe: latest-any,
        status: "stale",
        matched: false,
      )
    } else {
      (
        probe: latest-any,
        status: latest-any.status,
        matched: true,
      )
    }
  }
}

// Verification Cross-Reference Matrix (VCRM): req-code x RFC2119 x IADT x level x rev x probe.
#let derive-vcrm(reqs) = {
  reqs.map(r => {
    let vm = r.verify_method
    (
      req_id: r.id,
      rfc: r.rfc,
      I: "I" in vm,
      A: "A" in vm,
      D: "D" in vm,
      T: "T" in vm,
      verify_level: r.verify_level,
      probe_rev: r.probe_rev,
      probe: r.probe,
    )
  })
}

// Requirements Verification Traceability Matrix (RVTM):
// Goal -> req-code -> Module/Fn (owner) -> TODO -> direct latest Probe (declared vs executed).
#let derive-rvtm(reqs, todos, probes) = {
  reqs.map(r => {
    let owner-mods = _dedup(r.owners.map(o => owner-module(o)))
    let covering-todos = todos.filter(t => r.id in t.reqs)
    let todo-ids = covering-todos.map(t => t.id)
    let todo-statuses = covering-todos.map(t => t.status)
    let dp = latest-direct-req-probe(r, probes)
    let p = dp.probe
    (
      req_id: r.id,
      goal: r.goal,
      rfc: r.rfc,
      owners: r.owners,
      owner_modules: owner-mods,
      scatter: owner-mods.len(),
      algo: r.algo,
      verify_methods: r.verify_method,
      todo_ids: todo-ids,
      todo_statuses: todo-statuses,
      declared_cmd: r.probe,
      declared_rev: r.probe_rev,
      executed_cmd: if p != none { p.cmd } else { none },
      executed_rev: if p != none { p.probe_rev } else { none },
      cmd_matched: dp.matched,
      latest_probe_id: if p != none { p.id } else { none },
      latest_probe_ts: if p != none { p.ts } else { none },
      latest_probe_seq: if p != none { p.seq } else { none },
      latest_status: dp.status,
      // Keep probe_cmd alias for backwards compatibility with consumers expecting declared command.
      probe_cmd: r.probe,
    )
  })
}

// Derive per-module & global High-Cohesion / Low-Coupling metrics.
#let derive-coupling-metrics(modules, reqs) = {
  let ca-map = (:)
  let req-count-map = (:)
  for m in modules {
    ca-map.insert(m.id, 0)
    req-count-map.insert(m.id, 0)
  }

  for m in modules {
    let uniq-deps = _dedup(m.deps)
    for d in uniq-deps {
      if d in ca-map and d != m.id {
        ca-map.insert(d, ca-map.at(d) + 1)
      }
    }
  }

  for r in reqs {
    let mods = _dedup(r.owners.map(o => owner-module(o)))
    for mid in mods {
      if mid in req-count-map {
        req-count-map.insert(mid, req-count-map.at(mid) + 1)
      }
    }
  }

  let per-module = ()
  let total-fns = 0
  let sum-cohesion = 0.0
  let max-ce = 0

  for m in modules {
    let ca = ca-map.at(m.id)
    let ce = _dedup(m.deps).len()
    if ce > max-ce { max-ce = ce }
    let instability = if ca + ce == 0 {
      0.0
    } else {
      calc.round(ce / (ca + ce), digits: 4)
    }

    let intra = 0
    let inter = 0
    let fns = m.fns
    total-fns += fns.len()
    for f in fns {
      for dep in f.deps {
        if dep.contains("::") {
          let target-mod = dep.split("::").first()
          if target-mod == m.id {
            intra += 1
          } else {
            inter += 1
          }
        } else {
          intra += 1
        }
      }
    }
    let cohesion = if intra + inter == 0 {
      1.0
    } else {
      calc.round(intra / (intra + inter), digits: 4)
    }
    sum-cohesion += cohesion

    per-module.push((
      id: m.id,
      layer: m.layer,
      path: m.path,
      ca: ca,
      ce: ce,
      instability: instability,
      req_count: req-count-map.at(m.id),
      fn_count: fns.len(),
      intra_edges: intra,
      inter_edges: inter,
      cohesion: cohesion,
    ))
  }

  let scatters = reqs.map(r => _dedup(r.owners.map(o => owner-module(o))).len())
  let sum-scatter = 0
  let max-scatter = 0
  for s in scatters {
    sum-scatter += s
    if s > max-scatter { max-scatter = s }
  }

  let mod-count = modules.len()
  (
    modules: per-module,
    summary: (
      module_count: mod-count,
      fn_count: total-fns,
      avg_scatter: if reqs.len() == 0 { 0.0 } else { calc.round(sum-scatter / reqs.len(), digits: 4) },
      max_scatter: max-scatter,
      avg_cohesion: if mod-count == 0 { 1.0 } else { calc.round(sum-cohesion / mod-count, digits: 4) },
      max_ce: max-ce,
    ),
  )
}
