# C2 Console · native title candidate P

[Selected C2 hero reference](../reference/title-console-imagegen.jpg) · [Supplemental orthographic reference](design/orthographic-imagegen-reference.jpg) · [Material milestone N](material-n.md)

C2 is the chosen design. The earlier gray and collapse variants are retained as checkpoints, not selected or released designs. This branch is a presentation delta over the precise R25 pack. It is not a full editable project or a statement that the original campaign was completed.

- The gray passes placed the camera, left housing, screen opening, keyboard shelf, upper fixture and distant D-14. The same ray produces input coordinates for the real viewport display. The accepted perspective was kept while door and control physical detail were added.
- P removes periodic bench shading and restores matte stock brightness using local (non-tiled) contact wear. The practical glass in D-14 is exposed behind its physical wire, not achieved by changing room lighting. The amber control now has a turned lip and curved lens; the rotary has a marked face, grip slits and base collar. These are actual editable meshes on a title-only world. The 3D scene does not contain the reference bitmap.
- The native display uses actual slot states and Play/Continue, Saves, Settings, Language and Exit. Save and settings panels use a physical closer camera with no zoom travel when the user disables shake. Inventory, expedition earnings, map, goals and prompts are handled only by the explicitly changed presentation scripts.
- Ordinary 1600×900 Linux/X11 native launch passed on this exact candidate: projected mouse, invalid hit ignored, volume set and shown at 70%, slot 02, tutorial, two Escape pauses with resume, return to main and normal exit. All 17 scripts load. Independent visual review confirms the CRT frame and 70%-with-seven-segments remain legible, D-14 no longer reads solid black, and both controls have legible depth. Distant rack/detail matching is not photographic identity with the concept.
- All resources outside this allowlist are untouched: 2,069 identical, 14 changed scripts, 3 added scripts. H03 showcase models, runtime lighting, route files, animations, game rules and save contracts were not replaced. The fresh/cold full campaign regression and the four-format/legacy save gate are tracked separately.
- No Windows native check or public release in this milestone.

## Rebuild exact P

With Godot 4.3 stable and the original R25 `FAULT-BELOW.pck` (SHA-256 `9bad94622ed8710cb03ed02ddc74bdb61f9d98881dde6f0102a594505469ed94`):

```sh
python3 -B qa/build-console.py /path/to/godot4.3 /path/to/R25/FAULT-BELOW.pck ./delta /tmp/FAULT-BELOW-R27-C2.pck
/path/to/godot4.3 --headless --main-pack /tmp/FAULT-BELOW-R27-C2.pck --script "$PWD/qa/check-console.gd"
```

Candidate pack SHA-256: `32763bfb60b9ad5a5724440ad0403cb6e7c8193057d1e3b622ff30a085106625`.

The first grey, second gray and camera witness source remain under `design/`. [Preceding live gameplay regression](field-qa.json) uses an identical field UI but an earlier title screen; do not confuse its result with a regression of P.
