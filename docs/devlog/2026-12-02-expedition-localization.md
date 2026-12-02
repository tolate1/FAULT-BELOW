# Expedition localization and responsive text checks

Date: 2026-12-02  
Branch: `main`  
Source: `7fe0222da1013e50abb48e336ac115546115df3c`

## Scope

This extends the earlier v0.5g navigation-localization work. It is a §9 subpackage, not a completed Roadmap parent group.

## Implemented

- Expanded the Russian catalog to 636 source strings.
- Localized archive categories and record names/details for weapons, cards, curses, classes, enemies, bosses, biomes, grenades and devices.
- Added dynamic localization for in-world status feedback: safe-save rejection reasons, checkpoint state suffixes, tutorial/practice outcomes, unlocks and selections, card/blueprint rewards, cache/fortune results, and world-event states and progress timers.
- Kept English as the fallback and checked format placeholders for every catalog entry.
- Added `tests/localization_test.gd` to the normal CI domain-test loop.
- Added responsive text/layout assertions for Russian minimap and ability-HUD lines and panel geometry at 1280×720, 2560×1080, 960×540, 816×420 and 640×360.

## Validation

[GitHub Actions 46835295981](https://github.com/tolate1/FAULT-BELOW/actions/runs/46835295981) — **PASS** on source SHA `7fe0222da1013e50abb48e336ac115546115df3c`.

- Localization catalog: 636 entries, 0 failures.
- Placeholder signatures: all source/translation pairs match.
- Domain and combat/profile tests: 0 failures.
- Geometry generation: 10,000 seeds; physics matrix: 90 configurations.
- OpenGL scene smoke: PASS.

## Remaining

The event-interaction prompt strings and 3D event marker labels still bypass the localization helper, as do direct `ability_feedback` labels. They need a small follow-up in `main.gd` / `world_event.gd` after reconciling open PR #2, which currently overlaps those files. Do not mark the full §9 localization or Settings group complete.

Overall Roadmap remains **28/107 (26.2%)**. No AAA benchmark was run.
