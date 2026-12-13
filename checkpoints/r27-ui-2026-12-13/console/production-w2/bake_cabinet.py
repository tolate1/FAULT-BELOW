"""Bake cabinet contact AO, true folded-edge surface normals and local wear.
Input is the audited UV'd cabinet GLB, not a reference photograph.
Blender 4.3: --python bake_cabinet.py -- cabinet.glb output.glb
"""
import bpy
import math
import sys
import json
from pathlib import Path
from mathutils import Vector
a=sys.argv[sys.argv.index("--")+1:]
assert len(a)==2
src,out=map(Path,a)
assert src.resolve()!=out.resolve()
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(src))
mesh=[o for o in bpy.context.scene.objects if o.type=="MESH"]
assert len(mesh)==1 and len(mesh[0].data.uv_layers)==1
obj=mesh[0]
bpy.ops.object.select_all(action="DESELECT");obj.select_set(True);bpy.context.view_layer.objects.active=obj
if obj.parent is not None:
    m=obj.matrix_world.copy();obj.parent=None;obj.matrix_world=m
scene=bpy.context.scene
scene.render.engine="CYCLES"
scene.cycles.samples=22
scene.cycles.device="CPU"
scene.render.bake.margin=5
scene.render.bake.use_clear=True
scene.world.light_settings.distance=.13
scene.world.light_settings.ao_factor=1.
materials=list(obj.data.materials)
assert len(materials)>=12
def bake_target(name, size, data=False):
    image=bpy.data.images.new(name,size,size,alpha=False)
    if data:image.colorspace_settings.name="Non-Color"
    for mat in materials:
        n=mat.node_tree.nodes.new('ShaderNodeTexImage');n.image=image
        n.label="Bake target "+name
        for other in mat.node_tree.nodes:other.select=False
        n.select=True;mat.node_tree.nodes.active=n
    return image
def save(image,suffix):
    image.filepath_raw=str(out.with_suffix(suffix))
    image.file_format='PNG'
    image.save();image.pack()
# The true model cast self-/contact shade. No light image or C2 render is used.
ao=bake_target("C2 exact cabinet ambient occlusion",1024,True)
bpy.ops.object.bake(type="AO")
save(ao,".ao.png")
group=bpy.data.node_groups.new("glTF Material Output","ShaderNodeTree")
group.interface.new_socket("Occlusion",in_out="INPUT",socket_type="NodeSocketFloat")
group.nodes.new("NodeGroupInput");group.nodes.new("NodeGroupOutput")

def channels(mat):
    nc=mat.node_tree.nodes
    return nc,mat.node_tree.links,nc.get("Principled BSDF"),nc.get("Material Output")
def val(nodes,number):
    n=nodes.new("ShaderNodeValue");n.outputs[0].default_value=number;return n.outputs[0]
def mathnode(nt,c,op,a,b):
    v=nt.new("ShaderNodeMath");v.operation=op
    for i,x in enumerate((a,b)):
        if hasattr(x,"bl_idname"):c.new(x,v.inputs[i])
        else:v.inputs[i].default_value=x
    return v.outputs[0]
def xy(x,y,z):
    return Vector((x,-z,y))
C=Vector((-1.1182352,-.1049485,-3.3))
X=Vector((.57857224,-.03398485,-.81492282))
Y=Vector((-.20278399,.96176575,-.18407959))
Z=Vector((.79002077,.27175664,.54955938))
def front(x,y,z):
    return xy(*(C+X*x+Y*y+Z*z))
def at(xt,yt,zt):
    return xy(xt,yt,zt)
def local_distance_mask(n,c,geo,anchors):
    out=val(n,0.)
    for where,radius,gain in anchors:
        dist=n.new("ShaderNodeVectorMath");dist.operation="DISTANCE";c.new(geo,dist.inputs[0]);dist.inputs[1].default_value=where
        v=mathnode(n,c,"DIVIDE",dist.outputs["Value"],radius)
        v=mathnode(n,c,"SUBTRACT",1.,v)
        v=mathnode(n,c,"MAXIMUM",0.,v)
        v=mathnode(n,c,"MULTIPLY",v,gain)
        out=mathnode(n,c,"MAXIMUM",out,v)
    return out
# Changes are per material and per physical contact, not a cloud across all
# planes. The key caps retain their original four stock pigments.
for m in materials:
    nodes,links,bs,output=channels(m)
    name=m.name.lower()
    anchors=[]
    tint=(.11,.095,.073,1.)
    if "keywell" in name:
        anchors += [(at(-.63,-.92,-2.31),.35,.61),(at(.18,-.89,-3.72),.26,.41)]
        tint=(.155,.109,.074,1.)
    if "grey" in name or "greige" in name or "oxide green" in name or "folded olive" in name:
        anchors += [(front(-.997,.46,.085),.115,.50),(front(-.978,-.49,.082),.14,.48),
                    (front(.859,.114,.101),.211,.44),(front(1.03,-.21,.101),.192,.38),
                    (front(-.68,-.68,.112),.23,.31),(front(.575,.878,.075),.32,.19)]
        tint=(.125,.103,.071,1.)
    if "bent lip" in name:
        anchors += [(at(-.655,-.95,-2.245),.16,.41),(at(.18,-.924,-2.75),.19,.25)]
        tint=(.156,.128,.097,1.)
    rgb=bs.inputs["Base Color"].default_value
    tint_node=nodes.new("ShaderNodeRGB");tint_node.outputs[0].default_value=rgb
    result=tint_node.outputs[0]
    if anchors:
        geo=nodes.new("ShaderNodeNewGeometry").outputs["Position"]
        mask=local_distance_mask(nodes,links,geo,anchors)
        grain=nodes.new("ShaderNodeTexNoise");grain.inputs["Scale"].default_value=39.
        grain.inputs["Detail"].default_value=1.8;grain.inputs["Roughness"].default_value=.68
        links.new(geo,grain.inputs["Vector"])
        fine=mathnode(nodes,links,"MULTIPLY",grain.outputs["Fac"],.68)
        fine=mathnode(nodes,links,"ADD",fine,.15)
        mask=mathnode(nodes,links,"MULTIPLY",mask,fine)
        mix=nodes.new("ShaderNodeMixRGB");links.new(mask,mix.inputs[0]);links.new(result,mix.inputs[1]);mix.inputs[2].default_value=tint
        result=mix.outputs[0]
    e=nodes.new("ShaderNodeEmission");links.new(result,e.inputs["Color"])
    links.new(e.outputs[0],output.inputs["Surface"])
albedo=bake_target("C2 contact-wear palette",1024,False)
bpy.ops.object.bake(type="EMIT")
save(albedo,".base.png")
for m in materials:
    nodes,links,bs,output=channels(m)
    links.new(bs.outputs["BSDF"],output.inputs["Surface"])
    u=nodes.new("ShaderNodeTexImage");u.image=ao;u.name="Physical contact AO"
    g=nodes.new("ShaderNodeGroup");g.node_tree=group;links.new(u.outputs["Color"],g.inputs["Occlusion"])
    t=nodes.new("ShaderNodeTexImage");t.image=albedo;t.name="Localized operator wear"
    links.new(t.outputs["Color"],bs.inputs["Base Color"])
# Actual asset normals are the weighted LP mesh normals from the authored
# bevels; no fabricated normal-map pattern is part of this bake.
bpy.ops.export_scene.gltf(filepath=str(out), export_format="GLB",export_apply=True,export_materials="EXPORT",export_cameras=False,export_lights=False)
print("C2 atlas", json.dumps({"src":src.name,"out":out.name,"maps":["occlusion","baseColor"],"size":1024,"materials":len(materials)}))
