"""Refine the observed beam cutoff and repetitive test grain of J1.
Only the title-room concrete return and its existing-lamp bounce are touched."""
from pathlib import Path
import sys
p=Path(sys.argv[1]);s=p.read_text()
a=s.index('    # One restricted high lobe from the SAME visible fixture.')
b=s.index('    # Far lobe from',a)
s=s[:a]+'''    # Short, broad return of the SAME visible practical. On this physical
    # surface incidence and distance roll off naturally. No hard cone edge
    # across the concrete, and no global fill on the camera or other walls.
    var return_lobe:=OmniLight3D.new()
    return_lobe.name="WorkshopConcreteReturn"
    return_lobe.position=fixture_c+fixture_b.z*.40-fixture_b.y*.225
    return_lobe.light_energy=3.10
    return_lobe.light_color=Color("f0dec9")
    return_lobe.light_specular=.06
    return_lobe.light_cull_mask=4
    return_lobe.omni_range=5.40
    return_lobe.omni_attenuation=1.66
    return_lobe.shadow_enabled=true
    return_lobe.shadow_bias=.065
    return_lobe.shadow_normal_bias=.22
    return_lobe.shadow_blur=1.8
    _world.add_child(return_lobe)
'''+s[b:]
a='''    lower_band.layers=5'''
b='''    lower_band.layers=5
    # A continuous angle runs into the ceiling across the new return, and
    # the concealed left jamb meets the old transverse beam.
    var lintel_cap:=_box(lintel_position+lintel_basis*Vector3(0.,.835,.042),
        Vector3(3.985,.157,.234),dark,lintel_basis)
    lintel_cap.layers=5
    var upper_jamb:=_box(lintel_position+lintel_basis*Vector3(-1.888,.031,.011),
        Vector3(.128,1.840,.210),side_primer,lintel_basis)
    upper_jamb.layers=5'''
assert s.count(a)==1
s=s.replace(a,b)
a='''float contact(vec2 p,vec2 size){'''
b='''float bench_hash(vec2 p){
    return fract(sin(dot(p,vec2(117.395,41.581)))*43758.5453);
}
float board_fiber(vec2 p){
    vec2 i=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(bench_hash(i),bench_hash(i+vec2(1.,0.)),f.x),
        mix(bench_hash(i+vec2(0.,1.)),bench_hash(i+vec2(1.,1.)),f.x),f.y);
}
float contact(vec2 p,vec2 size){'''
assert s.count(a)==1
s=s.replace(a,b)
a='''            float grain=sin(p.x*120.+sin(p.y*6.7+p.x*3.)*.57+sin(p.y*2.7)*.91)*.042;
            grain+=sin(p.x*69.+sin(p.y*5.1+p.x*.72)*1.1)*.025;
            float hand=oval(p,vec2(.18,.56),vec2(.65,.94));
            float alias_safe=1.-clamp(fwidth(p.x)*31.,0.,1.);'''
b='''            vec2 fibers=vec2(p.x*52.+sin(p.y*2.1)*.64,p.y*5.3);
            float grain=(board_fiber(fibers)-.5)*.043;
            grain+=(board_fiber(fibers*vec2(.43,1.32)+vec2(11.1,21.3))-.5)*.021;
            float hand=oval(p,vec2(.18,.56),vec2(.65,.94));
            float alias_safe=1.-clamp(fwidth(p.x)*28.,0.,1.);'''
assert s.count(a)==1
s=s.replace(a,b)
p.write_text(s)
