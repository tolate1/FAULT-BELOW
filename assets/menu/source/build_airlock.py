"""Run: blender --background --python assets/menu/source/build_airlock.py"""
from pathlib import Path
import math
import random

import bpy
import numpy as np
from mathutils import Vector

OUT = Path(__file__).resolve().parents[1]
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
rng = random.Random(217)
noise_rng = np.random.default_rng(217)


def grain(size, frequencies):
    result = np.zeros((size, size), dtype=np.float32)
    for count, weight in frequencies:
        grid = noise_rng.random((count, count))
        grid = np.pad(grid, ((0, 1), (0, 1)), mode="wrap")
        axis = np.arange(size) * count / size
        whole = axis.astype(int)
        blend = axis - whole
        blend = blend * blend * (3 - 2 * blend)
        horizontal = grid[:, whole] * (1 - blend) + grid[:, whole + 1] * blend
        result += weight * (horizontal[whole, :] * (1 - blend[:, None])
                            + horizontal[whole + 1, :] * blend[:, None] - 0.5)
    return result


def surface(name, rgb, rough=0.85, metal=0, wear=0, undercoat=None, power=0):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*rgb, 1)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Emission Color"].default_value = (*rgb, 1)
    shader.inputs["Emission Strength"].default_value = power
    if wear:
        size = 512
        flecks = grain(size, [(6, .17), (19, .28), (65, .31), (256, .28)])
        micro = noise_rng.normal(0, .055, (size, size))
        shade = 1 + (flecks + micro) * wear
        color = np.asarray(rgb)[None, None, :] * shade[:, :, None]
        if undercoat:
            chipped = (grain(size, [(8, .38), (31, .49), (128, .20)]) > .09).astype(float)
            chipped *= .77
            color = color * (1 - chipped[..., None]) + np.asarray(undercoat) * shade[..., None] * chipped[..., None]
        image = bpy.data.images.new(name + " • surface", size, size, alpha=False)
        pixels = np.ones((size, size, 4), dtype=np.float32)
        pixels[..., :3] = np.clip(color, 0.0, 1.0)
        image.pixels.foreach_set(pixels.ravel())
        image.pack()
        texture = nodes.new("ShaderNodeTexImage")
        texture.image = image
        material.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])
    return material


wall = surface("Charcoal cement", (.092,.105,.108), wear=1.38)
paint = surface("Faded oxide stripe", (.123,.064,.043), wear=1.7, undercoat=(.081,.105,.110))
concrete = surface("Beige concrete", (.29,.259,.211), wear=1.10)
concrete_dark = surface("Footing", (.079,.084,.085), wear=1.34)
floor_mat = surface("Graphite tiles", (.110,.118,.121), wear=1.35)
seam = surface("Recesses", (.024,.03,.032), wear=.7)
black = surface("Charcoal steel", (.044,.047,.046), .72, .18, 1.2)
frame = surface("Cast steel", (.141,.132,.115), .73, .24, 1.25)
leaf = surface("Door steel", (.174,.170,.156), .75, .17, 1.4)
inset = surface("Pressed plate", (.184,.180,.167), .82, .15, 1.35)
rust = surface("Oxidized kickplate", (.124,.100,.071), .82, .12, 1.4, (.16,.145,.13))
orange = surface("Ochre caution paint", (.37,.223,.060), .78, .08, 1.35, (.17,.116,.067))
tray = surface("Galvanized cable rack", (.141,.169,.174), .75, .2, 1.35)
wire_black = surface("Cable sheath • charcoal", (.037,.042,.043), wear=.55)
wire_rust = surface("Cable sheath • copper", (.185,.084,.034), wear=.85)
wire_gold = surface("Cable sheath • ochre", (.24,.154,.050), wear=.75)
lamp = surface("Cold diffuser", (.42,.67,.73), .38, power=.86)
lamp_rib = surface("Cold diffuser rib", (.31,.53,.58), .42, power=.58)
glass = surface("Amber CRT glass", (.12,.053,.009), .36, wear=.75, power=.25)
amber = surface("Terminal phosphor", (1.0,.38,.033), .38, power=2.25)
keys = surface("Bakelite keys", (.42,.305,.178), .84, wear=1.25)


def finish(obj, material, bevel=0):
    obj.data.materials.append(material)
    if bevel:
        modifier = obj.modifiers.new("Machined edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 1
        normal = obj.modifiers.new("Planar normals", "WEIGHTED_NORMAL")
        normal.keep_sharp = True
    return obj


def box(name, at, size, material, bevel=0, tile=1.5):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    uv = obj.data.uv_layers.active.data
    offset = rng.random()
    for face in obj.data.polygons:
        axes = [i for i in range(3) if i != max(range(3), key=lambda i: abs(face.normal[i]))]
        for index in face.loop_indices:
            vertex = obj.data.vertices[obj.data.loops[index].vertex_index].co
            uv[index].uv = (vertex[axes[0]] / tile + offset, vertex[axes[1]] / tile + offset)
    return finish(obj, material, bevel)


def plate(name, outline, front, depth, material, bevel=0):
    count = len(outline)
    vertices = [(x, y, z) for y in (front, front+depth) for x, z in outline]
    faces = [tuple(range(count)), tuple(reversed(range(count, 2 * count)))]
    for i in range(count):
        j = (i+1) % count
        faces.append((j, i, i+count, j+count))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    uv = mesh.uv_layers.new()
    for face in mesh.polygons:
        for index in face.loop_indices:
            x, _, z = vertices[mesh.loops[index].vertex_index]
            uv.data[index].uv = (x*.64, z*.64)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return finish(obj, material, bevel)


def rectangle(x0, x1, z0, z1):
    return [(x0,z0), (x1,z0), (x1,z1), (x0,z1)]


def path(name, points, radius, material):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = radius
    curve.bevel_resolution = 0
    spline = curve.splines.new("POLY")
    spline.points.add(len(points)-1)
    for point, position in zip(spline.points, points):
        point.co = (*position, 1)
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)
    return obj


def rivet(name, x, y, z, radius=.033):
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=radius, depth=.019,
                                      location=(x,y,z), rotation=(math.pi/2,0,0))
    bpy.context.object.name = name
    finish(bpy.context.object, frame)


def caution(name, x0, x1, z0, z1, y):
    plate(name + " backing", rectangle(x0,x1,z0,z1), y+.005, .006, black)
    stride = .42
    for i in range(math.floor((x0-.4)/stride), math.ceil(x1/stride)):
        left = i*stride
        polygon = [(left,z0),(left+.21,z0),(left+.49,z1),(left+.28,z1)]
        for edge, sign in ((x0, 1), (x1,-1)):
            clipped = []
            for a,b in zip(polygon, polygon[1:]+polygon[:1]):
                keep_a = sign*(a[0]-edge)>=0
                keep_b = sign*(b[0]-edge)>=0
                if keep_a:
                    clipped.append(a)
                if keep_a != keep_b:
                    t = (edge-a[0])/(b[0]-a[0])
                    clipped.append((edge,a[1]+(b[1]-a[1])*t))
            polygon = clipped
        polygon = list(dict.fromkeys((round(x, 6), round(z, 6)) for x, z in polygon))
        if len(polygon)>=3:
            plate(name + " diagonal", polygon, y, .006, orange)


# Camera and room shell establish the composition before detail.
bpy.ops.object.camera_add(location=(0,-11.6,2.25), rotation=(math.pi/2,0,0))
camera = bpy.context.object
camera.name = "MenuCamera"
camera.data.lens = 32.625
camera.data.sensor_fit = "HORIZONTAL"
scene = bpy.context.scene
scene.camera = camera
scene.render.resolution_x = 1280
scene.render.resolution_y = 720
scene.render.resolution_percentage = 100
box("Dark interface wall", (-3.15,.16,2.42), (7.92,.32,4.84), wall, .016, 2.8)
box("Left wall pier",(-6.20,-.13,2.42),(.47,.32,4.84),wall,.025)
box("Left wall oxide band",(-3.17,-.014,.82),(7.98,.024,.52),paint,.008,2.0)
box("Ceiling", (0,-3.85,4.85),(14.6,8.0,.16),floor_mat,0,2.2)
box("Subfloor",(0,-4.0,-.077),(15,8.5,.13),seam)
for column in range(-5,5):
    for row in range(6):
        box("Floor slab",(column*1.52,-.72-row*1.44,-.021),(1.506,1.426,.034),floor_mat,.009,1.6)
for x in (-5.4,-3.05,-.65,1.55,3.8,6.1):
    box("Ceiling expansion joint",(x,-3.7,4.766),(.015,7.4,.007),black)
for x0,x1 in ((.72,1.34),(1.35,2.36),(2.37,5.75),(5.76,6.95)):
    for z0,z1 in ((0,.30),(.31,1.08),(1.09,2.91),(2.92,4.0),(4.01,4.84)):
        material = concrete_dark if z1==.30 else concrete
        box("Cast wall panel",((x0+x1)/2,.035,(z0+z1)/2),(x1-x0,.21,z1-z0),material,.011,1.4)
    for x in (x0+.055,x1-.055):
        for z in (.38,1.15,2.84,3.94,4.67):
            rivet("Panel fastener",x,-.078,z,.019)
box("Projecting pilaster",(1.02,-.16,2.45),(.58,.25,4.88),concrete,.027)
for x0,x1 in ((.72,2.36),(5.76,7.0)):
    box("Oxide service band",((x0+x1)/2,-.083,1.18),(x1-x0,.020,.31),paint,.005)
box("Pilaster stripe",(1.02,-.294,1.18),(.58,.025,.31),paint,.007)
box("Pilaster foot",(1.02,-.297,.14),(.61,.025,.28),concrete_dark,.011)

# Set the vent back into the shadow below the menu.
box("Vent recess",(-2.62,-.087,.251),(5.96,.14,.461),seam,.024)
for band in range(6):
    x = -5.08 + band*.984
    box("Louvre housing",(x,-.166,.252),(.978,.060,.415),black,.015)
    box("Louvre void",(x,-.200,.253),(.910,.016,.334),seam,.005)
    for slat in range(5):
        bar = box("Louvre blade",(x,-.228,.128+slat*.064),(.904,.086,.029),tray,.004)
        bar.rotation_euler.x = .33

# The cast doorway and each pressure leaf have independent silhouettes.
door_start = set(bpy.context.collection.objects)
opening = [(2.64,.04),(5.41,.04),(5.41,3.33),(4.99,3.76),(3.07,3.76),(2.64,3.33)]
exterior = [(2.38,0),(5.68,0),(5.68,3.39),(5.16,3.95),(2.88,3.95),(2.38,3.39)]
plate("Airlock dark pocket", exterior, -.274, .19, black, .018)
for i in range(1,len(opening)):
    j=(i+1)%len(opening)
    plate("Bevelled arch", [exterior[i],exterior[j],opening[j],opening[i]], -.475, .31, frame,.034)
    for factor in (.22,.77):
        x,z = ((exterior[i][axis]*(1-factor)+exterior[j][axis]*factor)*.58
               +(opening[i][axis]*(1-factor)+opening[j][axis]*factor)*.42 for axis in (0,1))
        rivet("Arch bolt",x,-.500,z,.036)

for mirrored in (False,True):
    flip = (lambda x:8.06-x) if mirrored else (lambda x:x)
    leaf_outline = [(2.66,.08),(4.012,.08),(4.012,3.65),(3.16,3.65),(2.66,3.23)]
    outline = [(flip(x),z) for x,z in leaf_outline]
    plate("Pressure leaf", list(reversed(outline)) if mirrored else outline, -.299, .14, leaf, .025)
    for z0,z1 in ((.35,1.42),(2.08,3.47)):
        contours = [(2.82,z0+.20),(3.10,z0),(3.90,z0),(3.90,z1),(3.10,z1),(2.82,z1-.27)]
        corners = [(flip(x),z) for x,z in contours]
        plate("Stamped recess lip",list(reversed(corners)) if mirrored else corners,-.327,.037,black,.023)
        cx = flip(3.43)
        cz = (z0+z1)/2
        corners = [(cx+(x-cx)*.93,cz+(z-cz)*.93) for x,z in corners]
        plate("Pressed inner steel",list(reversed(corners)) if mirrored else corners,-.339,.018,inset,.014)
    x0,x1=sorted((flip(2.67),flip(4.0)))
    caution("Door caution",x0,x1,1.63,1.91,-.355)
    box("Oxidized door base",((x0+x1)/2,-.313,.168),(x1-x0,.036,.16),rust,.009)
box("Sealed centre seam",(4.03,-.33,1.83),(.053,.047,3.52),black,.008)
for i in range(10):
    mark=plate("Threshold caution",[(2.47+i*.308,.01),(2.64+i*.308,.01),
                                 (2.86+i*.308,1.14),(2.69+i*.308,1.14)],
               0,.008,orange)
    mark.rotation_euler.x=-math.pi/2
    mark.location.y=-1.68
    mark.location.z=.004
box("Door override",(5.95,-.23,1.92),(.33,.31,.60),frame,.048)
box("Recessed override button",(5.95,-.401,1.92),(.204,.032,.272),black,.026)
box("Amber override window",(5.95,-.431,1.92),(.125,.032,.167),amber,.017)

door_parts = set(bpy.context.collection.objects) - door_start
door_assembly = bpy.data.objects.new("Airlock assembly", None)
bpy.context.collection.objects.link(door_assembly)
door_assembly.location.x = 2.38
bpy.context.view_layer.update()
for obj in door_parts:
    obj.parent = door_assembly
    obj.matrix_parent_inverse = door_assembly.matrix_world.inverted()
door_assembly.scale = (.947,1,.95)

# CRT terminal glazing, readout, keypad and conduit are actual geometry.
box("Terminal bulkhead bracket",(1.82,-.21,1.93),(.96,.30,1.42),frame,.055)
box("CRT bezel",(1.82,-.408,2.13),(.845,.204,.760),black,.075)
box("CRT glass",(1.81,-.528,2.13),(.681,.050,.596),glass,.048)
box("TerminalGlow",(1.81,-.558,2.13),(.615,.018,.523),glass,.024)
for x,z,width,height in ((1.77,2.365,.52,.008),(1.77,1.899,.52,.008),
                         (1.51,2.132,.008,.466),(2.03,2.132,.008,.466),
                         (1.768,2.173,.009,.372),(1.768,1.982,.29,.012),
                         (1.63,2.055,.009,.144),(1.90,2.055,.009,.144),
                         (1.768,2.129,.28,.009)):
    box("CRT schematic trace",(x,-.574,z),(width,.008,height),amber,.001)
for row in range(9):
    box("CRT diagnostic bar",(2.089,-.577,1.954+row*.046),(.044,.014,.025),amber,.003)
keypad=box("Control shelf",(1.82,-.462,1.55),(.93,.63,.235),frame,.039)
keypad.rotation_euler.x=.25
for row in range(3):
    for column in range(5):
        box("Key cap",(1.51+column*.071,-.701+row*.042,1.666+row*.014),(.052,.031,.023),keys,.004)
box("Confirm key",(2.10,-.674,1.689),(.117,.088,.034),black,.013)
for x in (1.70,1.80):
    path("Terminal conduit",[(x,-.18,.03),(x,-.18,1.36)],.038,black)
for z in (.57,1.41,2.86):
    box("Conduit clamp",(1.75,-.216,z),(.23,.115,.076),frame,.012)
path("Upper terminal conduit",[(1.45,-.17,2.63),(1.45,-.17,4.32)],.039,black)

# Cable ladder bends upward at the right side of the frame.
for i,material in enumerate((wire_black,wire_rust,wire_gold,wire_black)):
    z = 4.38 + i*.079
    path("Continuous overhead cable",[(-7,-.40,z),(-4.4,-.40,z-.045),
        (-1.9,-.40,z-.076),(.56,-.40,z-.068),(2.48,-.40,z-.034),
        (2.79,-.56,z-.005),(3.13,-1.16,z+.023),(3.51,-1.77,z+.035),
        (4.12,-1.91,z+.045),(4.44,-2.16,z+.048),(4.50,-2.96,z+.06)],.044,material)
for z in (4.29,4.69):
    path("Cable tray rails",[(-7,-.475,z),(2.58,-.475,z),(2.98,-.84,z),
        (3.36,-1.72,z+.02),(4.20,-2.01,z+.04),(4.58,-2.78,z+.065)],.055,tray)
for i in range(25):
    x=-7+i*.40
    brace=box("Open ladder rung",(x,-.537,4.49),(.046,.060,.425),tray,.004)
    brace.rotation_euler.y=.20
for x, y in ((-5.31,-.40),(-2.62,-.40),(.08,-.40),(2.62,-.40),(3.33,-1.52),(4.16,-1.99)):
    box("Heavy tray saddle",(x,y-.185,4.49),(.135,.138,.58),tray,.015)
    box("Ceiling hanger",(x,y,4.76),(.105,.156,.38),black,.011)
for x,y in ((3.13,-1.23),(3.49,-1.73),(3.83,-1.86),(4.16,-1.99)):
    box("Bent tray faceplate",(x,y-.15,4.64),(.33,.31,.20),tray,.016)
    rivet("Faceplate fastener",x-.10,y-.315,4.65,.018)
    rivet("Faceplate fastener",x+.10,y-.315,4.65,.018)
for x in (-.84,.84):
    box("Luminaire suspension",(x,-2.93,4.75),(.077,.086,.31),black,.009)
box("Cold fixture housing",(0,-2.93,4.63),(1.89,.72,.19),black,.030)
box("Cold fixture lens",(0,-2.93,4.509),(1.76,.626,.071),lamp,.018)
for i in range(25):
    box("Diffuser rib",(-.841+i*.070,-2.93,4.467),(.014,.593,.018),lamp_rib,.004)


def preview_spot(name, color, energy, position, target, spread):
    data = bpy.data.lights.new(name, "SPOT")
    data.color = color
    data.energy = energy
    data.spot_size = math.radians(spread)
    data.spot_blend = .72
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.location = position
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat("-Z","Y").to_euler()
    return obj


preview_spot("Cold practical",(.66,.83,.96),1550,(0,-2.92,4.40),(.0,0,1.32),96)
preview_spot("Door bounce",(1,.76,.53),750,(4.36,-4.5,3.7),(4.0,0,1.7),74)
preview_spot("Terminal spill",(1,.42,.09),75,(1.82,-.9,2.0),(1.8,-.25,1.7),95)
scene.world.color = (.14,.14,.14)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"source"/"airlock.blend"))
bpy.ops.export_scene.gltf(filepath=str(OUT/"airlock.glb"), export_format="GLB",
                          export_apply=True, export_cameras=True, export_lights=False)
