# NEXT_AGENT — FAULT BELOW

- Branch: main; Godot 4.3 stable CI; version v0.4.4a Field Support.
- Last source/test commit: 83214502dd2c7e8d619bafb115bd905d84486058. This handoff is committed separately; fetch actual main HEAD before editing.
- Roadmap 25/107 (23.4%), product 25/101 (24.8%); no new groups accepted.
- Full device CI 46668846714 PASS (25 suites and real OpenGL smoke); initial source-only CI 46668739648 PASS. Profile tier cross-validation and actual research fixture CI 46669066171 PENDING. Previous geometry CI 46666747349 PASS.
- Implemented: device_catalog.gd, 3/5 alpha devices (turret, scanner, medical beacon), research at grenade unlock counts 3/5/6, one J slot with typed inventory, deterministic offer rotation by sector/namespace and revision, backward-compatible checkpoint fields and profile cross-validation, actual scanner status and localized healing, consumption/expiry, HUD label, shop stock validation. Engineer turret remains unchanged.
- Commits 1b50870, eb5454b, 8321450. Temporary GitHub disconnect recovered; non-force HEAD update verified.
- Next: check latest CI 46669066171. If FAIL inspect actual logs and fix first failure. If PASS implement physical temporary barrier (nonblocking mandatory gates; validate footprint and avoid trapped player/enemies), experimental module (distinct effect, e.g. timed EMP pulses), with catalogue/research tiers, shop and checkpoint compatibility, smoke and negative tests. Distinct art, balance, full integration, and other parent groups remain open.
- Legacy checkpoint fields default turret/tier 1; do not break previous saves. Devices can only deploy inside active combat with valid placement; safe save waits for active device. Preserve existing turret smoke and engineer Q. Use real effects, no placeholders.
- Work cycle: fetch current main, read ROADMAP/GDD/QA, inspect push CI via GET /repos/tolate1/FAULT-BELOW/actions/runs?branch=main&per_page=5, fix failures before new work, atomic commits with non-force ref updates, refresh this file/devlog. No local Godot; use GitHub Actions. AAA audit deferred, not waived. Do not edit privacy/payment settings.
