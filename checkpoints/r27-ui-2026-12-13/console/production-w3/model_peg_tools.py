"""C2 panel replacement. Units m; Blender Z up, -Y towards player.
Godot local = glTF local (+X along panel, +Y up, +Z forwards).
No lights, gameplay, panel model, collision or other props in export.
"""
import bpy,bmesh,math,os,sys,json
from pathlib import Path
from mathutils import Vector
from mathutils.geometry import tessellate_polygon
O=Path(os.environ.get("C2_TOOLS_OUT","/tmp/FB-20261212/c2w-tools"));O.mkdir(exist_ok=True,parents=True)
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene
scene.unit_settings.system='METRIC'
root=bpy.data.objects.new("C2_WORKSHOP_PEG_TOOLS",None)
scene.collection.objects.link(root)
root["godot_anchor"]="Transform3D(peg_b, peg_c + peg_b * Vector3(.23,0,.077)); scale 1, yaw 0"
root["geometry"]="Visual only. Z=0 at board face after glTF Y-up conversion."
meshes=[]
def mat(name,c,r,m=.0):
    a=bpy.data.materials.new(name);a.diffuse_color=(*c,1);a.use_nodes=True
    p=a.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1)
    p.inputs['Roughness'].default_value=r;p.inputs['Metallic'].default_value=m
    p.inputs['Specular IOR Level'].default_value=.18
    return a
steel=mat("Hammer_BlackenedSteel",(.137,.139,.118),.88,.21)
face=mat("Hammer_WorkedFaces_DrySteel",(.255,.244,.191),.83,.24)
wood=mat("Hammer_OiledHickory_Medium",(.283,.150,.069),.91)
wear=mat("Hammer_DryEdgeRub",(.342,.202,.093),.92)
iron=mat("Pliers_BlackenedToolSteel",(.103,.109,.094),.88,.25)
rubber=mat("Pliers_AgedOxbloodGrip",(.186,.075,.046),.93)
spanner=mat("Spanner_DulledForging",(.187,.200,.171),.86,.34)
rim=mat("Spanner_WorkedEdges",(.238,.242,.193),.87,.31)
mount=mat("Peg_Clip_DullGunmetal",(.090,.091,.070),.94,.18)
mounthead=mat("Peg_Screw_Oxidised",(.171,.164,.139),.95,.23)

# Input to mesh routines is glTF-oriented. Convert to Blender at geometry
# creation, so no additional confusing root transform appears in its GLB.
def B(p): return (p[0],-p[2],p[1])
def make(name,verts,faces,material,bevel=0):
    m=bpy.data.meshes.new(name+"_LP");m.from_pydata([B(p) for p in verts],[],faces);m.update()
    bm=bmesh.new();bm.from_mesh(m);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(m);bm.free();m.update()
    uv=m.uv_layers.new(name="TRIM_UV")
    for p in m.polygons:
        nd=max(range(3),key=lambda j:abs(p.normal[j]))
        for li in p.loop_indices:
            x,y,z=m.vertices[m.loops[li].vertex_index].co
            uu,vv=(y*5+1,z*1.1+.5) if nd==0 else ((x*.74+.5,z*1.1+.5) if nd==1 else (x*.74+.5,y*5+1))
            uv.data[li].uv=(uu,vv)
    obj=bpy.data.objects.new(name,m);obj.parent=root;scene.collection.objects.link(obj)
    obj.data.materials.append(material)
    if bevel:
        md=obj.modifiers.new("edge break 1 segment","BEVEL")
        md.width=bevel;md.segments=1;md.limit_method="ANGLE";md.angle_limit=.5
    meshes.append(obj);return obj

def flat(name,p,k0,k1,material,bevel=.0016):
    pts=[Vector((x,y,0.)) for x,y in p]
    # Map either returned vertex indices or coordinates, across Blender versions.
    lut={(v.x,v.y):i for i,v in enumerate(pts)}
    tris=[tuple(v if isinstance(v,int) else lut[(v.x,v.y)] for v in a) for a in tessellate_polygon([pts])]
    n=len(p);v=[(x,y,k) for k in (k0,k1) for x,y in p]
    fs=[tuple(reversed(t)) for t in tris]+[tuple(i+n for i in t) for t in tris]
    fs.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    return make(name,v,fs,material,bevel)

def path(name,pts,radii,material,n=8):
    verts=[]
    for i,pt in enumerate(pts):
        point=Vector(pt);t=(Vector(pts[min(i+1,len(pts)-1)])-Vector(pts[max(0,i-1)])).normalized()
        axis=Vector((0,0,1))
        if abs(axis.dot(t))>.89:axis=Vector((1,0,0))
        v=t.cross(axis).normalized();w=t.cross(v).normalized()
        rx,ry=radii[i]
        for j in range(n):
            angle=j*math.tau/n
            verts.append(point+v*(rx*math.cos(angle))+w*(ry*math.sin(angle)))
    fs=[tuple(range(n-1,-1,-1))];start=(len(pts)-1)*n
    fs.append(tuple(start+j for j in range(n)))
    fs.extend((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j)
               for i in range(len(pts)-1) for j in range(n))
    return make(name,verts,fs,material)

def rod(name,p1,p2,ra,m,n=10):
    return path(name,[p1,p2],[(ra,ra),(ra,ra)],m,n)
def disc(name,x,y,z0,z1,r,m,n=10):
    return rod(name,(x,y,z0),(x,y,z1),r,m,n)
def rect(name,x,y,wx,hy,z0,z1,m):
    return flat(name,[(x-wx/2,y-hy/2),(x+wx/2,y-hy/2),(x+wx/2,y+hy/2),
                     (x-wx/2,y+hy/2)],z0,z1,m,.0012)
def hook(name,x,y,reach=.12):
    rect(name+"_anchor",x,y,.068,.107,0,.011,mount)
    for iy in (-.032,.034):disc(name+"_fix",x,y+iy,.011,.021,.011,mounthead,6)
    points=[(x,y,.012),(x,y-.011,.044),(x,y-.015,reach-.024),(x,y-.009,reach),(x,y+.032,reach)]
    path(name+"_foldedPeg",points,[(.012,.011)]*5,mount,8)

# Hickory hammer, broad smooth striking end and distinct split claw.
path("Hammer_Hickory_Handle", [(-.452,-.381,.104),(-.443,-.358,.104),(-.403,-.263,.103),
    (-.374,-.098,.097),(-.367,.048,.095),(-.379,.188,.095),(-.384,.263,.096)],
    [(.026,.023),(.045,.032),(.040,.027),(.035,.025),(.027,.024),(.031,.025),(.028,.024)],wood,10)
# Thin hard-work wear: the polished heel, not a speckled texture.
path("Hammer_SoftHandleEnd", [(-.447,-.373,.105),(-.441,-.362,.105),(-.434,-.344,.105)],
    [(.033,.023),(.042,.027),(.044,.029)],wear,10)
flat("Hammer_ForgedEye",[(-.501,.229),(-.408,.218),(-.299,.226),(-.248,.259),(-.244,.306),(-.304,.339),(-.454,.337),(-.501,.314)],.039,.153,steel,.0035)
path("Hammer_StraightStrike", [(-.499,.284,.096),(-.524,.284,.096),(-.541,.284,.096),(-.552,.284,.096),(-.616,.284,.096),(-.626,.284,.096)],
     [(a,a) for a in (.044,.047,.061,.061,.061,.056)],face,12)
for side,edgez in enumerate((.061,.132)):
    flat("Hammer_SplitClaw_"+str(side),[(-.285,.322),(-.236,.316),(-.196,.286),(-.160,.243),(-.135,.207),
        (-.141,.186),(-.180,.198),(-.21,.240),(-.249,.258),(-.295,.252)],
        edgez-.017,edgez+.018,steel,.0024)
hook("Hammer_Peg_A",-.572,.194,.125)
hook("Hammer_Peg_B",-.201,.201,.117)

# Hinged red-handled long-nose pliers. The narrow open V is readable in silhouette.
for side in (-1,1):
    def skew(x,y):return (.074+side*x+y*.045,y+.015)
    pts=[skew(x,y) for x,y in [(.008,.045),(.032,.096),(.043,.16),(.040,.256),(.055,.302),
                                (.076,.283),(.078,.181),(.073,.092),(.054,.021),(.038,-.051),
                                (.081,-.137),(.100,-.237),(.119,-.325),(.09,-.355),(.063,-.304),
                                (.033,-.18),(.008,-.075)]]
    flat("Pliers_ForgedArm_"+str(side),pts,.056 if side<0 else .069,.100 if side<0 else .114,iron,.002)
    profile=[skew(.053,-.119),skew(.075,-.204),skew(.090,-.282),skew(.106,-.340),skew(.118,-.363)]
    path("Pliers_OxbloodGrip_"+str(side),[(x,y,.087) for x,y in profile],
       [(.021,.017),(.036,.024),(.032,.025),(.032,.024),(.018,.014)],rubber,10)
    # Notched tips and working contact flats, no excessive detailing.
    rect("Pliers_JawContact_"+str(side),.074+side*.051,.245,.023,.084,.103,.112,spanner)
disc("Pliers_Pivot",.074,.039,.096,.134,.045,spanner,12)
disc("Pliers_Central_Pin",.074,.039,.134,.150,.019,mounthead,10)
hook("Pliers_Peg",.106,.108,.122)

# Combination wrench: open crescent at top, and a real open 12-sided ring.
wx=.469
flat("Spanner_OpenJaw",[(wx-.111,.342),(wx-.128,.300),(wx-.104,.234),(wx-.048,.188),(wx-.034,.132),
    (wx+.029,.127),(wx+.040,.185),(wx+.101,.221),(wx+.115,.277),(wx+.092,.329),
    (wx+.045,.353),(wx+.042,.278),(wx+.001,.241),(wx-.047,.270),(wx-.059,.350)],
    .035,.101,spanner,.0035)
flat("Spanner_ForgedShank",[(wx-.032,.180),(wx+.036,.163),(wx+.066,-.251),(wx+.008,-.278),(wx-.006,-.208)],.045,.082,spanner,.003)
flat("Spanner_StampedCenter",[(wx-.012,.116),(wx+.016,.110),(wx+.039,-.184),(wx+.022,-.199)],.080,.087,rim,.001)
cy=-.286;cx=wx+.040
verts=[]
for z in (.033,.090):
    for radius in (.070,.039):
        for i in range(12):
            ang=math.tau*i/12
            verts.append((cx+radius*math.cos(ang),cy+radius*math.sin(ang),z))
fs=[]
for i in range(12):
    j=(i+1)%12
    fs.extend([(i,j,j+12,i+12),(24+i,36+i,36+j,24+j),(i,24+i,24+j,j),(12+i,12+j,36+j,36+i)])
make("Spanner_ThroughRing",verts,fs,spanner,.0022)
hook("Spanner_Peg",wx+.034,.259,.122)

bpy.ops.object.select_all(action='DESELECT')
for ob in [root]+meshes:ob.select_set(True)
bpy.context.view_layer.objects.active=root
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(O/"C2-Workshop-PegTools.blend"))
bpy.ops.export_scene.gltf(filepath=str(O/"C2-Workshop-PegTools.glb"),export_format='GLB',use_selection=True,
    export_yup=True,export_apply=True,export_texcoords=True,export_normals=True,
    export_materials='EXPORT',export_lights=False,export_cameras=False,export_extras=True)
bpy.context.view_layer.update()
D=bpy.context.evaluated_depsgraph_get()
verts=[(v.co.x,v.co.z,-v.co.y) for ob in meshes for v in ob.evaluated_get(D).data.vertices]
bmin=[min(v[i] for v in verts) for i in range(3)];bmax=[max(v[i] for v in verts) for i in range(3)]
tris=sum(sum(max(len(p.vertices)-2,0) for p in ob.evaluated_get(D).data.polygons) for ob in meshes)
r={"bounds_godot":[bmin,bmax],"extent_m":[bmax[i]-bmin[i] for i in range(3)],"triangles":tris,"mesh_nodes":len(meshes),
   "godot_offset_in_peg_basis":[.23,0,.077],"scale":1,"lighting":False,"collision":False}
(O/"C2-Workshop-PegTools-manifest.json").write_text(json.dumps(r,indent=2))
print("BUILD MANIFEST",r,flush=True)
if "--preview" not in sys.argv:sys.exit(0)
# Render only after serializing GLB and .blend. The stage and lights stay here.
peg=mat("Preview_only_board",(.167,.178,.136),.95)
rect("Preview_only_board",0,0,1.52,1.03,-.035,-.005,peg)
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
for label,pos,energy,sz,col in [
    ('Key',(-1.5,-2.6,2.1),100,1.9,(1.,.87,.71)),
    ('Fill',(1.0,-2.7,.30),37,2.4,(.84,.92,1.))]:
    d=bpy.data.lights.new(label,'AREA');n=bpy.data.objects.new(label,d);scene.collection.objects.link(n)
    n.location=pos;aim(n,(0,0,.1));d.energy=energy;d.shape='DISK';d.size=sz;d.color=col
cam=bpy.data.objects.new('Camera',bpy.data.cameras.new('Camera'));scene.collection.objects.link(cam)
cam.location=(.51,-3.0,.48);aim(cam,(0,0,.005));cam.data.type='ORTHO';cam.data.ortho_scale=1.57;scene.camera=cam
scene.world.color=(.08,.08,.08)
scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=24;scene.cycles.use_denoising=False
scene.render.resolution_x=1040;scene.render.resolution_y=760;scene.render.resolution_percentage=100
scene.render.filepath=str(O/"C2-Workshop-PegTools-preview.png");bpy.ops.render.render(write_still=True)
