# FAULT BELOW — 0.1.1 Combat foundation
Open project.godot in Godot 4.3+; F5. Early graybox, not a release.
WASD / mouse / Shift / Space / E. LMB shoots semi-auto pistol, R reloads, Esc exits hub or abandons expedition. In hub approach Test expedition; kill three enemies, approach evacuation behind spawn and press E. Successful extraction pays 75 XP on a successful profile save. Spend XP at research terminals; next mixed blueprint garage opens when previous stage is completed. Blueprints are unlocked for future shop implementation, not usable yet.
Profile uses user://profile.cfg and .bak. Save failures roll back research, no XP claim if write fails. Active run persistence not implemented.
Tests: godot --headless --path . --script res://tests/domain_test.gd (also combat_test.gd and smoke_test.gd).
[Design](docs/GDD.md) • [QA](docs/QA.md) • [Benchmark 002](docs/devlog/2026-12-01-combat.md). Automated CI results: repository Actions tab. Runtime/manual/visual testing not yet confirmed.
