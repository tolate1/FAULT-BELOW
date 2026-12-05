"""Bake seamless local pigment from the approved P-07 reference, minus lighting.

This yields only tone differences, not projected screenshots: folds, readable
marks, UVs and wear placement are still authored separately.
"""
from pathlib import Path
import numpy as np
from PIL import Image,ImageFilter
ROOT=Path(__file__).resolve().parents[2]
ART=Path(__file__).parent
src=Image.open(ART/'sources/p07_material_reference.png').convert('RGB')
assert src.size==(1536,1024),src.size
# Crops stay strictly inside the material, not across silhouettes, stamps,
# apron repair panel, visor, background, or a strong specular rim.
PICK=[
 (1020,350,1208,538), # rubberised canvas
 (1128,20,1262,86),   # enamel, no flange or smoked glass
 (932,816,1046,941),  # gauntlet
 (1199,849,1329,927), # boot surface, above sole
]
N=240
def gaussian(a,r):
 return np.asarray(Image.fromarray(np.uint8(np.clip(a,0,1)*255+0.5),'L').filter(ImageFilter.GaussianBlur(radius=r)))/255.0
def tile_from_spectrum(a, seed):
 # The source phase often sketches a large repeating wrinkle. Retain the
 # characteristic directional grain/size distribution, not that phase.
 # This also makes boundary periodic by construction, with no cross-faded
 # square lines at tile edges.
 h,w=a.shape
 window=np.outer(np.hanning(h),np.hanning(w))
 freq=np.abs(np.fft.fft2(a*window))
 freq=(freq*4 + np.roll(freq,1,1)+np.roll(freq,-1,1)+np.roll(freq,1,0)+np.roll(freq,-1,0))/8
 yy,xx=np.meshgrid(np.fft.fftfreq(h)*h,np.fft.fftfreq(w)*w,indexing='ij')
 freq*=1-np.exp(-(xx*xx+yy*yy)/54.0)
 rng=np.random.default_rng(seed)
 random=np.fft.fft2(rng.standard_normal(a.shape))
 phase=random/np.maximum(np.abs(random),1e-8)
 periodic=np.fft.ifft2(freq*phase).real
 return periodic*(np.std(a)/max(np.std(periodic),.000001))
def magnitude(a):
 v=np.percentile(np.abs(a),87)
 return np.clip(a/max(v,.012),-1.6,1.6)
atlas=np.zeros((512,512,3),np.uint8)
for i,box in enumerate(PICK):
 crop=src.crop(box)
 # Crop largest square without anisotropically scaling the reference grain.
 w,h=crop.size
 side=min(w,h); x=(w-side)//2; y=(h-side)//2
 crop=crop.crop((x,y,x+side,y+side)).resize((N,N),Image.Resampling.LANCZOS)
 c=np.asarray(crop,dtype=np.float32)/255
 luma=c[:,:,0]*.299+c[:,:,1]*.587+c[:,:,2]*.114
 if i==0: luma=np.rot90(luma)
 base=gaussian(luma,.70)
 moderate=tile_from_spectrum(base-gaussian(base,8.0),978+i*17)
 fine=tile_from_spectrum(base-gaussian(base,2.3),2118+i*41)
 relief=magnitude(moderate*.59+fine*.41)
 grain=magnitude(fine)
 stable=gaussian(np.abs(relief)*.58,2)
 payload=np.stack([.5+relief*.235,.5+grain*.16,stable],axis=2)
 payload=np.uint8(np.clip(payload,0,1)*255+.5)
 # Wrap-padding guards bilinear samples and moderate mips at material seams.
 y,x=divmod(i,2)
 atlas[y*256:(y+1)*256,x*256:(x+1)*256,:]=np.pad(payload,((8,8),(8,8),(0,0)),mode='wrap')
target=ROOT/'assets/enemy_materials/p07_reference_detail.png'
Image.fromarray(atlas).save(target,optimize=True)
print(target.name)
