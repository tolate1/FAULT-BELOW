"""Blender 4.3 background export from Sorting07-Populated-Editable.blend."""
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

output = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
prefixes = (
    "Pressed roller conveyor stringer",
    "Conveyor steel legs",
    "Low side roller",
    "Exposed rounded end roller",
    "Dark lower return belt slot",
    "Drive cover face plate",
    "Drive local control stand",
)
start, stop = -5.0, 0.9
center_x, center_y = 3.195, (start + stop) * 0.5
copies = []
for source in list(bpy.context.scene.objects):
    if source.type != "MESH" or not source.name.startswith(prefixes):
        continue
    transform = source.matrix_world.copy()
    vertices = [transform @ Vector(point) for point in source.bound_box]
    if max(point.y for point in vertices) < start or min(point.y for point in vertices) > stop:
        continue
    mesh = source.data.copy()
    mesh.transform(transform)
    edit = bmesh.new()
    edit.from_mesh(mesh)
    for y, low, high in ((start, True, False), (stop, False, True)):
        bmesh.ops.bisect_plane(
            edit, geom=list(edit.verts) + list(edit.edges) + list(edit.faces),
            dist=0.00001, plane_co=(0, y, 0), plane_no=(0, 1, 0),
            clear_inner=low, clear_outer=high,
        )
    bmesh.ops.translate(edit, verts=list(edit.verts), vec=(-center_x, -center_y, 0))
    edit.to_mesh(mesh)
    edit.free()
    obj = bpy.data.objects.new(source.name + " / route section", mesh)
    bpy.context.collection.objects.link(obj)
    copies.append(obj)
bpy.ops.object.select_all(action="DESELECT")
for obj in copies:
    obj.select_set(True)
assert len(copies) >= 10
bpy.ops.export_scene.gltf(
    filepath=str(output), export_format="GLB", use_selection=True,
    export_animations=False, export_yup=True,
)
