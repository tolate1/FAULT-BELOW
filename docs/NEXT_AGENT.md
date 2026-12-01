# NEXT_AGENT — FAULT BELOW

- Branch main, Godot 4.3 stable CI; current implementation v0.4.5e, geometry v10.
- Current source head before this documentation commit: 7c060e4612710cff478a573a52767fd427dcf27e. Fetch actual main before edits; do not assume this SHA remains HEAD.
- Overall roadmap: 26/107 groups (24.3%); product checklist 26/101 (25.7%). No full roadmap group was completed by the vertical-route work; the modular architecture group remains open.
- Roadmap item 16 work package v0.4.5e: 100% complete. Nine distinct route patterns across 3 biomes × 3 variants; six physical treads and aligned landing in each combat/boss arena. New expeditions default to geometry v10; resumed checkpoints retain their stored version.
- Validation: input-driven ascent and per-tread descent in combat and boss rooms across all three sectors; 18 domain configurations; AI ground navigation and reserved spawn clearance; 1000 v9/v10 graph-equivalence seeds; 8 physical seeds / 24 room instances with actual landing collider overlap and AI routes; v10 checkpoint/history disk roundtrip; explicit v9 restore preserves v9 structural kits and excludes v10 stairs.
- CI [46691602091](https://github.com/tolate1/FAULT-BELOW/actions/runs/46691602091) PASS: Godot import, domain/combat, OpenGL scene smoke. Earlier failed iterations were corrected; no current CI blocker.
- Important scope: 45 structural kits are not 45 fully accepted room modules. The 8-seed 3D sweep is representative, not exhaustive. No AAA audit has been performed; no visual-quality claim.
- Next: v0.4.5f, Roadmap item 126 — expand deterministic physical seed acceptance. Include door/key/objective reachability, module intersections, floor/ceiling, AI path completion, spawn safety and checkpoint restore. Keep graph checks and actual instantiated 3D evidence distinct.
- After that continue room types/objective state and remaining combat/controller GDD gaps. Preserve legacy v1–v9 geometry and saves.
- Do not edit privacy/payment settings.
