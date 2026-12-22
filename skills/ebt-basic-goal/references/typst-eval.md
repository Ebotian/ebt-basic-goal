# Typst >= 0.15 `typst eval --in` Reference

> **Important**: Typst 0.15 deprecated the `typst query` CLI subcommand.
> **NEVER run `typst query ...`**. Use `typst eval --in main.typ ...` instead.
> Inside Typst expressions passed to `typst eval --in`, the built-in `query(<label>)` function IS valid and standard.

## 1. Gate Commands

Run inside `<YYYYMMDDTHHMMSSZ>-todo/`:

```bash
# Pre-execution static gate (run before writing production code)
typst eval --in main.typ --input phase=pre \
  '{ let r = query(<check-report>).first().value; assert(r.ok, message: r.errors.join("\n")); r }' \
  --pretty

# In-flight dynamic sync gate (checks verified TODOs have passing latest probes & verified deps)
typst eval --in main.typ --input phase=sync \
  '{ let r = query(<check-report>).first().value; assert(r.ok, message: r.errors.join("\n")); r }' \
  --pretty

# Strict mode (warnings also fail the gate)
typst eval --in main.typ --input phase=sync --input strict=true \
  '{ let r = query(<check-report>).first().value; assert(r.ok, message: r.errors.join("\n") + "\n" + r.warnings.join("\n")); r }' \
  --pretty

# Delivery closure gate (zero blocked TODOs; all mandatory reqs verified & passing)
typst eval --in main.typ --input phase=post \
  '{ let r = query(<check-report>).first().value; assert(r.ok, message: r.errors.join("\n")); r }' \
  --pretty
```

Use `--format yaml` instead of `--pretty` if YAML output is preferred.

## 2. Introspecting Derived & Raw Metadata

```bash
# Derived matrices & coupling diagnostics
typst eval --in main.typ 'query(<rvtm>).first().value' --pretty
typst eval --in main.typ 'query(<vcrm>).first().value' --pretty
typst eval --in main.typ 'query(<metrics>).first().value' --pretty

# Raw spec/state entities
typst eval --in main.typ 'query(<req>).map(m => m.value)' --pretty
typst eval --in main.typ 'query(<todo>).map(m => m.value)' --pretty
typst eval --in main.typ 'query(<probe-run>).map(m => m.value)' --pretty
typst eval --in main.typ 'query(<algo>).map(m => m.value)' --pretty
typst eval --in main.typ 'query(<module>).map(m => m.value)' --pretty
typst eval --in main.typ 'query(<delta>).map(m => m.value)' --pretty
```

## 3. Compiling Archived Output

```bash
# PDF archive with executive dashboard, VCRM, RVTM & coupling tables
typst compile main.typ report.pdf

# Pass phase explicitly when archiving closure snapshot
typst compile main.typ --input phase=post report.pdf
```

## 4. Typst 0.15 Extension Pitfalls (When Customizing `lib/` or `main.typ`)

1. **`typst eval --in` does not see `#let` bindings from `main.typ`**: expose queryable state through `#metadata(serializable-value) <label>`, and pass CLI flags through `--input key=value` (`sys.inputs`).
2. **Label inside `#context`, never outside**:
   - RIGHT: `#context { [#metadata(rep) <check-report>] }`
   - WRONG: `#context { metadata(rep) } <check-report>` (raises `context does not have field "value"`).
3. **Single `#context` pass for convergence**: emit all raw spec/state labels statically, then run ONE `#context` block in `main.typ` to compute and emit derived labels (`<check-report>`, `<vcrm>`, `<rvtm>`, `<metrics>`). Never query a context-generated label from another `#context` block.
4. **JSON-serializable values only**: never put Typst `content` (e.g., `body`) inside `#metadata(...)`. Stick to `str`, `int`, `float`, `bool`, `none`, `array`, and `dictionary`.
5. **ISO 8601 basic UTC timestamps**: generate with `date -u +%Y%m%dT%H%M%SZ` so `probe-run.ts` and `delta.ts` pass regex validation and sort chronologically.
