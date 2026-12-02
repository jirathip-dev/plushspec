# plushspec

Shared, versioned data format, mathematical reference, canonical skeleton/gait solver, and neutral conformance fixtures for procedural SDF plush characters.

Consumed natively by both:
- **SwiftPM** (`PlushSpec` library) — used by `plush-kit` and Apple apps
- **Cargo** (`plushspec` crate) — used by `loom` and Rust engines

Private character recipes and app-specific scenes live in each private app repository and load through `PlushCatalog` (Swift) or `PlushSpec::from_json_str` (Rust).

## Layout

- `spec/MATH.md` (also `docs/maths.md`) — Canonical SDF primitives, polynomial `smin`, units, axes, handedness, plush fleece lighting, and shared procedural gait math
- `spec/BODY.md` — The body language a recipe's body is written in
- `spec/schemas/` (also `schema/`) — JSON Schemas (Draft 2020-12) for `.plush.json`, `.outfit.json`, `.poses.json`, `.scene.json` and a single primitive
- `spec/fixtures/` (also `fixtures/`) — Neutral bipedal test plush, outfit, poses and studio scene; `sdf-conformance-v1.json` (one spec per primitive with expected distances, `smin`, lighting with each term on and off, gait) and `body-conformance-v2.json` (the blended character's expected distances at fixed points)
- `Sources/PlushSpec/` — Pure Foundation Swift package
- `crates/plushspec/` — Zero-unsafe Rust crate

## Verification

```bash
swift test
cargo test --workspace
./.gatekeeper/run check
```

## Releases

Versions are semver git tags; consumers pin a tag. The first release is **`v0.1.0`** (schema v2 for plush and
outfit files, v1 for scenes), cut from `main` with:

```bash
git tag -a v0.1.0 -m "PlushSpec v0.1.0" && git push origin v0.1.0
```

- A new primitive or field bumps `schema_version` and the minor version (`v0.2.0`); readers refuse a
  `schema_version` they do not know.
- A fix that changes no schema or fixture value bumps the patch version.
- `Cargo.toml`'s `version` matches the tag.
