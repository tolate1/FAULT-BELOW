# 2026-12-02 — v0.5f: responsive HUD and accessible combat feedback

## Scope
§9 HUD/accessibility subpackage. Implemented by the concurrent main-branch worker; reviewed against the current commit and its actual CI logs before updating the handoff. No duplicate code changes were made.

## Implementation
- HUD scale preference (75–150%) persists in the independent controls config and applies to the bottom health/ability/weapon panels, heading, prompt, feedback, crosshair and compact/expanded minimap.
- Three bottom panels compute independent viewport-relative rectangles; text fits within panel widths. Minimap reserves vertical clearance above the bottom-right panel.
- Replaced color-only hit feedback with a geometric reticle: four normal crosshair strokes plus four diagonal hit strokes. Color changes are supplemental, not the sole signal.
- Independent reduced-flash setting suppresses muzzle flash and hit-marker color flash without changing shot simulation. Existing reduced-motion option still suppresses camera/weapon recoil.
- Save failure restores both runtime values and visible controls. Missing/malformed legacy accessibility values fall back safely.

## Verification
CI [46829953032](https://github.com/tolate1/FAULT-BELOW/actions/runs/46829953032) PASS on source SHA `6e2e4d199e222aace03fd30d55dd1843244b2384`: Godot 4.3 import, domain/combat, real OpenGL scene smoke.
The unified regression verifies pause apply and failed-write rollback; new main-scene instance reload and checkpoint restore; actual 1280×720 (16:9) and 2560×1080 (21:9) viewport sizes; compact/expanded minimap and bottom HUD bounds; geometric hit feedback; legacy/malformed settings; identical ammo, damage, hits and recoil with muzzle flash enabled/disabled. Log also confirms 10,000 v10 layouts, 16 physical seeds / 192 rooms / 48 arenas, settings regression and ten Russian tutorial lessons.

## Acceptance and remaining work
HUD/accessibility subpackage: 4/4 accepted. Do not mark the entire §9 HUD, Settings or viewport QA rows complete. Still missing broader HUD hierarchy/ally and target indicators, remaining feedback states, small-resolution verification, complete menu/briefing/pause/records localization, separate audio channels and subtitles (no audio assets currently exist), and network-dependent controls. Overall Roadmap remains 28/107 (26.2%); no full checklist group was added by this subpackage.
No AAA benchmark performed.
