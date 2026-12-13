# C2 production · 04, localized readable light and bearing geometry

This is an isolated title-scene art checkpoint, based on the selected Console C2 reference, not a released executable or a change to the game rooms. I1 replaced the former rotated overlapping table and floating side with one modeled cabinet, physical floor supports, and a removable face. J2 added the real concrete return, separated warm wood from the vice with a local source and restrained grain, and bowed the monitor glass while keeping interaction mapped to the same curved surface. J4 fits actual bearing plates and flange profiles where two real rafters meet only that return. No camera movement, ambient increase or global exposure change. The earlier circular hotspot/repeated timber and a failed intermediate beam script are not adopted.

The exact I1/J2 matched-camera comparison was rendered in the actual Godot 4.3 GL Compatibility title stage at native 1600 × 900, same camera, fixed scene exposure and native live display, no upscale. Mean sample sRGB (0–255): concrete 18.42 → 54.81, workbench 75.62 → 110.94, vise 24.67 → 33.43; both far floor and ceiling controls exact. With only the two new local sources switched off, timber returns to 75.61. J4 retains the same far floor, ceiling, CRT, timber, vise and D-14 measurements as J2. See both JSON files for bounds, exact hashes and control values. D-14 glazing gains little visually and the art still falls short of C2; the photos are not a claim of final art approval.

The R27 pack has 2,085 identical resource payloads after the art changes; only `relay/title_console_stage.gd` is replaced and there are three art meshes added. No saves, gameplay logic, control binding or world geometry was altered. J2 passed normal clean-profile 1600 × 900 mouse/keyboard, options, slot 2, lesson, Escape, resume, return to actual wide title and exit; it passed normal 960 × 540 Russian/English and identical repeated rendering with motion disabled. The stage-specific J4 diagnostics passed both natural and alternate views at full size. The safe original first-language overlay remains in place. Native Windows and a full game walkthrough are not certified here.

## Restore exact J4 from the saved inputs

Use the preserved R27 delta, the verified R25 pack, and the production-w3 builder. Copy the following into the delta (working copy), then rebuild with pinned Godot 4.3:

```sh
mkdir -p path/to/delta/relay/c2-art
cp title_console_stage.gd path/to/delta/relay/title_console_stage.gd
cat assets/cabinet.glb.gz.part-* | gzip -dc > path/to/delta/relay/c2-art/cabinet.glb
gzip -dc ../production-w3/assets/peg-tools.glb.gz > path/to/delta/relay/c2-art/peg-tools.glb
gzip -dc ../production-w2/assets/rack.glb.gz > path/to/delta/relay/c2-art/rack.glb
```

- Cabinet `303253c11231f221cc7a7d63249a1595137884fa7a8a2073ecca9a636f27d9c5`, 1,819,216 bytes. Blender source here; localized AO/color baking uses the production-w2 bake script.
- Peg tools and rack unchanged from the previous checkpoint.
- R25 base pack SHA-256 `9bad94622ed8710cb03ed02ddc74bdb61f9d98881dde6f0102a594505469ed94`.
- J4 pack SHA-256 `9d0c4e616f44d91bc8c75a8157a86124b5a4ea7fedfd2aab48b5f8344d1af030`, 250,527,296 bytes. Do not copy over R25/R27 or place this private QA pack into a release.
