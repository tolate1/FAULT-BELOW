"""Regrade the project's existing enamel, using only owned maps."""
from PIL import Image, ImageOps, ImageFilter
from pathlib import Path
import numpy as np
D=Path(__file__).resolve().parent/'maps'
n=768
s=ImageOps.grayscale(Image.open(D/'green_enamel.jpg')).resize((n,n),Image.Resampling.LANCZOS)
a=np.asarray(s,dtype=float)/255
low=np.asarray(s.filter(ImageFilter.GaussianBlur(25)),dtype=float)/255
y,x=np.mgrid[0:n,0:n]/(n-1)
def spot(cx,cy,sx,sy):
 return np.exp(-((x-cx)/sx)**2-((y-cy)/sy)**2)
# Asymmetric rubbed areas where the player presses, plus dry edge dirt around the switch.
rub=.33*spot(.48,.48,.19,.13)+.20*spot(.78,.48,.09,.13)+.20*spot(.48,.20,.10,.065)
dirt=.23*spot(.15,.53,.08,.17)+.22*spot(.56,.87,.23,.12)+.15*spot(.82,.60,.05,.13)
v=(a-low)*.45+(low-np.median(low))*.40+rub*.35-dirt*.55
def save(name,base,amp,p=v):
 pic=np.asarray(base)[None,None,:]+p[:,:,None]*np.asarray(amp)[None,None,:]
 Image.fromarray(pic.clip(1,255).astype('uint8')).save(D/(name+'.png'))
save('emerald_cap',[7,96,40],[8,73,38])
save('emerald_rim',[7,91,38],[8,67,31])
save('emerald_gutter',[6,60,27],[10,47,27])
save('smoked_glass',[5,62,22],[5,32,18])
# Optical diffusion lives in a separate emission map, never in diffuse.
lamp=.86*spot(.48,.497,.23,.042)+.28*spot(.50,.509,.40,.086)+.10
save('jade_diffusion',[0,1,0],[1,158,53],lamp)
