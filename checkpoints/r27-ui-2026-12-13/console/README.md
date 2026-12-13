# C2 Console · native blockout checkpoint

The selected reference is [C2](../reference/title-console-imagegen.jpg). At this stage the shapes are editable Godot 3D, not a pasted render. Do not ship the grey blockout. The matched ViewportTexture is live native Godot controls; the perspective and mouse-hit test use the same camera/plane. The editable mounts for the console do not update any gameplay World3D or assets.

- `design/gray-01.gd`: first orthographic space blocking. Isolated 1600×900 frame and a +3°/camera-shift witness proved actual geometry. The independent review rejected the height/tilt of the lamp, D-14 sill, keyboard placement and visible left bezel before materials.
- `design/gray-02.gd`: revised shell fit, keyboard clearance, sill, lamp and pegboard; visible near-matching screen. The overhead beam still intersects the lamp's silhouette and is to be corrected rather than hidden with a glow.
- `delta/`: executable native console preview with the closeup mount, title choice/pointer, slot/option states and complete prior safe field-UI changes. Mouse hits are determined by the actual ray through the screen; clicking outside the plane cannot activate an item. No generated pixels in the game.
- User controls/earnings, level geometry, world lighting, saved game rules and section assets remain unchanged. The field layer independently completed the D-14 path, ten expeditions and reload on the immediately preceding template (see `field-qa.json`). Its alternative main-menu design is not the chosen C2. Windows native is not verified.

## Rebuild the grey UI test
Use original R25 `FAULT-BELOW.pck` (SHA-256 `9bad94622ed8710cb03ed02ddc74bdb61f9d98881dde6f0102a594505469ed94`) with Godot 4.3 stable. From this checkpoint:

```sh
python3 -B qa/build-console.py /path/to/godot4.3 /path/to/R25/FAULT-BELOW.pck ./delta /tmp/FAULT-BELOW-R27-C2-grey.pck
/path/to/godot4.3 --headless --main-pack /tmp/FAULT-BELOW-R27-C2-grey.pck --script "$PWD/qa/check-console.gd"
```

Grey UI candidate J SHA-256 `b7ab1d90840fe1a0c353b473f2a0063a30552e4dd66eb3e1fd49bfc8a824ed8d`, 2069 unchanged R25 entries, 14 presentation scripts altered and 3 added. Shape sign-off, restrained materials and new final-candidate regression are still outstanding.
