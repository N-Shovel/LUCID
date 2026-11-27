"""Move the Lamplighter's coat off the arm bones.

Coat vertices weighted to arm bones (shoulder, upper arm, forearm, hand, fingers)
that sit far from the arm's own bone line get that weight moved to the nearest
torso bone (Spine2 / Spine1 / Spine / Hips by height), so raising an arm no
longer drags the coat up with it. Sleeve vertices (close to the bone line) keep
their weights.

usage: python -I tools/reweight_coat.py in.glb out.glb [inner] [outer]
(dry run if out is "-"; the Lamplighter used 0.025 0.05)
"""
import json, struct, sys
import numpy as np

src, dst = sys.argv[1], sys.argv[2]
radius = float(sys.argv[3]) if len(sys.argv) > 3 else 0.03

data = open(src, 'rb').read()
json_len = struct.unpack('<I', data[12:16])[0]
gltf = json.loads(data[20:20 + json_len])
bin_start = 20 + json_len + 8
bin_len = struct.unpack('<I', data[20 + json_len:24 + json_len])[0]
binary = bytearray(data[bin_start:bin_start + bin_len])

COMP = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NUM = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def view(index):
    acc = gltf['accessors'][index]
    bv = gltf['bufferViews'][acc['bufferView']]
    dtype = np.dtype(COMP[acc['componentType']])
    n = NUM[acc['type']]
    offset = bv.get('byteOffset', 0) + acc.get('byteOffset', 0)
    stride = bv.get('byteStride', dtype.itemsize * n)
    assert stride == dtype.itemsize * n, 'interleaved buffers not handled'
    arr = np.frombuffer(binary, dtype=dtype, count=acc['count'] * n, offset=offset).reshape(acc['count'], n)
    return arr, offset, acc


skin = gltf['skins'][0]
names = [gltf['nodes'][j]['name'] for j in skin['joints']]
ibm, _, _ = view(skin['inverseBindMatrices'])
# Joint position in bind pose = translation of the inverse of its inverse bind matrix.
joint_pos = np.array([np.linalg.inv(m.reshape(4, 4).T)[:3, 3] for m in ibm])


def idx(name):
    return names.index('mixamorig:' + name)


arm_words = ('Arm', 'ForeArm', 'Hand')  # not Shoulder: never turned in code
arm_joints = {i for i, n in enumerate(names) if any(w in n for w in arm_words) and 'Shoulder' not in n}
segments = []
for side in ('Left', 'Right'):
    chain = [idx(side + 'Shoulder'), idx(side + 'Arm'), idx(side + 'ForeArm'), idx(side + 'Hand')]
    for a, b in zip(chain, chain[1:]):
        segments.append((joint_pos[a], joint_pos[b]))
    hand = joint_pos[idx(side + 'Hand')]
    tips = [joint_pos[i] for i, n in enumerate(names) if side + 'Hand' in n and n != 'mixamorig:' + side + 'Hand']
    for t in tips:
        segments.append((hand, t))
torso = [idx('Hips'), idx('Spine'), idx('Spine1'), idx('Spine2')]


def closest_on_arm(p):
    best, point = 1e9, None
    for a, b in segments:
        ab = b - a
        t = np.clip(np.dot(p - a, ab) / max(np.dot(ab, ab), 1e-12), 0.0, 1.0)
        q = a + t * ab
        if np.linalg.norm(p - q) < best:
            best, point = np.linalg.norm(p - q), q
    return best, point


# The side axis of the mesh (the one the shoulders are spread along).
side = int(np.argmax(np.abs(joint_pos[idx('RightArm')] - joint_pos[idx('LeftArm')])))
inner = float(sys.argv[4]) if len(sys.argv) > 4 else 0.017


def is_sleeve(p):
    # Close to the arm's bone line, and not on its torso side (the coat hangs
    # right next to the arm on the inside; the sleeve's inner face is only
    # about a sleeve-radius further in).
    d, q = closest_on_arm(p)
    return d < radius and abs(p[side]) - abs(q[side]) > -inner


prim = gltf['meshes'][0]['primitives'][0]
pos, _, _ = view(prim['attributes']['POSITION'])
joints, _, jacc = view(prim['attributes']['JOINTS_0'])
weights, w_off, wacc = view(prim['attributes']['WEIGHTS_0'])
assert wacc['componentType'] == 5126, 'only float weights handled'
joints = joints.astype(int)
weights = weights.astype(np.float64).copy()

outer = float(sys.argv[4]) if len(sys.argv) > 4 else 0.06
moved = 0
for v in range(len(pos)):
    on_arm = [k for k in range(4) if weights[v, k] > 0 and joints[v, k] in arm_joints]
    if not on_arm:
        continue
    d, _ = closest_on_arm(pos[v])
    # Smooth falloff: fully on the arm within `radius` of its bone line, fully
    # on the torso beyond `outer`, blended between (no torn seams).
    keep = float(np.clip((outer - d) / (outer - radius), 0.0, 1.0))
    if keep >= 1.0:
        continue
    target = min(torso, key=lambda j: abs(joint_pos[j][1] - pos[v][1]))
    share = 0.0
    for k in on_arm:
        share += weights[v, k] * (1.0 - keep)
        weights[v, k] *= keep
    slot = next((k for k in range(4) if joints[v, k] == target and weights[v, k] > 0), None)
    if slot is None:
        slot = min(range(4), key=lambda k: weights[v, k])
        if weights[v, slot] > 0:
            share += weights[v, slot]
        joints[v, slot] = target
        weights[v, slot] = 0.0
    weights[v, slot] += share
    moved += 1

print('vertices', len(pos), 'moved off the arms', moved)
if dst == '-':
    sys.exit()

# Joint indices: write back in the accessor's own component type.
_, j_off, _ = view(prim['attributes']['JOINTS_0'])
jtype = np.dtype(COMP[jacc['componentType']])
binary[j_off:j_off + joints.size * jtype.itemsize] = joints.astype(jtype).tobytes()
binary[w_off:w_off + weights.size * 4] = weights.astype(np.float32).tobytes()
out = data[:bin_start] + bytes(binary) + data[bin_start + bin_len:]
open(dst, 'wb').write(out)
print('wrote', dst)
