"""C2 production terminal. Blender 4.3: folded steel enclosure with integrated
keywell, physically separate CRT bezel and key caps. Godot basis is authored
explicitly; dimensions are in title-world metres, not scaled on import.

blender --background --threads 4 --python model_cabinet.py -- /path/to/cabinet.glb
"""
import bpy, bmesh, json, math, sys
from pathlib import Path
from mathutils import Vector
from math import cos,sin,pi
out=Path(sys.argv[sys.argv.index("--")+1])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for d in list(bpy.data.materials): bpy.data.materials.remove(d)

# Matcher preserves the validated render-plane geometry and pointer mapping.
C=Vector((-1.1182352,-.1049485,-3.3))
X=Vector((.57857224,-.03398485,-.81492282))
Y=Vector((-.20278399,.96176575,-.18407959))
Z=Vector((.79002077,.27175664,.54955938))
desk=-1.070
def panel(x,y,z):
    return C+X*x+Y*y+Z*z
def blender(v):
    x,y,z=v
    return (x,-z,y)
def level(x,z,h=desk):
    return (h-C.y-X.y*x-Z.y*z)/Y.y
def tolin(c):return c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4
def paint(name,ink,rough,metal=0.):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    c=tuple(tolin(int(ink[i:i+2],16)/255.) for i in [0,2,4])+(1.,)
    m.diffuse_color=c
    bs=m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value=c
    bs.inputs["Roughness"].default_value=rough
    bs.inputs["Metallic"].default_value=metal
    bs.inputs["Specular IOR Level"].default_value=.31
    return m
rim=paint("CRT cast frame | greige baked enamel","898174",.85,.18)
gray=paint("Cabinet | oxide green enamel","6d6a5a",.89,.13)
side=paint("Cabinet | folded olive steel","646051",.91,.16)
returning=paint("Bent lip | worn oxide","88806d",.86,.28)
bare=paint("Machined hinge steel","7d7666",.70,.57)
dark=paint("Recess | black phosphated steel","393a32",.93,.11)
gasket=paint("CRT gasket | lampblack elastomer","282922",.96)
deck=paint("Welded keywell | warm umber enamel","77645a",.86,.16)
under=paint("Base underside | black brown","50463b",.92,.17)
fast=paint("Countersunk fastener","605d4f",.78,.44)
slot=paint("Slotted screw recess","3c392f",.92,.14)
key_light=paint("Key tops | aged PBT","aa9e85",.91)
key_medium=paint("Key tops | part replacement","9b907b",.88)
key_dark=paint("Modifiers | warm charcoal","7c7365",.92)
key_beige=paint("Space bar | off-white PBT","b1a38b",.90)

def mesh(name,verts,faces,material,bevel=0,steps=2, angle=0.23):
    md=bpy.data.meshes.new(name)
    md.from_pydata([blender(v) for v in verts],[],faces); md.update()
    bm=bmesh.new();bm.from_mesh(md)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(md);bm.free()
    o=bpy.data.objects.new(name,md);bpy.context.collection.objects.link(o)
    o.data.materials.append(material)
    if bevel:
        b=o.modifiers.new("Bend brake radius","BEVEL")
        b.width=bevel;b.segments=steps;b.limit_method="ANGLE";b.angle_limit=angle
        b.affect="EDGES";b.harden_normals=True
        n=o.modifiers.new("Area weighted normals","WEIGHTED_NORMAL");n.keep_sharp=True
    return o

def prism(name,f,polygon,lo,hi,mat,bevel=.004):
    vv=[f(x,y,d) for d in [lo,hi] for x,y in polygon];n=len(polygon)
    fs=[tuple(reversed(range(n))),tuple(range(n,n*2))]
    fs += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return mesh(name,vv,fs,mat,bevel)

def block(name,f,p,size,mat,bevel=.004):
    x,y,z=p;w,h,d=(v/2 for v in size)
    return prism(name,f,[(x-w,y-h),(x+w,y-h),(x+w,y+h),(x-w,y+h)],z-d,z+d,mat,bevel)

def clock_pts(hx,hy,r,sx=0.,sy=0.,n=5):
    q=[]
    for ax,ay,a0 in [(hx-r,hy-r,0.),(-hx+r,hy-r,90.),(-hx+r,-hy+r,180.),(hx-r,-hy+r,270.)]:
        q.extend((sx+ax+r*cos(math.radians(a0+90.*i/n)),sy+ay+r*sin(math.radians(a0+90.*i/n))) for i in range(n+1))
    return q
def bands(name,f,sections,mat,finish=.0):
    """Closed rectangular-ring sections ordered around its cross-section."""
    vs=[];n=len(sections[0][0])
    for xy,z in sections:vs.extend(f(x,y,z) for x,y in xy)
    fs=[]
    for k in range(len(sections)):
        j=(k+1)%len(sections)
        fs.extend((k*n+i,k*n+(i+1)%n,j*n+(i+1)%n,j*n+i) for i in range(n))
    return mesh(name,vs,fs,mat,finish,2)
def rectring(name,f,seq,mat):
    return bands(name,f,[(clock_pts(*a[:-1]),a[-1]) for a in seq],mat)
def lathe(name,f,center,profiles,mat,n=24):
    cx,cy,cz=center
    vs=[f(cx+r*cos(i*2*pi/n),cy+r*sin(i*2*pi/n),cz+d) for r,d in profiles for i in range(n)]
    fs=[tuple(reversed(range(n))),tuple(range(n*(len(profiles)-1),n*len(profiles)))]
    for k in range(len(profiles)-1):
        fs.extend((k*n+i,k*n+(i+1)%n,(k+1)*n+(i+1)%n,(k+1)*n+i) for i in range(n))
    o=mesh(name,vs,fs,mat)
    for p in list(o.data.polygons)[2:]:p.use_smooth=True
    return o

# Main side cheek is a single deep folded contour with a visibly dropped heel.
# Old model was composed of a shallow cuboid plus four independent plates.
def upper_deck(z):
    # Existing slope and keyboard bearings remain intact. Only the exposed
    # last part of the lip drops toward the desk for one long clean diagonal.
    toe=max(0.,min(1.,(z-.935)/.175))
    return .211-.060*z-.042*toe*toe
def upright_back(y):
    # A true vertical back in world space. If Z were constant in the inclined
    # screen basis the entire body would look like a collapsed laptop lid.
    return -.795+.2828*(y+.802)
def side_contour(x):
    return [(-.71,.075),(.695,.075),(.752,.030),(.995,-.065),
            (1.070,-.139),(1.070,-.344),(.895,upright_back(.895)),
            (.732,upright_back(.732)),(level(x,-.795)+.006,-.795),
            (level(x,1.055)+.006,1.055),
            (level(x,1.055)+upper_deck(1.055)-.014,1.055),
            (level(x,.285)+.211-.060*.285-.02,.285)]
def cheek(name,x0,x1,mat):
    verts=[panel(x,y,z) for x in [x0,x1] for y,z in side_contour(x)]
    num=len(verts)//2
    faces=[tuple(range(num)),tuple(reversed(range(num,num*2)))]
    faces.extend((i,(i+1)%num,(i+1)%num+num,i+num) for i in range(num))
    return mesh(name,verts,faces,mat,.012,3)
cheek("Left folded cheek / footprint / front hinge edge",-1.065,-.989,side)
cheek("Right folded cheek / continuous footprint",1.109,1.180,side)
# Formed return stops immediately behind the surveyed keyboard rear edge.
# The operating shelf rises into it; all key rows must remain exposed.
verts=[]
for x in [-1.025,1.139]:
    for y,z in [(-.712,.082),(-.735,.111),
                (level(x,.146)+.211-.060*.146,.146),
                (level(x,.146)+.162,.146),
                (level(x,.071)+.110,.071),(-.729,-.030),(-.699,-.033)]:
        verts.append(panel(x,y,z))
n=len(verts)//2
faces=[tuple(range(n)),tuple(reversed(range(n,n*2)))]
faces.extend((j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n))
mesh("Formed lower CRT closure into operator shelf",verts,faces,side,.010,2)
# Side inspection seam is spaced well outside the bore of the outer steel.
def left_cam(u,v,w): return panel(-1.074+w,v,u)
prism("Recessed split of left inspection skin",left_cam,
      [(-.666,-.685),(-.322,.795),(-.267,.925),(-.177,.925),(-.099,.786),(-.085,-.680)],
      -.004,.007,dark,.004)
prism("Removable left inspection skin",left_cam,
      [(-.643,-.658),(-.302,.790),(-.255,.902),(-.182,.902),(-.121,.776),(-.107,-.657)],
      -.012,-.003,side,.008)
# Bent roof and its 35-degree apron. Both run all the way to the backplate.
bands("Brake-folded overhead shell",panel,[
    ([(-1.05,.690),(1.163,.690),(1.163,.718),(-1.05,.718)],.075),
    ([(-1.05,.975),(1.163,.975),(1.163,1.029),(-1.05,1.029)],-.055),
    ([(-1.05,1.030),(1.163,1.030),(1.163,1.073),(-1.05,1.073)],-.147),
    ([(-1.05,1.031),(1.163,1.031),(1.163,1.073),(-1.05,1.073)],-.334),
    ([(-1.05,.849),(1.163,.849),(1.163,.897),(-1.05,.897)],upright_back(.884)),
],gray,.005)
def rear_frame(x,y,z):return panel(x,y,upright_back(y)+z)
block("Deep removable vertical backplane",rear_frame,(.056,.019,.012),(2.14,1.743,.048),side,.013)
# Top brow is a bent inset panel, not the disproportionately high R27 billboard.
def brow(x,y,z):return panel(x,y,z-(y-.731)*.31)
prism("Enamel ID fascia",brow,
      [(-1.018,.729),(1.151,.729),(1.151,.748),(1.062,.975),(-.954,.975),(-1.018,.947)],
      .031,.086,gray,.011)
block("Top rolled flange",brow,(.047,.990,.063),(2.034,.037,.036),returning,.006)
# Aperture plate and bevel: wide access flange, short butt-jointed frame, real
# drop into the seal. Larger mould clearances on the near side avoid cropping
# the protected 1.33658 x 1.18039 optical panel at the 16:9 hero angle.
rectring("Single pressed main front panel",panel,[
    (1.080,.744,.065,.060,-.009,.030),
    (1.080,.744,.065,.060,-.009,.077),
    (.811,.692,.066,-.002,-.006,.077),
    (.811,.692,.066,-.002,-.006,.030),
],gray)
rectring("Cast CRT rim with actual angled throat and rounded corners",panel,[
    (.818,.704,.058,-.003,-.007,.065),
    (.816,.699,.055,-.003,-.007,.102),
    (.794,.679,.051,-.003,-.006,.128),
    (.738,.631,.035,-.003,-.001,.128),
    (.708,.608,.025,-.002,.000,.045),
    (.708,.608,.024,-.002,.000,-.012),
    (.818,.704,.058,-.003,-.007,-.012),
],rim)
rectring("Replaceable neoprene CRT seal",panel,[
    (.712,.611,.030,-.002,.000,.038),
    (.702,.603,.022,-.002,.000,.030),
    (.682,.594,.021,.000,.000,.006),
    (.682,.594,.019,.000,.000,-.014),
    (.712,.611,.030,-.002,.000,-.014),
],gasket)
# Beneath the front plate is a real dark CRT cabinet, but no new screen texture.
block("Inner CRT casting rear",panel,(.000,.000,-.395),(1.543,1.296,.115),dark,.020)
# Pair of factory pocket hinges with actual inlaid knuckles.
def hinge_frame(s):
    return lambda x,y,z: panel(x-.968,y+s,z+.093)
for k,y0 in enumerate([-.468,.454]):
    f=hinge_frame(y0)
    block("Hinge leaf J"+str(k),f,(.035,0.,.004),(.152,.199,.043),bare,.008)
    block("Hinge leaf C"+str(k),f,(-.072,0.,.008),(.068,.176,.052),side,.005)
    def hinge_axis(x,y,z):
        return f(x-.056,z,y+.028)
    for row,h in [(-.075,.061),(-.005,.074),(.073,.066)]:
        lathe("Hinge barrel",hinge_axis,(0.,0.,row),
              [(.026,-h*.5),(.029,-h*.43),(.029,h*.43),(.026,h*.5)],bare,20)
    for dy in [-.059,.060]:
        lathe("Flush hinge screws",f,(.071,dy,.020),
              [(.011,0.),(.016,.006),(.016,.010),(.009,.013)],fast,12)
        block("Screw slot",f,(.071,dy,.033),(.017,.003,.0015),slot,.0005)
for k,(x,y) in enumerate([(-.766,-.649),(.766,-.648),(-.766,.653),(.766,.650),(1.093,.568),(1.093,-.655)]):
    z=.129 if abs(x)<.90 else .079
    lathe("Recessed main screw "+str(k),panel,(x,y,z),
          [(.015,0.),(.020,.002),(.016,.007),(.015,.009)],fast,14)
    block("Slotted screw "+str(k),panel,(x,y,z+.0095),(.018,.004,.0015),slot,.0004)

# Folded base ties the monitor to the keywell, descending to the SAME work
# surface over the entire width (old case floated on top of a separate slab).
def base_xy(x,y,z): return panel(x,level(x,z)+y,z)
keywell=[(-1.045,-.038),(1.205,-.038),(1.243,1.005),(1.148,1.111),(-.975,1.111),(-1.065,1.008)]
def base_cap(x,z,h):
    # The keywell is slightly sloped toward the operator; Z follows the case.
    return base_xy(x,.005 + (upper_deck(z)-.005)*(h-.004)/.069,z)
prism("Continuous keywell deck and folded turned-down lip",base_cap,keywell,.004,.073,deck,.014)
prism("Narrow rolled toe join",base_cap,[(-1.046,.989),(1.109,.989),(1.130,1.007),(-1.018,1.007)],.068,.075,deck,.002)
for x in [-.962,1.063]:
    lathe("Integrated toe fixing",lambda a,b,c:base_cap(a,b,c),(x,.986,.077),
          [(.015,0.),(.015,.005),(.010,.008)],fast,12)

# Directly supporting the same deck edge. There is no separate desk plane
# rotated beneath the console: the support throat follows the authored toe.
pedestal=paint("Operator desk | oxide powder finish","49463b",.91,.08)
drawer=paint("Operator drawers | dark warm enamel","575045",.89,.12)
def below(x,z,height):
    return base_xy(x,height,z)
prism("Continuous cabinet footing under keywell",below,
      [(-1.011,-.73),(1.143,-.73),(1.198,.990),(1.111,1.052),(-.933,1.052),(-1.029,.963)],
      -1.53,-.006,pedestal,.020)
prism("Inset toe-kick | room floor contact",below,
      [(-.939,-.610),(1.087,-.610),(1.107,.883),(-.961,.883)],
      -1.648,-1.516,under,.009)
def drawer_f(x,y,z):
    return below(x,1.048+z,y)
for row,yr in enumerate([-.233,-.670,-1.101]):
    block("True drawer reveal "+str(row),drawer_f,(.02,yr,.006),(1.95,.356,.025),dark,.006)
    block("Sheet metal drawer front "+str(row),drawer_f,(.02,yr,.048),(1.85,.316,.053),drawer,.010)
    for x in [.158,.437]:
        block("Drawer handle feet",drawer_f,(x,yr+.031,.100),(.038,.074,.081),under,.006)
    block("Shaped drawer bar",drawer_f,(.298,yr+.031,.145),(.328,.043,.041),bare,.007)
# Keyboard is a physically separate replaceable industrial unit placed inside
# the connected steel keywell. Orthos specify staggered rows and real spacebar.
yaw=.8535
KC=Vector((-.5723,-.9099,-2.7464))
KX=Vector((cos(yaw),0.,-sin(yaw))); KZ=Vector((sin(yaw),0.,cos(yaw)))
def key(x,y,z):return KC+KX*(x*.8423)+KZ*(z*.846)+Vector((0.,y,0.))
Koutline=[(-.650,-.343),(-.606,-.384),(.606,-.384),(.650,-.342),(.650,.360),(.602,.401),(-.592,.401),(-.650,.345)]
def plum(x,z,h):return key(x,h+(.401-z)*.072,z)
prism("Angled industrial keyboard base",plum,Koutline,-.004,.046,under,.008)
prism("Thin pressed keyboard surround",plum,[(-.621,-.338),(.621,-.338),(.621,.338),(-.621,.338)],.035,.056,bare,.006)
prism("Black keywell inside keyboard surround",plum,[(-.597,-.331),(.597,-.331),(.597,.314),(-.597,.314)],.051,.060,dark,.004)

layout=[
    [1,1,1,1,1,1,1,1,1,1,1,1,1,1.45],
    [1.50,1,1,1,1,1,1,1,1,1,1,1,1.35],
    [1.75,1,1,1,1,1,1,1,1,1,1,1,1.42],
    [2.12,1,1,1,1,1,1,1,1,1,1,1.92],
    [1.35,1.10,1.33,5.64,1.33,1.06,1.10,1.22],
]
colors=[key_light,key_light,key_light,key_medium,key_light,key_light,key_medium]
for row,ws in enumerate(layout):
    z=-.255+row*.126
    unit=1.169/sum(ws)
    x=-.5845
    for i,w in enumerate(ws):
        s=w*unit
        width=s-.010
        dep=.100 if row else .087
        height=.064 if row in [0,4] else .057
        ox=x+s*.5
        mat=key_beige if row==4 and i==3 else (key_dark if i in [0,len(ws)-1] else colors[(i+2*row)%len(colors)])
        profiles=[(width*.50,dep*.50,.065),(width*.49,dep*.49,.082),
                  (width*.389,dep*.384,.068+height),(width*.365,dep*.353,.073+height)]
        vs=[]
        for hx,hz,d in profiles:
            vs.extend(plum(a+ox,b+z,d) for a,b in clock_pts(hx,hz,.010,n=3))
        m=len(vs)//len(profiles)
        fs=[tuple(reversed(range(m))),tuple(range(m*3,m*4))]
        for j in range(len(profiles)-1):
            fs.extend((j*m+a,j*m+(a+1)%m,(j+1)*m+(a+1)%m,(j+1)*m+a) for a in range(m))
        mesh("Physical cap r%02d k%02d"%(row+1,i+1),vs,fs,mat)
        x+=s
# Remove geometric labels and leave room for the original live title decal/CRT.
# Context stock mouse controls remain in Godot until the next material pass.
objects=[o for o in bpy.context.scene.objects if o.type=="MESH"]
bpy.context.view_layer.objects.active=objects[0]
for o in bpy.context.view_layer.objects:o.select_set(o.type=="MESH")
bpy.ops.object.convert(target="MESH")
bpy.ops.object.join()
obj=bpy.context.object
obj.name="C2 Production cabinet + keyboard"
# Final evaluated bevel/normal topology and packed object UVs for the later AO
# pass. Do the UV pass after joining, preserving per-face stock materials.
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=math.radians(67.),island_margin=.008)
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.export_scene.gltf(filepath=str(out), export_format="GLB",
    export_apply=True, export_materials="EXPORT",export_cameras=False,export_lights=False)
obj.data.calc_loop_triangles()
print("C2-MODEL",json.dumps({"triangles":len(obj.data.loop_triangles),"vertices":len(obj.data.vertices),"materials":len(obj.data.materials),"parts":len(objects),"crt": [1.33657988,1.18039234],"uv":len(obj.data.uv_layers)}))
