# Assemble les 16 matières en deux planches 4x4 (tableaux de textures Godot) avec étalonnage réaliste.
import numpy as np, os
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
R = os.path.dirname(os.path.abspath(__file__)); I = os.path.join(R, '..', '..', 'build', 'textures'); O = os.path.join(R, '..', '..', 'game', 'assets', 'textures')
L = ['grass', 'meadow', 'golden', 'jungle', 'beach', 'desert', 'snow', 'gravel', 'ash', 'granite', 'sandstone', 'limestone', 'basalt', 'asphalt', 'cobble', 'concrete']
SAT = dict(grass=.86, meadow=.80, golden=.70, jungle=.72, beach=.72, desert=.70, sandstone=.74, granite=.8, limestone=.85, gravel=.8); GAIN = dict(golden=.92, grass=1.12, meadow=1.05, jungle=.95, beach=.93, desert=.95, snow=.93)
def load(n):
    a = np.asarray(Image.open(os.path.join(I, n + '_a.png')).convert('RGBA')).astype(np.float32) / 255; g = a[..., :3].mean(-1, keepdims=True); a[..., :3] = np.clip((g + (a[..., :3] - g) * SAT.get(n, 1)) * GAIN.get(n, 1), 0, 1); return (a * 255 + .5).astype(np.uint8), np.asarray(Image.open(os.path.join(I, n + '_n.png')).convert('RGBA'))
with ThreadPoolExecutor(8) as ex: D = list(ex.map(load, L))
for k, f in ((0, 'ground_albedo'), (1, 'ground_normal')): Image.fromarray(np.concatenate([np.concatenate([D[r * 4 + c][k] for c in range(4)], 1) for r in range(4)], 0), 'RGBA').save(os.path.join(O, f + '.png'), compress_level=3)
print('planches', Image.open(os.path.join(O, 'ground_albedo.png')).size)
