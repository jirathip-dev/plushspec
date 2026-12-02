# plushspec

Shared, versioned data format, mathematical reference, canonical skeleton/gait solver, and neutral conformance fixtures for procedural SDF plush characters.

Consumed natively by both:
- **SwiftPM** (`PlushSpec` library) — used by `plush-kit` and Apple apps
- **Cargo** (`plushspec` crate) — used by `loom` and Rust engines

Private character recipes and app-specific scenes live in each private app repository and load through `PlushCatalog` (Swift) or `PlushSpec::from_json_str` (Rust).

## Layout

- `spec/MATH.md` — Canonical SDF primitives, polynomial `smin`, plush fleece lighting, and shared procedural gait math
- `spec/schemas/plush.schema.json` — JSON Schema (Draft 2020-12) for `.plush.json`
- `spec/schemas/scene.schema.json` — JSON Schema (Draft 2020-12) for `.scene.json`
- `spec/fixtures/` — Neutral bipedal test plush, studio scene, and `sdf-conformance-v1.json` vectors
- `Sources/PlushSpec/` — Pure Foundation Swift package
- `crates/plushspec/` — Zero-unsafe Rust crate

## Verification

```bash
swift test
cargo test --workspace
./.gatekeeper/run check
```
