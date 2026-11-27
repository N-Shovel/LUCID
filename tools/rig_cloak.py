"""Rig the cloaked figure (the masked Somnarch) in Blender.

The Tripo model assets/characters/cloaked_figure.glb has no skeleton. This
script builds a small armature with Mixamo bone names (so the same BonePoser
poses as the Ren model work on it) and gives every vertex SMOOTH weights that
depend only on where the vertex is, not on how the mesh is connected. The cloak
is many overlapping layers of cloth: Blender's automatic (heat) weights give
neighbouring layers different bones and tear them apart; position-only weights
keep overlapping layers moving together.

  - arms: vertices close to the shoulder-elbow-wrist line follow the arm, with a
    soft falloff (the sleeve stretches instead of tearing); the hood stays with
    the head,
  - body: everything else blends up the spine by height (hips to head),
  - skirt: below the hips it follows the legs only partly (55%), left/right
    blended across the middle, so walking sways the robe.

Run it in Blender (Scripting tab, or the Blender MCP). It works in a new scene,
so the open file is not touched, and writes
assets/characters/cloaked_figure_rigged.glb. Change PROJECT if the project moves.
"""
import bpy
from mathutils import Vector

PROJECT = r"C:\Users\Nemo\Desktop\Dev-Workspace\games\LUCID"
SOURCE = PROJECT + r"\assets\characters\cloaked_figure.glb"
OUTPUT = PROJECT + r"\assets\characters\cloaked_figure_rigged.glb"

# Bone head/tail positions in the model's own units (it is 1.0 tall, facing -Y
# in Blender; the character's left is +X). Hands found from the pale texture.
BONES = [
    ("Hips", (0, -0.02, 0.50), (0, -0.02, 0.58), None),
    ("Spine", (0, -0.02, 0.58), (0, -0.02, 0.65), "Hips"),
    ("Spine1", (0, -0.02, 0.65), (0, -0.02, 0.71), "Spine"),
    ("Spine2", (0, -0.02, 0.71), (0, -0.03, 0.78), "Spine1"),
    ("Neck", (0, -0.03, 0.78), (0, -0.05, 0.85), "Spine2"),
    ("Head", (0, -0.05, 0.85), (0, -0.07, 0.99), "Neck"),
]
for side, x in (("Left", 1), ("Right", -1)):
    BONES += [
        (side + "Shoulder", (0.02 * x, -0.03, 0.77), (0.10 * x, -0.03, 0.78), "Spine2"),
        (side + "Arm", (0.10 * x, -0.03, 0.78), (0.125 * x, -0.08, 0.63), side + "Shoulder"),
        (side + "ForeArm", (0.125 * x, -0.08, 0.63), (0.13 * x, -0.11, 0.52), side + "Arm"),
        (side + "Hand", (0.13 * x, -0.11, 0.52), (0.13 * x, -0.12, 0.45), side + "ForeArm"),
        (side + "UpLeg", (0.06 * x, -0.01, 0.50), (0.07 * x, -0.01, 0.27), "Hips"),
        (side + "Leg", (0.07 * x, -0.01, 0.27), (0.07 * x, -0.02, 0.03), side + "UpLeg"),
    ]
TORSO = [(0.50, "Hips"), (0.61, "Spine"), (0.68, "Spine1"), (0.75, "Spine2"), (0.82, "Neck"), (0.90, "Head")]


def smoothstep(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def to_segment(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length, t


def along_height(z, points):
    """Piecewise-linear weights between the (height, bone) points."""
    if z <= points[0][0]:
        return {points[0][1]: 1.0}
    if z >= points[-1][0]:
        return {points[-1][1]: 1.0}
    for (z0, b0), (z1, b1) in zip(points, points[1:]):
        if z0 <= z <= z1:
            t = (z - z0) / (z1 - z0)
            weights = {b0: 1.0 - t}
            weights[b1] = weights.get(b1, 0.0) + t
            return weights


def main():
    scene = bpy.data.scenes.new("LUCID_cloak_rig")
    bpy.context.window.scene = scene
    bpy.ops.import_scene.gltf(filepath=SOURCE)
    mesh = [o for o in scene.objects if o.type == 'MESH'][0]

    armature = bpy.data.armatures.new("CloakRig")
    rig = bpy.data.objects.new("CloakRig", armature)
    scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='EDIT')
    for name, head, tail, parent in BONES:
        bone = armature.edit_bones.new("mixamorig_" + name)
        bone.head = Vector(head)
        bone.tail = Vector(tail)
        if parent:
            bone.parent = armature.edit_bones["mixamorig_" + parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    mesh.parent = rig
    modifier = mesh.modifiers.new("Armature", 'ARMATURE')
    modifier.object = rig

    segments = {name: (Vector(head), Vector(tail)) for name, head, tail, _ in BONES}
    groups = {name: mesh.vertex_groups.new(name="mixamorig_" + name) for name, *_ in BONES}
    for vertex in mesh.data.vertices:
        p = mesh.matrix_world @ vertex.co
        w = {}

        def add(bone, amount):
            w[bone] = w.get(bone, 0.0) + amount

        arm_total = 0.0
        for side in ("Left", "Right"):
            best = None
            for part in ("Arm", "ForeArm", "Hand"):
                d, s = to_segment(p, *segments[side + part])
                if best is None or d < best[0]:
                    best = (d, part, s)
            distance, part, t = best
            a = 1.0 - smoothstep(0.035, 0.11, distance)
            if p.z > 0.80:
                a *= 1.0 - smoothstep(0.80, 0.84, p.z)  # the hood stays with the head
            if a <= 0.0:
                continue
            parent = {"Arm": "Shoulder", "ForeArm": "Arm", "Hand": "ForeArm"}[part]
            share = 0.4 if part == "Hand" else 0.5
            add(side + parent, a * (1 - t) * share)
            add(side + part, a * (1 - share + share * t))
            arm_total += a
        rest = max(0.0, 1.0 - arm_total)
        if p.z < 0.5:
            leg = 0.55 * (1.0 - smoothstep(0.35, 0.5, p.z))
            left = smoothstep(-0.07, 0.07, p.x)
            for bone, x in along_height(p.z, [(0.03, "Leg"), (0.27, "UpLeg"), (0.5, "UpLeg")]).items():
                add("Left" + bone, rest * leg * left * x)
                add("Right" + bone, rest * leg * (1 - left) * x)
            add("Hips", rest * (1 - leg))
        else:
            for bone, x in along_height(p.z, TORSO).items():
                add(bone, rest * x)
        total = sum(w.values())
        for bone, x in w.items():
            if x / total > 0.001:
                groups[bone].add([vertex.index], x / total, 'REPLACE')

    bpy.ops.object.select_all(action='DESELECT')
    mesh.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(filepath=OUTPUT, export_format='GLB', use_selection=True,
            export_animations=False, export_skins=True, export_yup=True)
    print("wrote", OUTPUT)


main()
