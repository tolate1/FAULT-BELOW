import math
import bpy as bpy
from mathutils import Vector
import bmesh

def activate(obj):
 bpy.ops.object.select_all(action='DESELECT')
 obj.select_set(True)
 bpy.context.view_layer.objects.active=obj

def mat(name,rgb,photo=None,r=.89,metal=0.0):
 m=bpy.data.materials.new(name);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=(*rgb,1);p.inputs['Roughness'].default_value=r;p.inputs['Metallic'].default_value=metal
 p.inputs['Specular IOR Level'].default_value=.04
 m.diffuse_color=(*rgb,1)
 if photo:
  t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(photo),check_existing=True);t.image.pack()
  m.node_tree.links.new(t.outputs['Color'],p.inputs['Base Color'])
 return m

def recalc(mesh):
 bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free();mesh.update()

def bevel(obj,r,n=2):
 activate(obj)
 b=obj.modifiers.new('Break sharp edges','BEVEL');b.width=r;b.segments=n;b.affect='EDGES';b.limit_method='ANGLE';b.harden_normals=True
 bpy.ops.object.modifier_apply(modifier=b.name)
 try:
  b=obj.modifiers.new('Broad panels stay plane','WEIGHTED_NORMAL');b.keep_sharp=True;b.weight=50
  bpy.ops.object.modifier_apply(modifier=b.name)
 except RuntimeError: pass
 return obj

def uv(obj,scale):
 m=obj.data;uv=m.uv_layers.active or m.uv_layers.new(name='Texture')
 for f in m.polygons:
  for li in f.loop_indices:
   x,y,z=m.vertices[m.loops[li].vertex_index].co
   if abs(f.normal.y)>.35: u,v=x/scale[0],z/scale[1]
   elif abs(f.normal.x)>abs(f.normal.z): u,v=-y/max(scale[2],.01),z/scale[1]
   else: u,v=x/scale[0],-y/max(scale[2],.01)
   uv.data[li].uv=(u+.5,v+.5)
 return obj

def prism(name,rings,m=None):
 # Rings: planar XY art converted to Blender X/-Y/Z; exported Godot +Z.
 n=len(rings[0][0]);verts=[(x,-d,z) for shape,d in rings for x,z in shape]
 faces=[tuple(reversed(range(n)))]
 for i in range(len(rings)-1):
  faces.extend((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for j in range(n))
 faces.append(tuple(range((len(rings)-1)*n,len(rings)*n)))
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.validate();recalc(mesh)
 obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj)
 if m:obj.data.materials.append(m)
 return obj

def cut(obj,cutter):
 activate(obj)
 b=obj.modifiers.new('Machined clearance','BOOLEAN');b.operation='DIFFERENCE';b.solver='EXACT';b.object=cutter
 bpy.ops.object.modifier_apply(modifier=b.name)
 bpy.data.objects.remove(cutter,do_unlink=True)
 recalc(obj.data)
 return obj

def box(name,pos,size,m=None):
 bpy.ops.mesh.primitive_cube_add(size=1,location=pos)
 o=bpy.context.object;o.name=name;o.dimensions=size
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if m:o.data.materials.append(m)
 return o

def cylinder(name,loc,r,dep,m,vertices=16):
 bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=r,depth=dep,location=loc,rotation=(math.pi/2,0,0))
 o=bpy.context.object;o.name=name;o.data.materials.append(m)
 # Use object-space cut and globally planar bevels after forgetting simple rotation.
 bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
 return o
