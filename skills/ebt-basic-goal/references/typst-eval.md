# Typst >= 0.15 `typst eval --in` Reference

> **Important**: Typst 0.15 deprecated the `typst query` CLI subcommand.
> **NEVER run `typst query ...`**. Use `typst eval --in main.typ ...` instead.
> Inside Typst expressions passed to `typst eval --in`, the built-in `query(<label>)` function IS valid and standard.

> **Why `panic(...)` instead of `assert(r.ok, message: r.errors.join("\n"))`?**
> In Typst 0.15, calling `().join("\n")` on an empty array returns `none`. Typst evaluates and type-checks the `message:` argument of `assert(...)` even when `r.ok` is `true`, causing valid projects to exit `1` with `expected string, found none`.
> Always guard with `if not r.ok { panic((r.errors + r.warnings).join("\n")) }`.

## 1. Gate Commands

Run inside `<YYYYMMDDTHHMMSSZ>-todo/`:

```bash
# Pre-execution static gate (run before writing production code)
typst eval --in main.typ --input phase=pre '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty

# In-flight dynamic sync gate
typst eval --in main.typ --input phase=sync '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty

# Strict mode (warnings also fail the gate)
typst eval --in main.typ --input phase=sync --input strict=true '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty

# Delivery closure gate (zero blocked TODOs; all mandatory reqs directly verified & passing)
typst eval --in main.typ --input phase=post '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty
```

Use `--format yaml` instead of `--pretty` if YAML output is preferred.

## 2. Introspecting Derived & Raw Metadata

```bash
# Derived matrices, coupling diagnostics & delivery chain
typst eval --in main.typ 'query(<rvtm>).first().value' --pretty
typst eval --in main.typ 'query(<vcrm>).first().value' --pretty
typst eval --in main.typ 'query(<metrics>).first().value' --pretty
typst eval --in main.typ 'query(<delivery>).first().value' --pretty

# Raw spec/state entities
typst eval --in main.typ 'query(<req>).map(m => m.value)' --pretty
typst eval --in main.typ 'query(<todo>).map(m => m.value)' --pretty
typst eval --in main.typ 'query(<probe-run>).map(m => m.value)' --pretty
typst eval --in main.typ 'query(<algo>).map(m => m.value)' --pretty
typst eval --in main.typ 'query(<module>).map(m => m.value)' --pretty
typst eval --in main.typ 'query(<cicd>).map(m => m.value)' --pretty
typst eval --in main.typ 'query(<commit>).map(m => m.value)' --pretty
typst eval --in main.typ 'query(<delta>).map(m => m.value)' --pretty
```

## 3. Phase-Matched Archived Compilation

Always chain gate verification with compilation using the **exact same `phase` and `strict` flags** so an archived PDF never shows `PRE PASS` on an unverified `POST` project:

```bash
# Archive delivery closure snapshot (POST)
typst eval --in main.typ --input phase=post '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty && typst compile main.typ --input phase=post report.pdf

# Strict POST archive
typst eval --in main.typ --input phase=post --input strict=true '{
  let r = query(<check-report>).first().value
  if not r.ok { panic((r.errors + r.warnings).join("\n")) }
  r
}' --pretty && typst compile main.typ --input phase=post --input strict=true report.pdf
```

## 4. Typst 0.15 Extension Pitfalls (When Customizing `lib/` or `main.typ`)

1. **`typst eval --in` does not see `#let` bindings from `main.typ`**: expose queryable state through `#metadata(serializable-value) <label>`, and pass CLI flags through `--input key=value` (`sys.inputs`).
2. **Label inside `#context`, never outside**:
   - RIGHT: `#context { [#metadata(rep) <check-report>] }`
   - WRONG: `#context { metadata(rep) } <check-report>` (raises `context does not have field "value"`).
3. **Single `#context` pass for convergence**: emit all raw spec/state labels statically, then run ONE `#context` block in `main.typ` to compute and emit derived labels (`<check-report>`, `<vcrm>`, `<rvtm>`, `<metrics>`, `<delivery>`). Never query a context-generated label from another `#context` block.
4. **JSON-serializable values only**: never put Typst `content` (e.g., `body`) inside `#metadata(...)`. Stick to `str`, `int`, `float`, `bool`, `none`, `array`, and `dictionary`.
5. **`str(...)` rejects `bool` and `none` in Typst 0.15**: calling `str(true)` raises `expected integer, float, decimal, version, bytes, label, type, or string, found boolean`. Guard with `if type(v) == bool { if v { "true" } else { "false" } }` (or `repr(v)`).
6. **Valid Gregorian ISO 8601 basic UTC timestamps + `seq`**: generate with `date -u +%Y%m%dT%H%M%SZ` and increment `seq` (`0, 1, 2...`) when recording multiple probes for the same target within the same UTC second.
