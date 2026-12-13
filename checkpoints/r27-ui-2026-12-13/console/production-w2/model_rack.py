"""Standalone C2 workshop rack. Blender 4.3+, meters, Z up, front -Y.
Build: blender -b --factory-startup --python build_c2_workshop_rack.py
Godot receives +Y up, +Z front; place at (2.24,-2.72,-9.72), no scale or yaw.
"""
from pathlib import Path
import math, os, sys, json
from collections import defaultdict
import bpy, bmesh
from mathutils import Vector

OUT=Path(os.environ.get("C2_RACK_OUT", "/tmp/FB-20261212/c2w-rack"))
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene
scene.unit_settings.system="METRIC"
scene.unit_settings.scale_length=1.0

def material(name,col,rough=.86,metal=.12):
    mat=bpy.data.materials.new(name)
    mat.diffuse_color=(*col,1)
    mat.use_nodes=True
    p=mat.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*col,1)
    p.inputs["Roughness"].default_value=rough
    p.inputs["Metallic"].default_value=metal
    p.inputs["Specular IOR Level"].default_value=.18
    return mat

M={
 "frame":material("C2_Angle_OliveBakedEnamel",(.153,.166,.133)),
 "shelf":material("C2_PressedShelf_OliveGrey",(.123,.130,.105),.90,.08),
 "lip":material("C2_FoldedReturn_DryOliveGrey",(.183,.191,.159),.85,.13),
 "gusset":material("C2_Brace_DarkerSteel",(.098,.108,.086),.91,.16),
 "washer":material("C2_StampWashers_Oxide",(.085,.084,.071),.91,.22),
 "head":material("C2_HexHead_DulledZinc",(.189,.184,.151),.89,.23),
 "wear":material("C2_DryEdgeRub",(.213,.205,.168),.92,.17),
}
# Box shells use actual geometry; units are meters. Batch by category/material.
D=defaultdict(list)
def box(group,key,at,size,axis=None,degree=0):
    x,y,z=size
    assert min(size)>0
    vs=[Vector(a) for a in ((-x/2,-y/2,-z/2),(x/2,-y/2,-z/2),
        (x/2,y/2,-z/2),(-x/2,y/2,-z/2),(-x/2,-y/2,z/2),(x/2,-y/2,z/2),
        (x/2,y/2,z/2),(-x/2,y/2,z/2))]
    if axis:
        from mathutils import Matrix
        rot=Matrix.Rotation(degree,3,axis)
        vs=[rot@v for v in vs]
    vs=[v+Vector(at) for v in vs]
    D[(group,key)].append((vs,[(3,2,1,0),(4,5,6,7),(0,1,5,4),
      (1,2,6,5),(2,3,7,6),(3,0,4,7)]))

def extents(group,key,x0,x1,y0,y1,z0,z1):
    box(group,key,((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),(x1-x0,y1-y0,z1-z0))

def cylinder_y(group,key,at,r,d,verts):
    x,y,z=at
    vs=[]
    for f in (-.5,.5):
        for i in range(verts):
            a=math.tau*i/verts
            vs.append((x+r*math.cos(a),y+f*d,z+r*math.sin(a)))
    fs=[tuple(range(verts)),tuple(reversed(range(verts,2*verts)))]
    fs.extend((i,verts+i,verts+(i+1)%verts,(i+1)%verts) for i in range(verts))
    D[(group,key)].append((vs,fs))

def strap(group,key,a,b,w,th):
    x1,y1,z1=a; x2,y2,z2=b
    assert y1==y2
    length=math.hypot(x2-x1,z2-z1)
    angle=math.atan2(x2-x1,z2-z1)
    box(group,key,((x1+x2)/2,y1,(z1+z2)/2),(w,th,length),"Y",angle)

H=4.23
UPRIGHT=(1.525,.342)
FRONT_Y=-.385
BACK_Y=.385
DTH=.79
TOP=(1.298,2.041,2.989) # Godot −1.422,−.679,+.269 m with default root placement.
shelf_names=("lower","middle_stock","upper")
for hand in (-1,1):
    x=hand*UPRIGHT[0]
    for where,y in (("front",FRONT_Y),("rear",BACK_Y)):
        front=where=="front"
        group=f"{where}_{'left' if hand<0 else 'right'}_L_post"
        tongue=hand*1.53
        lo,hi=sorted((tongue-hand*.111,tongue+hand*.010))
        web=(y+.001,y+.017) if front else (y-.017,y-.001)
        ret=(web[0],web[1]+.105) if front else (web[0]-.105,web[1])
        outlo,outhi=sorted((tongue-hand*.005,tongue+hand*.010))
        extents(group,"frame",outlo,outhi,*ret,.013,H)
        if front:
            inner_lo,inner_hi=sorted((tongue-hand*.111,tongue-hand*.006))
            slot_x=tongue-hand*.058
            # Open rectangular perforations, not decals; five bolts share four mount rows.
            gap=.0135
            extents(group,"frame",inner_lo,slot_x-gap,*web,.017,H)
            extents(group,"frame",slot_x+gap,inner_hi,*web,.017,H)
            rows=[.169+.235*i for i in range(17)]
            cuts=[r for r in rows if not any(abs(r-(s-.055))<.037 for s in TOP)]
            start=.017
            for r in cuts:
                extents(group,"frame",slot_x-gap,slot_x+gap,*web,start,r-.018)
                start=r+.018
            extents(group,"frame",slot_x-gap,slot_x+gap,*web,start,H)
        else:
            extents(group,"frame",lo,hi,*web,.017,H)
        box(group,"gusset",(x-hand*.031,y+(.032 if front else -.032),.010),(.19,.178,.020))
        
        if front:
            for lvl in TOP:
                cyl_z=lvl-.050
                bolt_x=tongue-hand*.052
                cylinder_y(group,"washer",(bolt_x,y-.004,cyl_z),.0225,.011,10)
                cylinder_y(group,"head",(bolt_x,y-.012,cyl_z),.0145,.009,6)
            # One subdued worn metal rub near two real fixings on the business-side.
            if hand==1:
                for z in (2.061, 1.278):
                    box(group,"wear",(tongue-hand*.088,y-.0014,z),(.011,.002,.083))

for i,z in enumerate(TOP):
    group="shelf_"+shelf_names[i]
    # Sheet tray surface continues to the old envelope. Folds wrap underneath.
    box(group,"shelf",(0,.000,z-.010),(3.025,.739,.020))
    for k in (-1,1):
        yf=k*.365
        box(group,"lip",(0,yf,z-.035),(3.025,.017,.068))
        box(group,"gusset",(0,yf-k*.014,z-.066),(3.025,.037,.012))
        xl=k*1.492
        box(group,"lip",(xl,0,z-.033),(.017,.716,.058))
        box(group,"gusset",(xl-k*.016,0,z-.062),(.040,.716,.010))
        # Folded support tab into the post behind the face and steel underside.
        for side in (-1,1):
            box(group,"gusset",(xl-k*.035,side*.305,z-.065),(.115,.145,.082))
    # Two local narrow contact rubs on the front shelf fold; nonrepeating.
    for xx, ww in ([(-.90,.21),(.37,.16)], [(-.42,.15),(1.05,.34)], [(-1.11,.16),(.12,.25)])[i]:
        box(group,"wear",(xx,-.3755,z-.030),(ww,.003,.008))
# Open crossings behind the goods, no full back panel. Rear braces in two depths.
strap("rear_cross","gusset",(-1.43,.345,.406),(1.43,.345,3.54),.064,.015)
strap("rear_cross","gusset",(1.43,.361,.406),(-1.43,.361,3.54),.064,.015)
for hand in (-1,1):
    x=1.405*hand
    for z in (.40,3.52):
        box("rear_cross","gusset",(x,.347,z),(.14,.025,.146))
        cylinder_y("rear_cross","head",(x,.331,z),.015,.010,6)

model=bpy.data.collections.new("C2_Rack_Production")
scene.collection.children.link(model)
all_objects=[]

def uv_for_mesh(mesh):
    # Meter-based directional sheet-metal UV for every face. Distinct axes
    # occupy separate thirds of the UV sheet, with padding. No final texture.
    uv=mesh.uv_layers.new(name="TRIM_UV")
    for p in mesh.polygons:
        n=p.normal; orientation=max(range(3),key=lambda q: abs(n[q]))
        for li in p.loop_indices:
            x,y,z=mesh.vertices[mesh.loops[li].vertex_index].co
            if orientation==0: u=(y+.42)/.84; v=z/4.27
            elif orientation==1: u=(x+1.67)/3.34; v=z/4.27
            else: u=(x+1.67)/3.34; v=(y+.42)/.84
            uv.data[li].uv=(orientation/3+.012+u*.305,.018+v*.964)

for (group,key), parts in D.items():
    vertices=[]; polys=[]; base=0
    for vs,fs in parts:
        vertices.extend(vs); polys.extend(tuple(base+i for i in inds) for inds in fs); base+=len(vs)
    mesh=bpy.data.meshes.new(f"{group}_{key}_LP")
    mesh.from_pydata(vertices,[],polys); mesh.update()
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
    mesh.update()
    uv_for_mesh(mesh)
    obj=bpy.data.objects.new(f"{group}_{key}",mesh)
    obj.data.materials.append(M[key]); model.objects.link(obj)
    all_objects.append(obj)
    if key in ("lip","frame","head"):
        mod=obj.modifiers.new("edge break 1 mm","BEVEL")
        mod.width=.0012 if key!="head" else .0007
        mod.segments=1; mod.limit_method="ANGLE";mod.angle_limit=.55

meta=bpy.data.objects.new("C2_WORKSHOP_RACK",None)
model.objects.link(meta)
meta["orientation"]="Z up / -Y front Blender ; +Y up / +Z front glTF Godot"
meta["godot_anchor"]="(2.24, -2.72, -9.72), yaw 0, scale 1"
meta["Godot_support_y_world"]="lower -1.422; middle -0.679; upper +0.269"
meta["collision"]="none; visual menu prop only"
for obj in all_objects:
    obj.parent=meta
    obj.select_set(True)
meta.select_set(True)
bpy.context.view_layer.objects.active=meta
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"C2-Workshop-Rack.blend"))
bpy.ops.export_scene.gltf(
    filepath=str(OUT/"C2-Workshop-Rack.glb"),export_format='GLB',use_selection=True,
    export_yup=True,export_apply=True,export_texcoords=True,export_normals=True,
    export_materials='EXPORT',export_lights=False,export_cameras=False,export_extras=True)
bpy.context.view_layer.update()
deps=bpy.context.evaluated_depsgraph_get()
verts=[v.co.copy() for ob in all_objects for v in ob.evaluated_get(deps).data.vertices]
bb=[[round(fn(p[i] for p in verts),5) for i in range(3)] for fn in (min,max)]
tris=sum(sum(max(len(p.vertices)-2,0) for p in ob.evaluated_get(deps).data.polygons) for ob in all_objects)
summary={
 "bounds_blender":bb, "size_blender":[round(bb[1][i]-bb[0][i],4) for i in range(3)],
 "mesh_nodes":len(all_objects),"evaluated_triangles":tris, "shelf_tops_local_m":TOP,
 "godot_position":[2.24,-2.72,-9.72], "godot_yaw_degrees":0, "scale":1,
 "contains_stock":False, "contains_collision":False, "contains_lighting":False,
 "uv":"TRIM_UV meter-based orthographic trim; directional zones; deliberate overlapping between parts using same material"
}
(OUT/"C2-Workshop-Rack-manifest.json").write_text(json.dumps(summary,indent=2))
print("BUILD_MANIFEST",summary,flush=True)
if "--preview" not in sys.argv:
    sys.exit(0)

# Optional preview scene only after GLB/BLEND saves; none of this is serialized.
def aim(ob,at):
    ob.rotation_euler=(Vector(at)-ob.location).to_track_quat('-Z','Y').to_euler()
def area(name,at,watts,tint,size):
    data=bpy.data.lights.new(name,"AREA")
    ob=bpy.data.objects.new(name,data);scene.collection.objects.link(ob)
    ob.location=at;aim(ob,(0,0,2.0));data.energy=watts;data.color=tint;data.shape="DISK";data.size=size
area("Preview key",(-3.9,-4.5,6.6),610,(1,.91,.77),4.3)
area("Preview fill",(4.1,-3.0,4.7),280,(.85,.90,1),3.7)
area("Preview rim",(0,3.5,5.7),290,(.90,.95,1),3.1)
bg=material("Preview only",(.035,.035,.032),.95,0)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.006))
bpy.context.object.data.materials.append(bg)
camera=bpy.data.objects.new("Preview camera",bpy.data.cameras.new("Preview camera"))
scene.collection.objects.link(camera)
camera.location=(4.8,-11.7,5.3);aim(camera,(0,0,2.13))
camera.data.type="ORTHO";camera.data.ortho_scale=5.1;scene.camera=camera
scene.world.color=(.08,.08,.08)
scene.render.engine="CYCLES";scene.cycles.device="CPU";scene.cycles.samples=24;scene.cycles.use_denoising=False
scene.render.resolution_x=850;scene.render.resolution_y=920;scene.render.resolution_percentage=100
scene.render.filepath=str(OUT/"C2-Workshop-Rack-preview.png")
bpy.ops.render.render(write_still=True)
