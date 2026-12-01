# NEXT_AGENT — FAULT BELOW

- Branch: main; engine Godot 4.3 stable CI.
- Version: v0.4.3c Side routes.
- Last source/test commit: 2638abcd72c5633b90dbbbf34a669d6f74e97bfd. This handoff is committed separately; always fetch actual main HEAD before editing.
- Last fully accepted roadmap: 25/107 (23.4%), product 25/101 (24.8%). Do not close partial parent tasks.
- CI: PENDING for source/test commit, run [46666310007](https://github.com/tolate1/FAULT-BELOW/actions/runs/46666310007). Previous full green v0.4.3b: 46665207238. Initial v6 run 46665923929 passed compile + 25 suites, 1000/1000 expanded seeds with optional loops; failed ordered-pad smoke. Corrective test 2638abc uses bounded grounded progress wait, retains success checks.
- Implemented: geometry v6 pre-boss optional side-room loop, old tree and IDs unchanged, gates unchanged, deterministic graph + duplicate checks and real input-driven traversal test; existing map draws new link.
- Remaining: full module diversity, other objectives and devices, movement acceptance and all remaining ROADMAP gates. No local Godot, network DNS unavailable; use GitHub Actions. AAA audit deferred until functional completeness, not waived. Do not edit privacy/payment settings or force push.
- Next: Read CI 46666310007 before new features. If failed, diagnose log and fix the first failure; if passed, implement portable scanner with existing shop/checkpoint integration.
- Device integration entry points: src/combat_device.gd, main.gd deploy_portable, src/run_state.gd portable_charges/unlocked, src/shop.gd and sector_snapshot.gd stock validation, checkpoint.gd. Existing engineer turret must remain unchanged. Preserve old saves with defaults/versioning and test purchase, deployment, actual effect, one-time consumption, expiry and restore.
- Work cycle: fetch current main, read ROADMAP/GDD/QA, inspect actual push CI via GET /repos/tolate1/FAULT-BELOW/actions/runs?branch=main&per_page=5 (commit-workflow helper only exposes PR runs), fix failures before new work, atomic commits with non-force ref updates, refresh this file and devlog. Do not declare success without evidence.
