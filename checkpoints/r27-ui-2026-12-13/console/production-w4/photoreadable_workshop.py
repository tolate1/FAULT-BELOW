"""One C2 title-only pass: actual concrete return receives a narrow lamp lobe.
Localized wood response and depth on the CRT do not change game materials.
"""
import argparse
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('stage',type=Path)
p.add_argument('--skip-glass',action='store_true')
a=p.parse_args()
s=a.stage.read_text()
def once(x,y):
 global s
 assert s.count(x)==1,x[:170]
 s=s.replace(x,y,1)

once('''    # Only the cross-member that occluded the fitted fixture is shortened.''',
'''    # Upper concrete return between the terminal alcove and the shelf.
    # This formerly empty gap had no surface capable of catching the
    # practical in the approved C2 composition. Stop above the work surface.
    var lintel_basis:=Basis(Vector3.UP,.813)
    var lintel_position:=Vector3(-.72,1.766,-7.94)
    var lintel_material:=_concrete("a59a89","res://materials/wall_b",.71)
    lintel_material.normal_scale=.51
    var upper_return:=_box(lintel_position,Vector3(3.86,1.95,.162),lintel_material,lintel_basis)
    upper_return.name="Real concrete return catching the visible fixture"
    upper_return.layers=5
    var return_edge:=_box(lintel_position+lintel_basis*Vector3(1.90,0.,.022),
        Vector3(.082,1.95,.203),side_primer,lintel_basis)
    return_edge.layers=5
    var lower_band:=_box(lintel_position+lintel_basis*Vector3(-.005,-.926,.093),
        Vector3(3.80,.100,.014),dark,lintel_basis)
    lower_band.layers=5
    # Only the cross-member that occluded the fitted fixture is shortened.''')
once('''    # Far lobe from the actual fluorescent fixture.''',
'''    # One restricted high lobe from the SAME visible fixture. The mask
    # prevents any diffuse fill on the distant floor, ceiling or display.
    var return_lobe:=SpotLight3D.new()
    return_lobe.name="WorkshopConcreteReturn"
    return_lobe.position=fixture_c+fixture_b.z*.292-fixture_b.y*.225
    return_lobe.light_energy=4.35
    return_lobe.light_color=Color("f0dec9")
    return_lobe.light_specular=.06
    return_lobe.light_cull_mask=4
    return_lobe.spot_range=6.10
    return_lobe.spot_angle=20.
    return_lobe.spot_attenuation=1.14
    return_lobe.spot_angle_attenuation=1.62
    return_lobe.shadow_enabled=true
    return_lobe.shadow_bias=.065
    return_lobe.shadow_normal_bias=.22
    return_lobe.shadow_blur=1.8
    _world.add_child(return_lobe)
    return_lobe.look_at(Vector3(-.39,1.70,-7.97))
    # Far lobe from the actual fluorescent fixture.''')
once('''    # A small''','''    # A small''') if s.count('    # A small')==1 else None
once('''    # Small neutral bounce around the steel rack edge, not a room light.''',
'''    # The long practical has another part over the actual work surface.
    # Only the bench and its vise receive it, so chair-side shadows and the
    # original room palette are preserved.
    var work_lobe:=SpotLight3D.new()
    work_lobe.name="WorkshopBenchLobe"
    work_lobe.position=fixture_c+fixture_b.z*.32-fixture_b.y*.68
    work_lobe.light_energy=1.52
    work_lobe.light_color=Color("ddc7ac")
    work_lobe.light_specular=.21
    work_lobe.light_cull_mask=8
    work_lobe.spot_range=5.75
    work_lobe.spot_angle=27.
    work_lobe.spot_attenuation=1.08
    work_lobe.spot_angle_attenuation=1.25
    work_lobe.shadow_enabled=true
    work_lobe.shadow_bias=.095
    work_lobe.shadow_normal_bias=.34
    work_lobe.shadow_blur=1.7
    _world.add_child(work_lobe)
    work_lobe.look_at(Vector3(.39,-.91,-6.79))
    # Small neutral bounce around the steel rack edge, not a room light.''')
once('''    bench_top.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF''',
'''    bench_top.layers=9
    bench_top.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF''')
once('''    _tube(Vector3(.341,.122,0.),.012,.185,bolts,vise)
    if not native_stock:''',
'''    _tube(Vector3(.341,.122,0.),.012,.185,bolts,vise)
    for metal_part in vise.get_children():
        if metal_part is GeometryInstance3D:
            metal_part.layers=9
    if not native_stock:''')
once('''render_mode diffuse_burley, specular_disabled;
varying vec3 world;''',
'''render_mode diffuse_burley;
varying vec3 world;''')
once('''            tone*=1.0-.35*pinch-stain+worn;''',
'''            // Elongated, irregular planer marks on this one old timber slab.
            // No tiled clouds; the material remains matte even in this key.
            float grain=sin(p.x*120.+sin(p.y*6.7+p.x*3.)*.57+sin(p.y*2.7)*.91)*.042;
            grain+=sin(p.x*69.+sin(p.y*5.1+p.x*.72)*1.1)*.025;
            float hand=oval(p,vec2(.18,.56),vec2(.65,.94));
            float alias_safe=1.-clamp(fwidth(p.x)*31.,0.,1.);
            float scar=oval(p,vec2(-.21,.56),vec2(.10,.024))*.065
                +oval(p,vec2(.28,.91),vec2(.105,.025))*.044;
            tone*=1.0-.35*pinch-stain+worn+grain*alias_safe*(.70+.30*hand)+scar;''')
once('''    ROUGHNESS=.94;
    SPECULAR=.10;''','''    ROUGHNESS=.91;
    SPECULAR=.18;''')
once('''    door_bounce.light_energy = .65''','''    door_bounce.light_energy = .81''')
if not a.skip_glass:
    once('''const CLOSE_COVER := .77''','''const CLOSE_COVER := .77
const CRT_BOW := .019''')
    a0=s.index('func screen_uv_at(pixel: Vector2)')
    sub='''func _crt_depth(uv:Vector2)->float:
    var p:Vector2=uv*2.-Vector2.ONE
    return CRT_BOW*maxf(0.,1.-p.x*p.x)*maxf(0.,1.-p.y*p.y)

func _crt_vertex(tool:SurfaceTool, uv:Vector2)->void:
    var p:=uv*2.-Vector2.ONE
    var dzdx:=-4.*CRT_BOW*p.x*(1.-p.y*p.y)/SCREEN_SPAN.x
    var dzdy:=4.*CRT_BOW*p.y*(1.-p.x*p.x)/SCREEN_SPAN.y
    tool.set_normal(Vector3(-dzdx,-dzdy,1.).normalized())
    tool.set_uv(uv)
    tool.add_vertex(Vector3((uv.x-.5)*SCREEN_SPAN.x,(.5-uv.y)*SCREEN_SPAN.y,_crt_depth(uv)))

func _curved_monitor()->ArrayMesh:
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    const GRID:=24
    for y in GRID:
        for x in GRID:
            var tl:=Vector2(x,y)/GRID
            var tr:=Vector2(x+1,y)/GRID
            var br:=Vector2(x+1,y+1)/GRID
            var bl:=Vector2(x,y+1)/GRID
            for point in [tl,tr,br,tl,br,bl]:
                _crt_vertex(surface,point)
    return surface.commit()

'''
    s=s[:a0]+sub+s[a0:]
    once('''    var point: Vector3 = trans.affine_inverse() * (hit as Vector3)
    var uv := Vector2(.5 + point.x / SCREEN_SPAN.x, .5 - point.y / SCREEN_SPAN.y)
    if uv.x''','''    var inverse:=trans.affine_inverse()
    var point:Vector3=inverse*(hit as Vector3)
    var uv:=Vector2(.5+point.x/SCREEN_SPAN.x,.5-point.y/SCREEN_SPAN.y)
    var local_eye:Vector3=inverse*ray_from
    var local_ray:=inverse.basis*ray_direction
    # Same 19 mm CRT bow used by the visible mesh and native mouse hit.
    if absf(local_ray.z)>.0001:
        for step in 3:
            point=local_eye+local_ray*(_crt_depth(uv)-local_eye.z)/local_ray.z
            uv=Vector2(.5+point.x/SCREEN_SPAN.x,.5-point.y/SCREEN_SPAN.y)
    if uv.x''')
    once('''    var glass_quad := QuadMesh.new()
    glass_quad.size = SCREEN_SPAN
    _screen.mesh = glass_quad''','''    _screen.mesh = _curved_monitor()''')
    once('''        ALBEDO=live_face ? value : vec3(.053,.056,.048);''','''        // Low intensity off-axis satin response in the outer shoulder.
        // The active rows and all text are still the native viewport image.
        vec2 lob=(UV-vec2(.857,.128))/vec2(.16,.18);
        float edge=exp(-dot(lob,lob)*2.1)*smoothstep(.72,.93,UV.x);
        float grazing=pow(max(0.,1.-abs(dot(normalize(VIEW),normalize(NORMAL)))),1.5);
        vec3 image_rgb=live_face ? value : vec3(.053,.056,.048);
        ALBEDO=image_rgb+vec3(.31,.259,.188)*(edge*(.055+.24*grazing));''')
a.stage.write_text(s)
