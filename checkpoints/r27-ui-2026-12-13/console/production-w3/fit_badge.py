"""Align the physical nameplate printing to the actual slope of the fascia."""
from pathlib import Path
import sys
p=Path(sys.argv[1])
s=p.read_text()
old='    _type("FAULT BELOW",Vector3(-.208,.856,.059),90,.0016533,"b5a98e",face,HORIZONTAL_ALIGNMENT_CENTER)'
new='''    # The front of the metal fascia follows z=.086-(y-.731)*.31.
    # Lift the graphic by .008 m ALONG THE SAME PLANE; a flat Label3D here
    # cut through the lower half of its letters at the actual hero angle.
    var badge_origin:=Node3D.new()
    badge_origin.name="Printed badge on angled fascia"
    badge_origin.transform=Transform3D(Basis(Vector3.RIGHT,-atan(.31)),Vector3(-.208,.856,.05525))
    face.add_child(badge_origin)
    _type("FAULT BELOW",Vector3.ZERO,90,.0016533,"b5a98e",badge_origin,HORIZONTAL_ALIGNMENT_CENTER)'''
assert s.count(old)==1
p.write_text(s.replace(old,new))
