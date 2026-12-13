#!/usr/bin/env python3
"""Write a standalone D-14 title-room candidate; input is always read-only.

python door_patch.py /path/to/title_console_stage.gd --out /tmp/FB-20261212/c2w-door --strict
The default three anchors also apply to compatible body candidates. --strict pins S3.
"""
import argparse
from hashlib import sha256
from pathlib import Path
import difflib

S3 = "cde788a740c891ef1df98a79adb4967be3d9bf84df4a5d6c6843d1a341482b72"

EDITS = (
('''    var rear_surface:=_box(Vector3(0.,-.03,-10.9),Vector3(15.,5.76,.24),rear_base)
    rear_surface.layers=3  # extra bit is exclusive to this title room's rear lobe''',
'''    # Keep the original finish and wall plane. Interrupt the wall at D-14.
    # The old rear wall stops at x=7.50, inside the surrounding outer jamb.
    var rear_main:=_box(Vector3(-1.39,-.03,-10.9),Vector3(12.22,5.76,.24),rear_base)
    var rear_head:=_box(Vector3(6.11,2.3075,-10.9),Vector3(2.78,1.085,.24),rear_base)
    rear_main.layers=3
    rear_head.layers=3'''),
('''    _box(door,Vector3(3.24,4.55,.18),dark)
    # Recessed seal behind the heavier leaf. Front plane of the leaf is unchanged.''',
'''    # Keep a closed, light-tight door. The opaque stop sits behind the leaf.
    # The jamb returns replace a flat backing panel, not the door hardware.
    _box(door+Vector3(0.,0.,-.012),Vector3(3.08,4.39,.074),dark)
    # Closer rim z +.378 versus the leaf z +.185: a .193 m recess.
    # Returns extend into the existing wall (-.14), without widening its frame.
    for j in [-1.,1.]:
        _box(door+Vector3(float(j)*1.534,.050,.119),Vector3(.172,4.45,.518),dark)
    _box(door+Vector3(0.,2.208,.119),Vector3(3.24,.134,.518),dark)
    # Recessed seal behind the heavier leaf. Front plane of the leaf is unchanged.'''),
('''    for side in [-1.,1.]:
        _chamfer(door+Vector3(float(side)*1.535,0.,.135),Vector3(.108,4.42,.145),steel,_world,.005)
    _chamfer(door+Vector3(0.,2.184,.135),Vector3(3.062,.110,.145),steel,_world,.005)''',
'''    for side in [-1.,1.]:
        _chamfer(door+Vector3(float(side)*1.535,.027,.369),Vector3(.108,4.384,.032),steel,_world,.005)
    _chamfer(door+Vector3(0.,2.200,.369),Vector3(3.062,.110,.032),steel,_world,.005)'''),
('''    _box(Vector3(door.x,-2.70,door.z+.145),Vector3(3.17,.045,.28),steel)''',
'''    # The sill starts inside the jamb, crosses the whole opening, and
    # meets the floor at y=-2.72. No floating trim or illuminated gap.
    _box(Vector3(door.x,-2.7075,door.z+.228),Vector3(3.17,.025,.34),steel)'''),
)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--strict", action="store_true")
    args = parser.parse_args()
    base = args.source.read_bytes()
    if args.strict and sha256(base).hexdigest() != S3:
        raise SystemExit("Unexpected S3 SHA-256.")
    old = base.decode()
    new = old
    for anchor, replacement in EDITS:
        if new.count(anchor) != 1:
            raise SystemExit(f"Anchor must match once: {anchor.splitlines()[0]}")
        new = new.replace(anchor, replacement, 1)
    args.out.mkdir(parents=True, exist_ok=True)
    gd = args.out / "title_console_stage.gd"
    patch = args.out / "d14-reveal.patch"
    if args.source.resolve() == gd.resolve() or gd.exists() or patch.exists():
        raise SystemExit("Refusing to overwrite an input or existing output.")
    gd.write_text(new)
    patch.write_text("".join(difflib.unified_diff(
        old.splitlines(keepends=True), new.splitlines(keepends=True),
        fromfile="a/relay/title_console_stage.gd", tofile="b/relay/title_console_stage.gd")))
    print("IN", sha256(base).hexdigest(), args.source)
    print("OUT", sha256(gd.read_bytes()).hexdigest(), gd)

if __name__ == "__main__":
    main()
