"""Model the actual bearing and flanges at the C2 concrete return only."""
from pathlib import Path
import sys
p=Path(sys.argv[1]);s=p.read_text()
s=s.replace("    for z in [-4.9,-8.9,-10.6]:", "    for z in [-4.9,-10.6]:",1)
a=s.index("    # Only the cross-member that occluded the fitted fixture is shortened.")
b=s.index('    # Fit visible diffuser corners',a)
s=s[:a]+'''    # Front and far unlit spans remain untouched. Only the two crossings
    # at the newly lit concrete get real beam flanges and bearing plates.
    var steel_soffit:=_paint("45473b",.92)
    for coords in [Vector3(-1.05,-6.9,5.0),Vector3(.31,-8.9,7.72)]:
        var cx:float=coords.x
        var zz:float=coords.y
        var length:float=coords.z
        _box(Vector3(cx,2.350,zz),Vector3(length,.176,.088),dark)
        var upper_flange:=_box(Vector3(cx,2.435,zz),Vector3(length,.031,.194),dark)
        var lower_flange:=_box(Vector3(cx,2.250,zz),Vector3(length,.032,.205),steel_soffit)
        upper_flange.layers=5
        lower_flange.layers=5
        var meet:=(zz-lintel_position.z)/lintel_basis.x.z
        var at:=lintel_position+lintel_basis*Vector3(meet,2.338-lintel_position.y,.099)
        var heel:=_box(at,Vector3(.361,.352,.053),steel_soffit,lintel_basis)
        heel.layers=5
        for anchor in [Vector2(-.128,-.113),Vector2(.128,-.113),Vector2(-.128,.111),Vector2(.128,.111)]:
            var bolt_at:=at+lintel_basis*Vector3(anchor.x,anchor.y,.036)
            var rivet:=_box(bolt_at,Vector3(.040,.042,.024),unpainted,lintel_basis)
            rivet.layers=5
'''+s[b:]
p.write_text(s)
