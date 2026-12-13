# FAULT BELOW · interface checkpoint (R27 preview C)

A reversible UI and copy pass on the verified R25 Generator Circuit playtest. This folder is a source-and-reference checkpoint, **not a game release or a complete editable Godot project**.

## Direction

Source 1-era atmosphere: existing bunker backdrop, matte charcoal and light fabric tones, restrained copper focus and warm directional scene light. Compact typographic priority for interaction, timing and status. No generated pixels or pseudo-text are shipped. The two reference images are ImageGen composition studies using game captures as references. They are not game assets; these JPEGs are preview reproductions of the original studies.

## Scope in this preview

- Main menu, first-run RU/EN, save-slot choice, settings, real checkpoint progress, pause, maps, rewards, terminals, expeditions, and the noncombat tutorial HUD.
- Gameplay state, timers, navigation, saves, input bindings and levels are unchanged. Verified R25 entry point tested through three normal Linux/X11 launches using keyboard and mouse: fresh language, cancellation, persistence, tutorial entry, pause/resume, hub entry, map/return, and exit. Windows native and remaining original tutorial not claimed.
- Dark screen comes from the real R25 backdrop and the presentation-only local veil. Baked world signage and unavailable compiled original UI are not replaced. The legacy tutorial beyond the reconstructed route is not changed. Purchases, expedition rules and assets are not changed.

## Reproduce (Godot 4.3 stable)

Input R25 `FAULT-BELOW.pck` SHA-256 `9bad94622ed8710cb03ed02ddc74bdb61f9d98881dde6f0102a594505469ed94`. Use the supported, unmodified Windows playtest archive as the source. The accompanying delta is an interim preview. From this checkpoint directory:

```sh
python3 -B qa/build-preview.py /path/to/godot-4.3 /path/to/R25/FAULT-BELOW.pck ./delta /tmp/FAULT-BELOW-R27-preview.pck
/path/to/godot-4.3 --headless --main-pack /tmp/FAULT-BELOW-R27-preview.pck --script "$PWD/qa/check-preview.gd"
```

Preview C package (248110176 bytes): SHA-256 `3fe073b4de14feaa114df4a3a95a998329b4bc5cf23df4946cfcc4edaf18b008`. All 2070 non-UI resources compare byte-for-byte to R25, 13 existing presentation files changed, and one presentation-only GDScript was added.
