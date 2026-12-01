# NEXT_AGENT — FAULT BELOW

- Branch main, Godot 4.3 stable CI; current implementation v0.4.5f, geometry v10.
- Current source head before this documentation commit: df384760ca41ba50a1f375c12f7cb08310fe1f20. Fetch actual main before edits; do not assume this SHA remains HEAD.
- Overall roadmap: 26/107 groups (24.3%); product checklist 26/101 (25.7%). No full roadmap group was completed by these QA expansions; modular architecture and seed-matrix groups remain open.
- Roadmap item 16 / v0.4.5e vertical routes: 100% complete. Nine distinct route patterns across 3 biomes × 3 variants; six physical treads and aligned landing in each combat/boss arena. New expeditions default to geometry v10; resumed checkpoints retain their stored version.
- Roadmap item 126 / v0.4.5f seed matrix: 80% (4/5 gates). 10,000 geometry-v10 layouts (10,000 unique) and 10,000 key-before-vault state-order checks; 1,000 v9/v10 graph compatibility seeds. 18 route configurations checked for stair/module intersections, AI paths and spawn clearance. Physical sweep: 8 deterministic seeds / 24 room instances with actual colliders, corridors/floors, key/vault/boss/exit objective placement, AI routes, safe checkpoint save/restore. Full three-sector walkthroughs pass on seeds 42 and 314159 with persisted XP/history.
- CI [46695680979](https://github.com/tolate1/FAULT-BELOW/actions/runs/46695680979) PASS: Godot import, domain/combat, OpenGL scene smoke. Log confirms 10,000 unique v10 layouts, 18 vertical configurations with zero module failures, physical sweep and multi-seed full run.
- Remaining item 126: broad physical collision/floor/ceiling checks across all room roles, enlarge instantiated 3D seed sample, measure topology/geometry/decor diversity. Keep graph-seed tests distinct from physical 3D evidence. Do not mark item complete yet.
- Scope: 45 structural kits are not 45 fully accepted room modules. No AAA audit has been performed; no visual-quality claim.
- Next: v0.4.5g — build a reusable physical module-overlap/collision matrix for all room roles (start, combat, boss, transit, trade, event, explore, shop/wheel/supply), across 3 biomes and variants; include floor/ceiling/door/spawn clearances and deterministic evidence. Then broaden the physical seed sweep and finish item 126.
- After that continue room types/objective state and remaining combat/controller GDD gaps. Preserve legacy v1–v9 geometry and saves.
- Do not edit privacy/payment settings.
