"""Blender authoring and Godot clip export for the Art G mammoth."""
from math import radians
from pathlib import Path

import bpy
from mathutils import Vector, Matrix

ROOT = Path(__file__).resolve().parents[4]
ART = ROOT / "assets/models/enemies/art_g"
FPS = 30
# Frame, torso rise about the hips, neck pitch, front leg tuck, tail.
POSES = [(0,0,0,0,0), (5,-3,-6,0,8), (12,17,9,-20,-10),
         (20,49,12,-35,-37), (23,51,6,-28,-42), (26,39,-4,-12,-30),
         (29,12,-7,-3,-14), (30,0,-9,0,-5), (32,-4,-12,4,9),
         (35,1,3,-1,3), (39,0,0,0,0)]


def bake(scene, parts):
    body = parts["Body"]
    legs = [parts["LegFL"], parts["LegFR"]]
    for part in [parts["Head"], parts["Tail"], *legs]:
        part.parent = body
    hip = parts["LegBL"].location.copy()
    hip.x = 0
    for f, rise, neck, tuck, tail in POSES:
        body.location = hip - Matrix.Rotation(radians(rise), 3, "X") @ hip
        body.keyframe_insert("location", frame=f)
        for obj, angle in zip([body, parts["Head"], parts["Tail"], *legs],
                              [rise, neck, tail, tuck, tuck * 0.82]):
            obj.rotation_mode = "XYZ"
            obj.rotation_euler.x = radians(angle)
            obj.keyframe_insert("rotation_euler", frame=f)
    scene.timeline_markers.new("Rear", frame=23)
    scene.timeline_markers.new("Stomp", frame=30)
    tracks = {}
    for frame in range(scene.frame_end+1):
        scene.frame_set(frame)
        for key, path in [("Body","Rig"), ("Head","Rig/Head"), ("Tail","Rig/Tail"),
                          ("LegFL","LegFL"), ("LegFR","LegFR")]:
            obj = parts[key]
            matrix = obj.matrix_local if key in ("Head","Tail") else obj.matrix_world
            q = matrix.to_quaternion()
            p = matrix.translation
            tracks.setdefault((path,"rotation_3d"), []).extend((frame/FPS,1,q.x,q.z,-q.y,q.w))
            if key not in ("Head","Tail"):
                tracks.setdefault((path,"position_3d"), []).extend((frame/FPS,1,p.x,p.z,-p.y))
    lines = ['[gd_resource type="Animation" format=3]', '', '[resource]',
             'resource_name = "stomp"', 'length = 1.3']
    for i, ((path, kind), values) in enumerate(tracks.items()):
        data = ", ".join(f"{v:.7g}" for v in values)
        lines.extend([f'tracks/{i}/type = "{kind}"', f'tracks/{i}/path = NodePath("{path}")',
                      f'tracks/{i}/interp = 1', f'tracks/{i}/loop_wrap = false',
                      f'tracks/{i}/keys = PackedFloat32Array({data})'])
    (ART/"ravager_stomp.tres").write_text("\n".join(lines)+"\n",encoding="utf-8")
    print("Stomp tracks:",len(tracks),"samples:",scene.frame_end+1)


def main():
    window = bpy.context.window
    original = window.scene
    scene = bpy.data.scenes.new("Ravager stomp")
    try:
        window.scene = scene
        bpy.ops.import_scene.gltf(filepath=str(ART / 'ravager.glb'))
        scene.render.fps = FPS
        scene.frame_start, scene.frame_end = 0, POSES[-1][0]
        parts = {o.name.split(".")[0]:o for o in scene.objects}
        bake(scene, parts)
        for f in (0,23,30,39):
            scene.frame_set(f)
            print(f, "front/rear toe heights", [round(min((o.matrix_world @ Vector(v)).z for v in o.bound_box),3)
                  for o in (parts["LegFL"],parts["LegBL"])])
        scene.frame_set(23)
        bpy.data.libraries.write(str(Path(__file__).with_name("stomp.blend")), {scene},
                                 fake_user=True, compress=True)
    finally:
        window.scene = original
        owned = list(scene.objects)
        meshes = {o.data for o in owned if o.type == 'MESH'}
        mats = {m for mesh in meshes for m in mesh.materials if m}
        actions = {o.animation_data.action for o in owned if o.animation_data and o.animation_data.action}
        for o in owned:
            bpy.data.objects.remove(o, do_unlink=True)
        for mesh in meshes:
            if not mesh.users: bpy.data.meshes.remove(mesh)
        for m in mats:
            if not m.users: bpy.data.materials.remove(m)
        for a in actions:
            if not a.users: bpy.data.actions.remove(a)
        bpy.data.scenes.remove(scene)


if __name__ == '__main__':
    main()
