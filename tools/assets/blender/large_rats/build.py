"""Run in a separate Blender background process with --factory-startup."""
import bpy
import bmesh
from pathlib import Path

here = Path(__file__).resolve().parent
art = here.parents[3] / "assets/models/enemies/art_g"
assert bpy.app.background and not bpy.data.filepath
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(art / "rats.glb"))
body = next(o for o in bpy.context.selected_objects if o.data.name.startswith("Body"))
body.name = "Body"
mesh = body.data
attr = mesh.color_attributes.active_color
print(attr.domain, attr.data_type)
bm = bmesh.new()
bm.from_mesh(mesh)
domain = bm.verts if attr.domain == "POINT" else bm.loops
layer = (domain.layers.float_color if attr.data_type == "FLOAT_COLOR" else domain.layers.color)[attr.name]
steel = (.042, .092, .163, 1)
brass = (.94, .48, .09, 1)
edge = (.28, .44, .58, 1)
lining = (.018, .022, .034, 1)
plates = []

# Each overlapping plate is a closed arch with a raised brass trailing rim.
def plate(y, width, top, length):
    rings = []
    for dy, scale, dz in [(0, 1, 0), (.011, 1, 0), (length, .84, -.024)]:
        section = [(-1, -.121), (-.94, -.046), (-.58, -.012),
                   (0, .004), (.58, -.012), (.94, -.046), (1, -.121)]
        section += [(x*.88, z-.012) for x, z in reversed(section)]
        rings.append([bm.verts.new((width*x*scale, y+dy, top+z+dz)) for x,z in section])

    def face(vertices, color):
        f = bm.faces.new(vertices)
        plates.append(f)
        for loop in f.loops:
            (loop.vert if attr.domain == "POINT" else loop)[layer] = color

    for k in range(2):
        a,b = rings[k:k+2]
        for i in range(14):
            j = (i+1)%14
            color = lining if i >= 6 else brass if k == 0 else edge if i in (1,4) else steel
            face([a[i],a[j],b[j],b[i]], color)
    for ring in (rings[0],rings[-1]):
        for i in range(6):
            face([ring[i],ring[i+1],ring[-2-i],ring[-1-i]], brass if ring is rings[0] else lining)

plate(-.213,.097,.251,.096)
plate(-.137,.111,.277,.099)
plate(-.059,.115,.286,.108)
plate(.026,.107,.268,.071)
bmesh.ops.recalc_face_normals(bm, faces=plates)
bm.to_mesh(mesh)
bm.free()
mesh.update()
print([(o.name, len(o.data.vertices)) for o in bpy.context.selected_objects])
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(here / "model.blend"), compress=True)
props = bpy.ops.export_scene.gltf.get_rna_type().properties
assert 'ACTIVE' in props['export_vertex_color'].enum_items.keys()
bpy.ops.export_scene.gltf(filepath=str(art / "large_rats.glb"), export_format="GLB",
                          export_yup=True, export_animations=False, export_vertex_color="ACTIVE",
                          export_active_vertex_color_when_no_material=True)
