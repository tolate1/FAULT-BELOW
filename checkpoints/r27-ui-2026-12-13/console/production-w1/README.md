# C2 production · 01, enclosure geometry

R27 is the functional Windows playtest and the left-hand image in the comparison. Its visuals were rejected. This separate checkpoint is not a game release and does not replace R27.

- Redesigned the actual metal housing, the vertical back, the hinged side enclosure, the CRT rim and seal, the continuous bent desktop mount and the sloped staggered key rows. The model was produced in Blender 4.3.2 and imported as a real mesh into the menu's 3D world.
- The hero camera, room, light, live UI mapping and protected CRT image area are unchanged. At 960 × 540 the protected CRT crop matched pixel for pixel in the stable native R27 and A2 captures. A separate Godot viewer opened the exact same GLB bytes from the PCK for the side views.
- Normal launch through the Godot/X11 entry point passed projected mouse, keyboard, change from Russian to English, persisted device setting, stable motion-off rendering and normal exit. It was limited to this menu art witness. This is not a claim of native Windows validation or complete visual fidelity.
- The next focus is the actual depth and light of the workshop; no new binaries or edits to the long campaign, existing rooms, displays or save format are needed for this pass.

## Restore exact visual witness

Start from the R27 `console/delta` at commit `be5011d6b2446352640f4774abd45babb4e43c8f`. In a copy of that directory, replace `relay/title_console_stage.gd` with the file here and decompress `cabinet.glb.gz` into `relay/c2-art/cabinet.glb`. This preserves the 17 old project edits and adds the single title-only asset. The GLB is 941,132 bytes, SHA-256 `fe28138cda5868cafe597206ff13bb3ae6e30952e1ea0deaa513abda54e40cd3`. Rebuild it manually from `model_cabinet.py` with Blender 4.3.2, or use these verified exported bytes.

Use the original R25 PCK, original R27 `console/qa/{pckread.py,production.gd}`, and this directory's `build-c2-production.py` in the same scripts folder. Substituting it for `build-console.py` allows precisely the extra title asset. The A2 output PCK is 249,119,392 bytes and has SHA-256 `4bf9eb9f54fab9abd4bdb2859a9615986b236d8e0c641d81a9c6900a95008755`. The branch intentionally does not store a large game binary.

The side-view probe `inspect_cabinet.gd` operates on the GLB directly. Its runner `check_profile.sh` assumes the source layout with a sibling `../qa/pckread.py`, or equivalent tools set up locally, and requires a separate X11 display. `same-camera.json` contains captured frame fingerprints. Comparison image SHA-256: `ff35f1de3dda5448125f9dc1bf07b38232f49666b4f1391ff22b96710b988b7f`.
