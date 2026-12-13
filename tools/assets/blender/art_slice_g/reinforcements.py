"""Bake two actions on the existing Art G rig and a local airborne pivot."""
from math import radians
from pathlib import Path
import bpy

ART = Path(__file__).resolve().parents[4] / "assets/models/enemies/art_g"
FPS = 30
# Frame, body drop, pitch, neck pitch, neck yaw, tail flick.
CALL = [(0,0,0,0,0,0), (7,-.12,-4,-17,-6,12), (11,-.14,-5,-19,-8,14),
        (16,.04,5,29,7,-38), (19,.06,6,34,11,-45), (23,.03,4,27,-10,-28),
        (27,0,2,22,5,-12), (32,-.035,-1,6,0,7), (36,0,0,0,0,0)]
# One forward roll around the soldier's centre, with a small landing recoil.
ROLL = [(0,0,0), (3,-18,8), (9,-124,18), (16,-255,-12),
        (22,-350,-6), (25,-368,1), (27,-360,0)]


def clip(scene, name, tracks, end):
    data = [[] for _ in tracks]
    for frame in range(end+1):
        scene.frame_set(frame)
        for values, (obj, path, kind) in zip(data, tracks):
            values.extend([frame/FPS, 1])
            if kind == "rotation_3d":
                q = obj.matrix_local.to_quaternion()
                values.extend([q.x, q.z, -q.y, q.w])
            else:
                p = obj.matrix_local.translation
                values.extend([p.x, p.z, -p.y])
    lines = ['[gd_resource type="Animation" format=3]', '', '[resource]',
             f'resource_name = "{name}"', f'length = {end/FPS}']
    for i, ((obj, path, kind), values) in enumerate(zip(tracks, data)):
        keys = ", ".join(f"{value:.7g}" for value in values)
        lines.extend([f'tracks/{i}/type = "{kind}"', f'tracks/{i}/path = NodePath("{path}")',
                      f'tracks/{i}/loop_wrap = false', f'tracks/{i}/keys = PackedFloat32Array({keys})'])
    (ART / (name+".tres")).write_text("\n".join(lines)+"\n", encoding="utf-8")
    print(name, len(tracks), "tracks", end+1, "samples")


def main():
    window = bpy.context.window
    original = window.scene
    scene = bpy.data.scenes.new("BWAR_RavagerCall")
    try:
        window.scene = scene
        bpy.ops.import_scene.gltf(filepath=str(ART/"ravager.glb"))
        scene.render.fps = FPS
        scene.frame_start, scene.frame_end = 0, CALL[-1][0]
        body, head, tail = [next(o for o in scene.objects if o.name.split(".")[0] == k)
                            for k in ("Body", "Head", "Tail")]
        head.parent = tail.parent = body
        for f, drop, pitch, neck, yaw, flick in CALL:
            body.location.z = drop
            body.keyframe_insert("location", frame=f)
            for obj, x, z in [(body,pitch,0), (head,neck,yaw), (tail,flick,-yaw)]:
                obj.rotation_mode = "XYZ"
                obj.rotation_euler = (radians(x), 0, radians(z))
                obj.keyframe_insert("rotation_euler", frame=f)
        scene.timeline_markers.new("Release", frame=16)
        clip(scene, "ravager_call", [(body,"Rig","position_3d"), (body,"Rig","rotation_3d"),
                                    (head,"Rig/Head","rotation_3d"), (tail,"Rig/Tail","rotation_3d")], 36)
        pivot = bpy.data.objects.new("EliteFlight", None)
        scene.collection.objects.link(pivot)
        pivot.location = (1.5, 0, 2)
        for f, pitch, bank in ROLL:
            pivot.rotation_euler = (radians(pitch), radians(bank), 0)
            pivot.keyframe_insert("rotation_euler", frame=f)
        clip(scene, "elite_flight", [(pivot,".","rotation_3d")], 27)
        scene.frame_set(16)
        print("Release", head.matrix_world.translation[:], len(scene.objects))
        bpy.data.libraries.write(str(Path(__file__).with_suffix(".blend")), {scene},
                                 fake_user=True, compress=True)
    finally:
        window.scene = original
        owned = list(scene.objects)
        meshes = {o.data for o in owned if o.type == "MESH"}
        mats = {m for mesh in meshes for m in mesh.materials if m}
        actions = {o.animation_data.action for o in owned if o.animation_data and o.animation_data.action}
        for o in owned:
            bpy.data.objects.remove(o, do_unlink=True)
        for mesh in meshes:
            if not mesh.users: bpy.data.meshes.remove(mesh)
        for item in mats | actions:
            if not item.users:
                (bpy.data.actions if isinstance(item, bpy.types.Action) else bpy.data.materials).remove(item)
        bpy.data.scenes.remove(scene)


if __name__ == "__main__":
    main()
