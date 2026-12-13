# FAULT BELOW · interface development

**Forecast not a released build.** This checkpoint is separate from main, the R25 playtest, and the R26 light experiment. The first title composition was rejected. Commit `121122c8` and its reference JPEGs are preserved as history; they are not a fallback plan.

## New title

- Purpose-built, authored vector wordmark and horizontal game controls; the current save supplies its real slot state. Empty profile opens the save list, and Resume on an available slot calls the same validated entry path as the profile dialog. Saves remains independently reachable with the mouse or arrow keys.
- The title is a lightweight, separate Godot World3D. It reuses the real collapse props, lamp meshes and bunker material sources, without loading the lesson or injecting into gameplay. The menu can render 1120x700 at native scale; movement and title transitions are static when the existing motion option is off. Existing input, progression and protected level/section assets are retained.
- Menus and mirrored noncombat lesson cues can be RU/EN. Some compiled/diegetic game labels remain Russian. Existing signs in baked textures and original non-editable panels are not represented as reworked.
- The post-expedition sheet reports committed XP and code delta / totals, not demo XP. Holds, purchase prices, routes and shifts are unchanged. Cover any engine/native issue with a separate QA note rather than relabel this checkpoint as finished.

## Reproduce

Use the unchanged R25 `FAULT-BELOW.pck` (SHA-256 `9bad94622ed8710cb03ed02ddc74bdb61f9d98881dde6f0102a594505469ed94`, engine Godot 4.3.stable.official.77dcf97d8).
```sh
python3 -B qa/build-title.py /path/to/godot-4.3 /path/to/R25/FAULT-BELOW.pck ./delta /tmp/FAULT-BELOW-R27-title.pck
/path/to/godot-4.3 --headless --main-pack /tmp/FAULT-BELOW-R27-title.pck --script "$PWD/qa/check-title.gd"
```
Candidate I SHA-256: `ef6ee555ce6dcd4f8eb32d70852736b802e983fc99a78fb09ef4ee62ea538a3c`. R25's 2069 other archive entries are unchanged. Three GDScript files are additions and fourteen are changed. References are studies only; the running interface does not contain any generated image pixels.

Tested so far: actual ordinary Linux/X11 title, live camera movement, keyboard focus, menus/slot cancellation, and initial lesson/pause on development candidates. The matching prior playable field candidate completed D-14 on foot (194 checks), obtained its first expedition return with +25 XP / +1 code, and exposed a too-long purchase line which this revision shortens. The final exact candidate still needs its complete sequential regression; no native Windows claim or release has been made.
