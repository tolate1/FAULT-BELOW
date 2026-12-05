"""Rebake the periodic FAULT BELOW material masks (NumPy, SciPy, Pillow)."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates

SIZE = 768
ONE = np.float32
rng = np.random.default_rng(180417)
out = Path(__file__).resolve().parents[2] / "assets" / "bunker_materials"
out.mkdir(parents=True, exist_ok=True)
yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype("float32") / SIZE

def smooth(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)

def cloud(nx, ny):
    seed = rng.random((ny,nx),dtype=ONE) - .5
    return map_coordinates(seed, [yy*ny, xx*nx], order=3, mode="grid-wrap", prefilter=True)

def write(name, height, value, wear):
    packed=np.stack([.5+height,.5+value,wear],axis=-1)
    packed=np.uint8(np.round(np.clip(packed,0,1)*255))
    Image.fromarray(packed,"RGB").save(out/f"{name}.png", optimize=True)

# Fine aggregate and scattered pinholes at three physical scales. No heavy grout
# or repeated feature is baked here: cast joints are positioned in the shader.
cement = cloud(23, 26)
stone = cloud(114, 132)
sand = cloud(293, 277)
holes = smooth(.23,.48,cloud(143,161)) * smooth(-.23,.26,cement)
trowel = cloud(12,21)
write("cast_concrete", .12*cement+.14*stone+.038*sand-.26*holes,
      .16*cement+.10*trowel+.12*stone-.13*holes, np.clip(.21+.35*holes+.36*stone,0,1))

# Burnished floor: low irregular aggregate, flat skim-coat patches and
# brush-width directional lines, without directional repeats in albedo.
fines=cloud(193,163); swipes=cloud(77,16); base=cloud(18,18)
pits=smooth(.19,.42,cloud(126,149)); skim=smooth(-.02,.37,cloud(8,10))
write("trowelled_floor", .13*fines+.09*swipes-.17*pits+.02*base,
      .14*base+.1*fines+.07*swipes-.11*pits, np.clip(.11+.45*skim+.2*pits,0,1))

# Powder-coated steel has gentle abrasion with a long axis. Rare scratches
# follow the brushing direction and the tile wraps cleanly at each edge.
brush=cloud(206,13); stipple=cloud(267,224); oxide=cloud(20,29)
scratch=smooth(.30,.48,cloud(171,16))*smooth(.02,.27,cloud(37,13))
chips=smooth(.24,.48,cloud(86,102))*smooth(-.1,.37,oxide)
thumb=smooth(.02,.37,cloud(15,18))
write("powder_steel", .034*brush+.054*stipple-.14*scratch-.12*chips,
      .16*oxide+.09*brush+.06*stipple+.15*scratch-.12*chips,
      np.clip(.18+.34*thumb+.48*scratch+.55*chips,0,1))
