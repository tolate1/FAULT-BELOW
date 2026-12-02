# 2026-12-02 — v0.5e: first launch, language and safe graphics presets

## Scope
ROADMAP §9, first-launch group and related Settings criteria. Started from main 81135f1363f6a25a436a7ecc20da51456d99ed9e. Reviewed ROADMAP, GDD, recent commits and stale NEXT_AGENT before editing; kept v0.5c display-confirmation and v0.5d physical airlock work. The acceptance unit is the first-launch row, not all UX or all localization.

## Implementation
- `src/ui_locale.gd`: English fallback and Russian catalog (188 source messages; matching formatting placeholders). Registered Godot Translation resource, explicit translated runtime templates for onboarding, settings, tutorial HUD, hints and shop offers. Expedition content and archive entries are still partially English; not a full translation claim.
- `src/main.gd`: language preview at first launch; save/skip or optional training; `interface/language` in independent settings config; valid values en/ru, legacy and invalid fallback en. Language changes from settings/pause do not rebuild the active world, change profile or invalidate checkpoints. Failed save preserves previously committed values. Safe graphics preset disables shadows/fog; balanced enables both; manual toggles indicate custom. Settings use existing live application and persist actual booleans, not a redundant preset ID. Existing save and resolution preview logic retained.
- `tests/smoke_test.gd`: isolated settings file; first-launch language preview/roundtrip, malformed/legacy fallback, invalid locale rejection, failed write rollback, pause-preserved world/checkpoint, English/Russian switches, safe/balanced/custom preset controls and failed onboarding save. Existing ten input-driven training lessons run in Russian; profile/history/challenges/checkpoint isolation asserted. Controlled fixture placement is not a manual playthrough.

## Evidence
- Combined CI [46826629451](https://github.com/tolate1/FAULT-BELOW/actions/runs/46826629451), SHA `d77f732962f8520fa217542f5f81cef2ba8f12b0`: PASS, Godot 4.3 import, domain/combat, OpenGL smoke. Logs: settings language preview/persistence/fallback/rollback, mouse remap/toggles/pause, 10 Russian tutorial lessons and isolated economy/airlock, 16 physical seeds/192 rooms, safe saves.
- Expanded preset implementation and tests: SHA `377a1561ee9feb6d5b2bcdf9816a53e7b33e7ce0`, CI [46826991867](https://github.com/tolate1/FAULT-BELOW/actions/runs/46826991867). PASS: import, domain/combat, OpenGL smoke. Logs explicitly confirm safe/balanced/custom graphics presets, real resize and rollback, language persistence/fallback, ten Russian lessons and safe saves. §9 first-launch row accepted, 7/7 criteria; Roadmap 28/107 (26.2%).
- No AAA benchmark or visual rating. Actual manual playthrough / full localization, small-screen/ultrawide visual acceptance, FPS performance measurement remain N/T.

## Remaining
Complete Settings/HUD/accessibility independently: HUD scaling, flashes/color/symbol feedback, actual separate sound channels/subtitles, broader translated expedition text, real networking controls once systems exist. Keep checklist denominator 107. Do not reimplement completed geometry v10 or airlock.
