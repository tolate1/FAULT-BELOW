# H02 XP cross-switch • approved R6
Reusable art package for the pre-match garage of FAULT BELOW. This catalogue
entry is not a swap of the active game hub and does not change the main branch.

- `art/H02-Jade-Cross.blend`: editable cross switch and material maps in `art/maps/`.
- `art/H02-Battery-Meter.blend`: editable ten-cell right-side meter.
- `assets/h02/`: in-engine GLBs; the cross face is a named `PressCap` child.
  The fascia and compact H02 shutter shell are supplied for integration.
- `src/h02_xp_showcase.gd` and `src/h02_xp_payment.gd`: approved R6 motion, ribbed
  physical guide/diffuser, white focus outline and clockwise partial fill.
  The full diffuser closes at 4.42 s; press frequency rises after closure and
  reaches 5.65 Hz; the physical travel is about 8 mm at station scale.
  The contour and readout follow the cap. The mechanical button contains no medkit.
- `src/hub_h02.gd`, `src/main.gd`: integration snapshot from the H02 prototype,
  not a drop-in replacement for the root project's scripts. Do not copy
  `main.gd` onto main; compare with the destination hub first. Prototype
  convention: copy the asset files to `res://assets/h02/` and scripts to `res://src/`.
- `tests/h02_press_cycle_test.gd`: R6 regression checks.

The editable static cross keeps the underlying mesh; the R6 light channel,
its ribs, timing and meter response are built by the Godot source, not a
normal map. Original project art/maps. Model ID H02-XP-CROSS, R6.
