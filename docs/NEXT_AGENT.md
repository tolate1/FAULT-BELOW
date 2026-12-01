# NEXT_AGENT — FAULT BELOW

- Branch main, Godot 4.3 stable CI; version v0.4.5d Vertical arena routes.
- Current source head e59b04093fe2dd308723a49c405d979c245b04d3. Fetch actual main before edits.
- Roadmap 26/107 (24.3%), product 26/101 (25.7%). No newly completed roadmap group. 45 distinct structure kits, not 45 finished accepted room modules.
- v0.4.5d: geometry v10 adds six physical stair treads plus raised landing to combat and boss rooms across 3 biomes/3 variants. Actual static collisions, navigation obstacle footprints, metadata for smoke. Checkpoint geometry validation max raised to 10. Tests check 18 configs, dimensions/headroom/envelope, 1000 v9/v10 graph equivalence and 7 physical pieces in each arena across 3 sectors.
- CI 46684892494 PENDING; import passed, domain test running at last inspection. Prior complete v9 CI 46683837514 PASS, including OpenGL scene smoke and arena colliders. v10 prior failed runs: 46684546572 parse error in smoke from malformed replacement; 46684715841 checkpoint rejected v10. Both corrected (smoke restored from v9 known-good and targeted edits; checkpoint max raised).
- Important: current v10 smoke only verifies collider presence, not player traversability. Must add a genuine input-driven climb up and down in a safe arena test, validate ground navigation doesn't trap enemies, ensure no overlap with combat spawn/cover/boss objective zones. Do not mark vertical traversal fully accepted before that.
- No local Godot, use actual GitHub Actions. AAA audit deferred, not waived. Full architecture/movement and content groups remain open.
- Next: inspect CI 46684892494 and logs. Fix all failures before new features. Then real physical stair traversal + enemy navigation and v1–10 checkpoint roundtrip tests; 1000-seed physical acceptance. Fetch current main, preserve concurrent changes, commit atomically, update ROADMAP/devlog/NEXT_AGENT.
- Do not edit privacy/payment settings.
