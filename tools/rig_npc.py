# Rigs a T-pose townsfolk model (Tripo export) with a Mixamo-named armature and
# automatic weights, guessing the joints from the mesh's shape. Run headless:
#   blender --background --python tools/rig_npc.py -- <in.glb> <out.glb>
# Good enough for idle/walk keyframes on background NPCs, not for close-ups.
import bpy, sys
from statistics import median
from mathutils import Vector

src, dst = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.data.objects if o.type == 'MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
mesh = bpy.context.view_layer.objects.active
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def turn(deg):
    mesh.rotation_mode = 'XYZ'   # the glTF importer leaves objects in quaternion mode
    mesh.rotation_euler = (0, 0, deg * 3.14159265 / 180)
    bpy.ops.object.transform_apply(rotation=True)


# Tripo exports don't all face the same way: turn the model so the T-pose arms
# run along X, then so the toes (the bottom slice's longer side) point -Y.
vs = [v.co for v in mesh.data.vertices]
if max(v.y for v in vs) - min(v.y for v in vs) > max(v.x for v in vs) - min(v.x for v in vs):
    turn(90)
    vs = [v.co for v in mesh.data.vertices]
zmin = min(v.z for v in vs); H = max(v.z for v in vs) - zmin
feet = [v.y for v in vs if v.z < zmin + 0.04 * H]
if max(feet) - median(feet) > median(feet) - min(feet):
    turn(180)

# Feet on the ground at the origin, body centred, so scenes need no offset.
vs = [v.co for v in mesh.data.vertices]
mesh.location = (-median(v.x for v in vs), -median(v.y for v in vs), -min(v.z for v in vs))
bpy.ops.object.transform_apply(location=True)

vs = [v.co for v in mesh.data.vertices]
zmin = min(v.z for v in vs); zmax = max(v.z for v in vs); H = zmax - zmin
cx = median(v.x for v in vs); cy = median(v.y for v in vs)
reach = max(abs(v.x - cx) for v in vs)                      # hand tip (T-pose arms along X)
arm_z = median(v.z for v in vs if abs(v.x - cx) > 0.7 * reach)
hips_z = zmin + 0.72 * (arm_z - zmin)   # Tripo townsfolk: big heads, arms at ~0.6 H
torso = median(abs(v.x - cx) for v in vs if hips_z < v.z < arm_z - 0.05 * H)
leg_x = median(abs(v.x - cx) for v in vs if v.z < zmin + 0.15 * H)
knee_z = zmin + 0.5 * (hips_z - zmin)
neck_z = arm_z + 0.04 * H


def P(x, z):
    return Vector((cx + x, cy, z))


BONES = [
    ("Hips", P(0, hips_z), P(0, hips_z + 0.25 * (arm_z - hips_z)), None),
    ("Spine", P(0, hips_z + 0.25 * (arm_z - hips_z)), P(0, hips_z + 0.5 * (arm_z - hips_z)), "Hips"),
    ("Spine1", P(0, hips_z + 0.5 * (arm_z - hips_z)), P(0, hips_z + 0.75 * (arm_z - hips_z)), "Spine"),
    ("Spine2", P(0, hips_z + 0.75 * (arm_z - hips_z)), P(0, neck_z), "Spine1"),
    ("Neck", P(0, neck_z), P(0, neck_z + 0.05 * H), "Spine2"),
    ("Head", P(0, neck_z + 0.05 * H), P(0, zmax), "Neck"),
]
elbow = torso + 0.5 * (reach - torso)
wrist = torso + 0.85 * (reach - torso)
for side, s in (("Left", 1), ("Right", -1)):   # Tripo models face -Y here: their left is +X
    BONES += [
        (side + "Shoulder", P(0.3 * torso * s, arm_z), P(torso * s, arm_z), "Spine2"),
        (side + "Arm", P(torso * s, arm_z), P(elbow * s, arm_z), side + "Shoulder"),
        (side + "ForeArm", P(elbow * s, arm_z), P(wrist * s, arm_z), side + "Arm"),
        (side + "Hand", P(wrist * s, arm_z), P(reach * s, arm_z), side + "ForeArm"),
        (side + "UpLeg", P(leg_x * s, hips_z), P(leg_x * s, knee_z), "Hips"),
        (side + "Leg", P(leg_x * s, knee_z), P(leg_x * s, zmin + 0.04 * H), side + "UpLeg"),
        (side + "Foot", P(leg_x * s, zmin + 0.04 * H), P(leg_x * s, zmin), side + "Leg"),
    ]

arm_data = bpy.data.armatures.new("Armature")
rig = bpy.data.objects.new("Armature", arm_data)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for name, head, tail, parent in BONES:
    b = arm_data.edit_bones.new("mixamorig_" + name)
    b.head, b.tail = head, tail
    if parent:
        b.parent = arm_data.edit_bones["mixamorig_" + parent]
        b.use_connect = (b.parent.tail - head).length < 1e-4
bpy.ops.object.mode_set(mode='OBJECT')

# Weights: Blender's automatic (bone heat) weights fail on Tripo meshes (not
# watertight), so each vertex follows its 2 nearest bones, blended by distance.
segs = [("mixamorig_" + n, h, t) for n, h, t, _ in BONES]
groups = {n: mesh.vertex_groups.new(name=n) for n, _, _ in segs}


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-12)))
    return (p - (a + ab * t)).length


for v in mesh.data.vertices:
    near = sorted((seg_dist(v.co, h, t), n) for n, h, t in segs)[:2]
    ws = [(1.0 / (d + 0.005 * H)) ** 4 for d, _ in near]
    for (d, n), w in zip(near, ws):
        groups[n].add([v.index], w / sum(ws), 'REPLACE')

mesh.parent = rig
mesh.modifiers.new("Armature", 'ARMATURE').object = rig
assert all(v.groups for v in mesh.data.vertices), "unweighted vertices"

bpy.ops.object.select_all(action='DESELECT')
mesh.select_set(True); rig.select_set(True)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True,
                          export_image_format='JPEG')
print("RIGGED", dst, "verts", len(mesh.data.vertices), "height", round(H, 3),
      "arm_z", round(arm_z - zmin, 3), "hips_z", round(hips_z - zmin, 3),
      "reach", round(reach, 3), "torso", round(torso, 3), "leg_x", round(leg_x, 3))
