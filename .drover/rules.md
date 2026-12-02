# plushspec Rules

1. **Neutral format only.** Never commit private character recipes, brand names, or app-specific assets into `plushspec`; those belong in each private app repository.
2. **Exact cross-engine math.** Every primitive SDF, `smin`, lighting equation, and gait pose in `spec/MATH.md` must match `spec/fixtures/sdf-conformance-v1.json` in both Swift (`PlushSpec`) and Rust (`plushspec`) to `<= 1e-5`.
3. **Version breaking schema changes.** Bump `schema_version` on breaking changes so older readers return `UnsupportedSchemaVersion`.
4. **Zero spec drift.** `spec/` and `Sources/PlushSpec/Resources/spec/` must stay byte-for-byte identical.
5. **Zero-PR runner switching.** Never hardcode runner labels in `.github/workflows/ci.yml`; use `GATEKEEPER_RUNNERS`.
