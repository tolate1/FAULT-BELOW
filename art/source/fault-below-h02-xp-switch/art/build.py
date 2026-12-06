"""H02 XP replacement. Front dimensions from the owner reference, no screen textures."""
from pathlib import Path
import math,sys, bpy as b
D=Path(__file__).resolve().parent
sys.path.insert(0,str(D))
from primitives import *
b.ops.wm.read_factory_settings(use_empty=True)
def material(key,r=.84):
 return mat(key,(.12,.12,.12),D/'maps'/f'{key}.png',r=r)
green=material('emerald_cap',.82); rim=material('emerald_rim',.86)
gutter=material('emerald_gutter'); lens=material('smoked_glass',.78)
rubber=mat('Black molding',(.010,.015,.011),r=.98)
lit=mat('Green louver lamp',(.004,.052,.013),r=.91)
line=mat('Focus line',(.65,.75,.70),r=.96)
def cross(l,w,r=.0045):
 q=[(-w,l),(w,l),(w,w),(l,w),(l,-w),(w,-w),(w,-l),(-w,-l),(-w,-w),(-l,-w),(-l,w),(-w,w)]
 out=[]
 for i,p in enumerate(q):
  pn=q[i-1]; nx=q[(i+1)%12]
  a=math.dist(p,pn); c=math.dist(p,nx)
  v1=tuple(p[k]+(pn[k]-p[k])*r/a for k in (0,1))
  v2=tuple(p[k]+(nx[k]-p[k])*r/c for k in (0,1))
  for j in range(5):
   t=j/4;out.append(tuple((1-t)**2*v1[k]+2*t*(1-t)*p[k]+t*t*v2[k] for k in (0,1)))
 return out
def rect(x,y,r=.0015):
 return [(-x+r,y),(x-r,y),(x,y-r),(x,-y+r),(x-r,-y),(-x+r,-y),(-x,-y+r),(-x,y-r)]
def skin(obj): return uv(obj,(.248,.248,.082))
def add(name,v,f,m):
 mesh=b.data.meshes.new(name);mesh.from_pydata(v,[],f);mesh.validate();recalc(mesh)
 o=b.data.objects.new(name,mesh);b.context.collection.objects.link(o);o.data.materials.append(m)
 return skin(o)
C=cross
base=skin(prism('Black cross-shaped mounting gasket',[(C(.119,.053,.008),-.008),(C(.125,.057,.009),-.002),(C(.125,.057,.009),.012),(C(.121,.053,.009),.022)],rubber))
cap=b.data.objects.new('PressCap',None);b.context.collection.objects.link(cap)
cap['travel_m']=.006
# Rolled outside wall, molded shoulder, and two-step channel, continuously joined.
profiles=[(.114,.049,.008,.016),(.119,.054,.009,.027),(.119,.054,.009,.043),
 (.118,.053,.009,.049),(.115,.050,.008,.054),(.110,.045,.006,.056),
 (.103,.038,.0045,.056),(.100,.035,.004,.053),(.098,.033,.004,.0505),
 (.087,.022,.003,.0505),(.084,.019,.003,.0512),(.081,.016,.003,.0525)]
# Center horizontal display crosses the inner molding just like in the reference.
face=prism('Molded emerald shell',[(C(l,w,r),d) for l,w,r,d in profiles],green)
for m in [rim,gutter]:face.data.materials.append(m)
for poly in face.data.polygons:
 zs=[-face.data.vertices[i].co.y for i in poly.vertices]
 d=sum(zs)/len(zs)
 if len(zs)==4:
  poly.material_index=2 if .05045<=min(zs) and .05125>=max(zs) else (1 if d<.049 or .053<=d<.0559 else 0)
 for_vert=poly.vertices
 poly.use_smooth=len(for_vert)==4 and min(zs)<.054 and max(zs)-min(zs)>.001
cut(face,prism('Well cutter',[(rect(.083,.022),.041),(rect(.090,.028),.061)]))
skin(face);face.parent=cap
glass=skin(prism('ReadoutLens',[(rect(.084,.022),.042),(rect(.084,.022),.0455)],lens));glass.parent=cap
# Focus line: hairline just outside rolled lip, never the main illumination.
def loop(name,a,da,z,matl):
 n=len(a)
 v=[(x,-z,y) for x,y in a+da]
 return add(name,v,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],matl)
outline=loop('FocusHairline',C(.1194,.0544,.009),C(.1183,.0533,.009),.0496,line)
outline.parent=cap
# Place curved-route louvers using related contours: thin diagonal gaps read
# at grazing angles. Start low on the left, filling in 16 groups clockwise.
outer=C(.097,.032,.004); inner=C(.0875,.0225,.0035)
# Walk every matched pair of corresponding contour edges at the same fraction.
# Concave turns cannot drift or cross as they did with independent arc sampling.
pieces=[]
def mix(a,b,f):
 return tuple(a[i]*(1-f)+b[i]*f for i in (0,1))
for i in list(range(45,60))+list(range(45)):
 j=(i+1)%len(outer)
 if i%5!=4:
  if i%5==0:
   pts=[outer[i],outer[(i+4)%60],inner[(i+4)%60],inner[i]]
   if not any(abs(x)<.085 and abs(y)<.0234 for x,y in pts):pieces.append(pts)
  continue
 length=math.dist(outer[i],outer[j])
 count=max(2,round(length/.010))
 for k in range(count):
  f0=(k+.07)/count;f1=(k+.91)/count
  pts=[mix(outer[i],outer[j],f0),mix(outer[i],outer[j],f1),
       mix(inner[i],inner[j],min(f1+.19/count,.997)),mix(inner[i],inner[j],f0+.19/count)]
  if any(abs(x)<.086 and abs(y)<.0241 for x,y in pts):continue
  pieces.append(pts)
for g in range(16):
 v=[];f=[]
 for pts in pieces[g*len(pieces)//16:(g+1)*len(pieces)//16]:
  f.append(tuple(range(len(v),len(v)+4)));v.extend((x,-.051,y) for x,y in pts)
 if f:
  el=add('Progress%02d'%g,v,f,lit);el.parent=cap
# Compress the build into a shallow industrial insert without thinning the front silhouette.
for obj in b.data.objects:
 if obj.type!='MESH':continue
 for vert in obj.data.vertices:vert.co.y*=.64
 obj.data.update()
# Softer transition on the rounded outer lip; leave controls sharply planar.
for poly in face.data.polygons:
 depths=[-face.data.vertices[i].co.y for i in poly.vertices]
 poly.use_smooth=len(depths)==4 and max(depths)-min(depths)>.0004
b.ops.wm.save_as_mainfile(filepath=str(D/'H02-Jade-Cross.blend'))
b.ops.export_scene.gltf(filepath=str(D/'H02-Jade-Cross.glb'),export_format='GLB',export_yup=True,export_extras=True)
