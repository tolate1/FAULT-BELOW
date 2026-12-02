# 2026-12-02 — v0.5g: localization for navigation and progression screens

## Scope
§9 language/localization follow-up after first-launch language selection. English remains the fallback for content not yet translated. This package localizes the high-frequency navigation and progression flow without claiming a full game translation.

## Implementation
- Shared `button()` and `dossier_line()` helpers now resolve static source strings through the locale catalog.
- Main menu actions and checkpoint error state; expedition briefing description, class names/active/passive descriptions, difficulty names/details, seed placeholder, replacement confirmation and start errors.
- Pause title/actions and loss/exit warnings; safe-room blocker reason is passed through the locale lookup.
- Statistics/records totals, empty state, history rows, record details, difficulty, and partial-telemetry notices.
- Challenge page title, challenge descriptions, secret-discovery line, claim/claimed states and save-failure label.
- Locale catalog now contains 267 source messages. All printf-style placeholders were checked for one-to-one format compatibility.

## Verification
CI [46831534749](https://github.com/tolate1/FAULT-BELOW/actions/runs/46831534749) PASS on `b98e423806a50d68a8e6d5f0d99e3e16e5731c8f`: Godot 4.3 import, domain/combat tests and real OpenGL scene smoke.
Logs confirm:
- Settings onboarding/language persistence, rollback, migration, mouse remapping, toggles and pause preservation.
- Localization smoke for main menu, briefing, classes, difficulty, statistics empty state, challenge labels and actions.
- Pause menu translation assertion.
- HUD accessibility/restart/checkpoint regression; physical arena seed sweep (16 seeds / 192 rooms / 48 arenas); ten Russian tutorial lessons and isolated economy.

## Acceptance and remaining work
Navigation localization subpackage: 5/5 screens accepted (main menu, briefing, pause, records/statistics, challenges). The wider §9 localization/settings group remains open: archive categories and entries, in-world HUD/status and event feedback, long-text layout, full localization of game content, and remaining Settings items. No separate audio channel or subtitle controls were added because the project currently has no audio assets to drive them. Overall Roadmap remains 28/107 (26.2%); no full checklist group was added by this subpackage.
No AAA benchmark performed.
