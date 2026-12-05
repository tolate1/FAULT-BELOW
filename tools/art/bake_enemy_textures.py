"""Deterministic paint/relief bake for the low-poly NPCs, no external assets."""
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter

SIDE=240
GUTTER=8
N=256
yy,xx=np.meshgrid(np.linspace(0,1,SIDE),np.linspace(0,1,SIDE),indexing='ij')
X=xx
Y=yy
TAU=np.pi*2
OUT=Path(__file__).resolve().parents[2]/'assets'/'enemy_materials'
def noise(stops, rng):
 im=Image.fromarray(np.uint8(rng.random((stops,stops))*255),'L')
 return np.asarray(im.resize((SIDE,SIDE),Image.Resampling.BICUBIC))/255.0-.5
def bell(a,w):
 return np.exp(-np.power(a/w,2))
def brush(draw,points,color,width):
 draw.line([(round(x*(SIDE-1)),round(y*(SIDE-1))) for x,y in points],fill=color,width=width)
def smudge(cx,cy,sx,sy):
 return bell(X-cx,sx)*bell(Y-cy,sy)
def tile(id):
 rng=np.random.default_rng(9073+id*209)
 coarse=noise(5,rng)
 mid=noise(12,rng)
 fine=noise(46,rng)
 out=np.zeros((SIDE,SIDE,3),float)
 val=0.50+coarse*.20+mid*.10
 rough=np.full_like(X,.82)
 h=np.full_like(X,.50)
 accents=Image.new('L',(SIDE,SIDE),128)
 d=ImageDraw.Draw(accents)
 # 0 work twill, 1 apron straps/bib, 2 helmet enamel, 3 muslin hood,
 # 4 cardigan, 5 rubbed rubber, 6 office cotton, 7 tinted visor,
 # 8 apron skirt panel, 9 dull hardware, 10 exposed hands, 11 trousers.
 if id in (0,4,6,11,13):
  fold=.62*np.sin(TAU*(X*2.7+Y*.31))+.38*np.sin(TAU*(X*4.4-Y*.87))
  weave=np.sin(TAU*(37*X+69*Y))*.009+np.sin(TAU*68*Y)*.004
  val+=.063*fold+weave*.12+fine*.021
  h+=.023*fold
  rough+=mid*.10
  seam1=.22+.013*np.sin(Y*5)
  seam2=.77-.014*np.sin(Y*3.2)
  for seam in [seam1,seam2]:
   val-=.135*bell(X-seam,.011)
   val+=.125*bell(X-seam-.011,.006)
   stitches=(np.sin(Y*TAU*54)>.02)
   val+= .19*bell(X-seam+.011,.004)*stitches
   h-=.13*bell(X-seam,.008)
  if id in (4,13):
   val+=np.sin(TAU*X*27+np.sin(TAU*Y*2.1)*.24)*.011
   bottom=np.clip((Y-.783)*8.0,0,1)
   val+=bottom*np.sin(TAU*X*51)*.023-bottom*.08
   h+=.010*bottom*np.cos(TAU*X*51)
   # Wear follows cuffs and ribs, not salt-and-pepper dirt.
   val+=.10*smudge(.47,.80,.35,.17)-.12*smudge(.73,.26,.18,.21)
   if id==13:
    # Pencil-worn pocket openings and stitched outlines on the body only.
    for cx in [.36,.64]:
     x0=int((cx-.043)*SIDE)
     x1=int((cx+.038)*SIDE)
     d.rounded_rectangle((x0,156,x1,190),radius=4,outline=99,width=1)
     d.line([(x0,158),(x1,158)],fill=82,width=3)
     d.line([(x0+1,155),(x1-1,155)],fill=155,width=1)
    for x0 in [.429,.572]:
     d.line([(int(x0*SIDE),34),(int(x0*SIDE),194)],fill=106,width=1)

  elif id==11:
   crease=.494+.010*np.sin(Y*6)
   val-=.12*bell(X-crease,.008)
   val+=.17*bell(X-crease+.013,.014)
   val+=.07*smudge(.54,.56,.11,.08)
  elif id==0:
   val+= .07*bell(Y-.88,.019)-.125*bell(Y-.91,.014)
   val+= .08*smudge(.44,.49,.23,.09)-.12*smudge(.61,.72,.13,.19)
  elif id==6:
   val+=.11; rough+=.06
 elif id in (1,8,12):
  rough=np.full_like(X,.80)+.11*mid
  val+=.043*np.sin(TAU*(1.9*X+.50*Y))+.035*np.sin(TAU*(3.7*X-.85*Y))
  val+=.095*smudge(.49,.29,.29,.10)-.073*bell(Y-(.57+.064*np.sin(X*6)),.027)
  val+=.062*bell(Y-(.535+.065*np.sin(X*6)),.020)
  val-=.14*np.clip((Y-.71)*2.5,0,1)*(.35+np.maximum(0,coarse+mid)*1.25)

  hems=min(SIDE-1,round(SIDE*.963))
  d.line([(0,hems),(SIDE-1,hems)],fill=82,width=3)
  d.line([(0,hems-3),(SIDE-1,hems-3)],fill=181,width=1)
  for sx,wg,sy in [(0.23,.019,.53),(.71,.031,.61),(.59,.014,.82),(.32,.048,.29)]:
   drip=smudge(sx,sy,wg,.17)
   val-=drip*(.17+.28*np.maximum(mid,0))
   rough+=drip*.12
  val-=.115*smudge(.48,.84,.19,.15)
  val+=.054*smudge(.32,.39,.33,.15)
  if id==12:
   # Painted over maintenance stamp in a single place on the chest apron.
   x0,y0=124,54
   font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',14)
   d.text((x0,y0),"P-07",font=font,fill=55)
   for i in range(34):
    x,y=rng.integers(x0-5,x0+43),rng.integers(y0-2,y0+16)
    d.point((int(x),int(y)),fill=int(rng.integers(93,143)))

  if id==8:
   for x in [.026,.969]:
    d.line([(round(x*SIDE),0),(round(x*SIDE),SIDE-1)],fill=102,width=2)
    for y in range(7,SIDE-8,5):
     d.line([(round((x+.005)*SIDE),y),(round((x+.005)*SIDE),y+2)],fill=179,width=1)
   for i in range(26):
    cx=float(rng.choice([.082,.87])+rng.normal(0,.026))
    cy=float(np.clip(rng.normal(.83,.11),.18,.97))
    brush(d,[(cx,cy),(cx+float(rng.uniform(.009,.026)),cy-float(rng.uniform(.01,.025)))],int(rng.integers(87,118)),1)
 elif id in (2,9):
  rough=np.full_like(X,.65 if id==2 else .58)+mid*.12
  rect=np.minimum(np.minimum(X,1-X),np.minimum(Y,1-Y))
  rim=bell(rect,.026)
  val+=rim*.12+mid*.125+fine*.034
  val-=.06*smudge(.42,.46,.32,.38)
  # Looking down, grime gathers under the folded lip and leaves the crown
  # cleaner. Small angular enamel losses expose a dull primer just at the rim.
  val-=.12*bell(Y-.92,.04)
  if id==2:
   for j in range(45):
    x=float(rng.uniform(.25,.78))
    y=float(rng.choice([.034,.87,.96])+rng.normal(0,.026))
    lx=float(rng.uniform(.008,.045)); ly=float(rng.uniform(.006,.026))
    coords=[(int((x+dx*lx)*SIDE),int((y+dy*ly)*SIDE)) for dx,dy in [(0,0),(.81,-.14),(1.2,.36),(.44,1),(-.10,.66)]]
    d.polygon(coords,fill=int(rng.choice([58,72,177,204])))

  # Chipped paint along lips and at a single rubbed corner. Fine marks mip away.
  for i in range(115 if id==2 else 31):
   cx,cy=rng.uniform(.022,.978,2)
   if i%3==0: cy=float(rng.choice([.031,.935])+rng.normal(0,.014))
   if i%7==0: cx=.74+float(rng.normal(0,.075))
   lng=float(rng.uniform(.006,.057))
   col=int(rng.choice([63,85,155,190,218]))
   brush(d,[(cx,cy),(cx+lng,cy+lng*float(rng.uniform(-.45,.65)))],col,1 if i%6 else 2)
  val+=.09*smudge(.77,.24,.10,.27)
 elif id==3:
  rough+=.08
  val+=.06*np.sin(TAU*(3.2*X+.45*Y))-.13*smudge(.51,.91,.27,.11)
  seam=.5+.011*np.sin(Y*7)
  val-=.13*bell(X-seam,.008)
  val+=.105*bell(X-seam-.009,.005)
  for y in np.linspace(.035,.94,26):
   cx=.5+.011*np.sin(y*7)
   brush(d,[(cx-.013,y+.003),(cx+.009,y-.003)],76,1)
  val-=.085*smudge(.22,.37,.11,.15)
  val+=fine*.018
 elif id==5:
  rough=np.full_like(X,.70)+.14*mid
  val+=.095*smudge(.47,.37,.27,.28)-.10*bell(Y-.90,.046)
  val+=.058*np.sin(TAU*(X*2.1+.44*Y))
  for x,y in rng.uniform(.12,.89,(24,2)):
   brush(d,[(float(x),float(y)),(float(x+.045),float(y-.019))],int(rng.integers(99,177)),1)
 elif id==7:
  rough=np.full_like(X,.43)+mid*.05
  val=.43+.19*bell(Y-.30,.15)+.04*coarse
  val-=.17*smudge(.12,.49,.11,.34)+.14*smudge(.90,.73,.11,.27)
  for x,y in [(.22,.35),(.44,.62),(.83,.39)]:
   brush(d,[(x,y),(x+.046,y-.071)],170,2)
 elif id==10:
  val=.51+coarse*.21+mid*.09
  rough=np.full_like(X,.79)+mid*.08
  val+=.033*np.sin(TAU*(X*1.1+Y*.29))
 accent=(np.asarray(accents).astype(float)-128)/127.0
 val+=accent*.27
 h+=accent*.13
 # Independent depth from the diffuse. UVs are untouched. Height is in
 # arbitrary tile units; measured strengths are applied as bounded slopes.
 micro=np.zeros_like(X)
 wear=np.zeros_like(X)
 if id in (0,4,6,11,13):
  # Interlaced threads, not a row of painted lines. Distinguish herringbone
  # slacks and knit cardigan from the heavy workwear twill.
  fx,fy=(36,41) if id in (4,13) else ((50,45) if id==11 else (47,58))
  ribs=np.sin(TAU*(X*fx + .13*np.sin(TAU*Y*2.7)))
  wefts=np.cos(TAU*Y*fy)
  thread=.64*ribs*wefts+.36*np.cos(TAU*(fx*X-fy*Y))
  if id==11:
   phase=np.where(np.mod(np.floor(X*10),2)==0,1.0,-1.0)
   thread*=.76+.24*np.sin(TAU*(10*X+phase*Y*36))
  micro+=thread*.009
  micro+=.082*bell(X-seam1+.010,.004)*(np.sin(Y*TAU*54)>.01)
  micro+=.072*bell(X-seam2+.010,.004)*(np.sin(Y*TAU*54)>.01)
  if id in (4,13):
   cuff=np.clip((Y-.81)*9.4,0,1)
   micro+=cuff*.018*np.cos(TAU*X*47)
   wear=smudge(.51,.86,.27,.11)*.19+smudge(.31,.43,.12,.19)*.055
   val-=cuff*.019
  else:
   wear=.19*smudge(.54,.51,.21,.10)+.11*smudge(.41,.85,.23,.08)
  val-=thread*.006
 elif id in (1,8,12):
  # Rubberised canvas has a broad fold under the bib, a tiny cross weave, and
  # dust deposited toward the lower hem. The factory stamp has no baked bump.
  wave=Y-(.57+.064*np.sin(X*6))
  micro+=.10*bell(wave+.012,.023)-.10*bell(wave-.015,.028)
  micro+=.007*np.cos(TAU*X*47)*np.cos(TAU*Y*49)
  micro+=.069*bell(Y-.961,.006)-.031*bell(Y-.942,.007)
  for sx,sy in [(.21,.56),(.52,.79),(.83,.88),(.58,.95)]:
   wear+=smudge(sx,sy,.14,.12)*.35
  wear*=np.clip(.77+coarse*.75+mid*.48,0,1)
  if id==8:
   wear*=1.24
   for x in [.026,.969]:
    micro+=.045*bell(X-x,.007)*(np.sin(Y*TAU*51)>.0)
 elif id in (2,9):
  # Correlate actual enamel loss, roughness and height, so a chip is a
  # different substrate, not a golden stripe painted on the metal.
  chipped=np.maximum(0,-accent-.30)*1.46+np.maximum(0,accent-.38)*.72
  hotspot=np.clip(1.0+coarse*.73,0,1.3)
  wear=np.clip(chipped*hotspot,0,1)
  micro-=.16*wear
  if id==2:
   wear+=.11*smudge(.29,.92,.19,.05)
   wear+=.11*smudge(.71,.08,.23,.05)
  rough-=wear*.13
 elif id==3:
  tuck=.50+.010*np.sin(Y*8.0)
  tie_thread=bell(X-tuck,.017)*(np.cos(TAU*Y*36)>.40)
  micro+=.091*tie_thread-.059*bell(X-tuck-.012,.010)
  micro+=.006*np.cos(TAU*(62*X+56*Y))
  wear=.30*smudge(.43,.88,.25,.13)+.18*smudge(.63,.24,.14,.12)
  val-=.028*wear
 elif id==5:
  wear=np.clip(.24*smudge(.48,.62,.34,.19)+.30*smudge(.39,.89,.24,.07)-.37*np.minimum(accent,0),0,1)
  micro-=.081*wear
  micro+=.031*np.sin(TAU*(10.5*X+1.4*Y))*.75
  rough+=.17*wear
 elif id==7:
  wear=np.clip(.59*smudge(.13,.74,.15,.23)+.58*smudge(.90,.77,.17,.22)+accent*.31,0,1)
  micro-=.024*wear
  rough+=.21*wear
 elif id==10:
  micro+=.018*np.sin(TAU*(46*X+38*Y))
  wear=.11*smudge(.66,.16,.12,.12)
 # Hand-placed story marks. Unlike procedural fibres these have a semantic
 # place on the cut of the garment, and remain readable after mipmapping.
 if id==8:
  # Worn cloth repaired along a short, wandering tear. No broad rectangular
  # appliqué or continuous raised border to read as a sticker at game scale.
  xr=(X-.272)*.981+(Y-.752)*.193
  yr=-(X-.272)*.193+(Y-.752)*.981
  tear=xr-(.013*np.sin(yr*47)+.008*np.sin(yr*91))
  taper=bell(yr,.088)
  backing=bell(tear,.028+.010*np.cos(yr*48))*taper
  split=bell(tear,.0043)*taper
  crossing=bell(tear,.016)*taper*(.5+.5*np.cos(TAU*(yr*84+tear*11)))**4
  dry_fibre=backing*(.5+.5*np.cos(TAU*(xr*45-yr*31)))
  val+=-.057*backing-.079*split+.086*crossing+.023*dry_fibre
  micro+=.047*crossing-.029*split
  rough+=.044*backing
  wear+=.055*backing
 elif id==3:
  # Finger-darkened folds near the stitched fold and neck opening. Keep the
  # crown clean so the high contrast hood still reads at distance.
  fold1=X-(.59+.041*np.sin(Y*5.4))
  fold2=X-(.33-.061*np.sin(Y*3.1))
  shade_y=bell(Y-.66,.24)
  val-=shade_y*(.105*bell(fold1,.041)+.059*bell(fold2,.039))
  val+=shade_y*.049*bell(fold1+.022,.025)
  val-=.092*np.clip((Y-.74)*4.1,0,1)*(.51+coarse*.75+mid*.51)
  micro+=shade_y*(.086*bell(fold1+.016,.020)-.067*bell(fold1-.012,.023))
  # Several shorter crease breaks beside the hood's actual centre seam,
  # tapering before the silhouette, not the same line across the whole front.
  for shift,phase,strength in [(.41,.19,.073),(.63,.56,.054),(.36,.79,.039)]:
   taper=bell(Y-phase,.103)
   bend=X-(shift+.035*np.sin((Y-phase)*12.0))
   recess=taper*bell(bend,.017)
   raised=taper*bell(bend+.021,.019)
   val+=raised*strength*.54-recess*strength
   micro+=raised*.072-recess*.046

 elif id==2:
  # A pair of broken paint dashes on the outer side, away from the visor.
  mask=Image.new('L',(SIDE,SIDE),0)
  pen=ImageDraw.Draw(mask)
  for off in [0,.063]:
   pen.polygon([(round((.182+x)*SIDE),round((.38+off+y)*SIDE)) for x,y in [(0,0),(.085,-.004),(.080,.017),(.016,.020),(.004,.016)]],fill=170)
  mark=np.asarray(mask)/255.0
  wear=np.maximum(wear,mark)
  val-=mark*.10
  micro-=mark*.069
 elif id==7:
  # Narrow horizontal dust residue on the inside lower edge of the glass.
  lip=bell(Y-(.89+.027*np.sin(X*9.0)),.033)
  haze=smudge(.68,.75,.19,.16)*.31+lip*.22
  wear=np.maximum(wear,haze)
  rough+=.16*haze
  val+=.07*haze
 elif id==14:
  # Moulded cuff and long burnished creases on the actual gauntlet sleeve,
  # separate from the hands and boot leather.
  collar1=bell(Y-.201,.013)
  collar2=bell(Y-.241,.011)
  inset=bell(Y-.221,.010)
  palm_creased=bell(Y-(.67+.025*np.cos(X*11)),.021)
  val=.49+coarse*.125+mid*.115+fine*.028
  val+=.17*collar1+.11*collar2-.21*inset-.11*palm_creased
  val+=.10*smudge(.46,.52,.34,.14)-.073*smudge(.53,.82,.22,.11)
  rough=np.full_like(X,.69)+.14*mid+.07*inset
  wear=np.clip(.28*smudge(.47,.52,.21,.18)+.36*collar1+.22*collar2,0,1)
  micro+=.112*(collar1+collar2)-.08*(inset+palm_creased)
 # P-07 sumpkeeper pass. Large wear shapes come from where each piece
 # actually rubs. No random grunge sprinkled equally over the whole body.
 if id==2:
  # Lower flange and the latch side hit railings. The top plane gets softer
  # paint fade; the glass insert and visor seal have their own tile.
  chip_map=Image.new('L',(SIDE,SIDE),0)
  cm=ImageDraw.Draw(chip_map)
  for cx,cy,sx0,sy0 in [(.420,.075,.037,.026),(.626,.092,.032,.030),(.613,.902,.066,.029),
                        (.383,.910,.052,.025),(.719,.58,.047,.041),(.245,.73,.027,.064)]:
   for idx in range(13):
    px=cx+float(rng.normal(0,sx0*.52))
    py=cy+float(rng.normal(0,sy0*.60))
    ll=float(rng.uniform(.010,.036)); hh=float(rng.uniform(.006,.021))
    poly=[(round((px+u*ll)*SIDE),round((py+v*hh)*SIDE)) for u,v in
          [(-.60,.07),(-.21,-.57),(.46,-.25),(.71,.02),(.31,.38),(-.48,.46)]]
    cm.polygon(poly,fill=int(rng.integers(93,243)))
  hard=np.asarray(chip_map).astype(float)/255.0
  fringe=np.asarray(chip_map.filter(ImageFilter.MaxFilter(5))).astype(float)/255.0-hard
  run=bell(X-(.587+.009*np.sin(Y*13)),.020)*bell(Y-.66,.24)
  grime=smudge(.27,.48,.12,.19)+.68*smudge(.68,.89,.24,.072)
  val-=.19*hard+.042*fringe+.094*grime+.069*run
  val+=.079*smudge(.48,.16,.29,.12)+.053*bell(Y-.068,.027)
  wear=np.maximum(wear,np.clip(hard+.25*fringe,0,1))
  micro-=.20*hard+.044*fringe
  rough=np.clip(rough+.057*grime-.12*hard,.36,.91)
 elif id==7:
  # One wiped band across the view slit, lingering dust at the gasket.
  lip_bottom=bell(Y-(.92+.021*np.sin(X*18)),.026)
  lip_top=bell(Y-(.065+.016*np.cos(X*16)),.026)
  clean=smudge(.53,.46,.34,.28)
  specks=np.clip((fine-.09)*.89,0,.26)*(lip_bottom+.35*lip_top)
  val+=.102*clean-.10*lip_bottom-.06*lip_top+.05*specks
  wear=np.clip(wear*.72+.42*lip_bottom+.25*lip_top+.46*specks,0,1)
  rough=np.clip(rough-.09*clean+.15*lip_bottom,.23,.84)
 elif id in (8,12):
  # Baked broad fold crests and heavy water/dirt only at the toe-side hem.
  diagonal=Y-(.57+.075*np.sin(X*4.6-.41))
  crease_gate=bell(X-.46,.36)
  val+=.045*bell(diagonal+.022,.026)*crease_gate-.066*bell(diagonal-.015,.022)*crease_gate
  dry=np.clip((Y-.74)*3.1,0,1)*(.46+np.maximum(0,.37+coarse*.78+mid*.59))
  silt=np.clip(dry+.18*smudge(.81,.68,.096,.27),0,1)
  ripped_fibres=np.clip((fine-.065)*2.1,0,.17)*silt
  val-=.108*silt
  val+=.05*ripped_fibres
  wear=np.clip(wear+.27*silt,0,1)
  rough+=.060*silt
  micro+=.047*bell(diagonal+.017,.020)*crease_gate-.034*bell(diagonal-.011,.021)*crease_gate
  if id==8:
   # Dust gathers on the creased backing but fades into adjacent canvas.
   val-=.025*backing*(.50+mid)
   wear=np.clip(wear+.045*backing,0,1)
  else:
   # Saturated grime is away from the readable marking.
   edge=bell(X-.335,.031)*bell(Y-.46,.24)
   val-=.050*edge
 elif id==14:
  # Rubber becomes burnished around the flex of the wrist; the cuff is dry
  # and fine-scored from the gauntlet mould. No fabric texture on this tile.
  flex=Y-(.695+.045*np.cos(X*9.2))
  edge1=bell(flex-.044,.014)*bell(X-.52,.31)
  edge2=bell(flex-.086,.013)*bell(X-.49,.29)
  crease=bell(flex-.065,.019)*bell(X-.47,.29)
  val+=.089*edge1+.058*edge2-.094*crease
  dry_cuff=(collar1+.47*collar2)*(.54+np.maximum(0,mid+.34))
  val+=.051*dry_cuff
  micro+=.073*(edge1+edge2)-.08*crease+.031*dry_cuff
  wear=np.clip(wear+.20*edge1+.10*dry_cuff,0,1)
 elif id==15:
  # Safety boots, exclusive to the sumpkeeper. The taller toe is more
  # polished than the dirt-filled sole groove and damp lower leather.
  toe=smudge(.50,.57,.29,.20)
  sole=bell(Y-.927,.035)
  damp=np.clip((Y-.70)*3.6,0,1)*(.48+np.maximum(0,.34+coarse*.70+mid*.69))
  notch=bell(Y-(.75+.035*np.sin(X*12.7)),.016)*bell(X-.50,.38)
  # The welt catches a pale contact lip; toe scuffs follow the path of a
  # single forward scrape and end before the sole.
  welt=bell(Y-.848,.014)
  scuff=smudge(.49,.50,.29,.12)*bell(Y-(.57+.065*np.sin((X-.14)*7)),.078)
  tracks=smudge(.56,.533,.21,.095)*np.maximum(0,(mid+.18)*1.11)
  val=.485+coarse*.134+mid*.105+.15*toe-.09*sole-.134*notch+.10*damp+.03*tracks+.052*welt
  rough=np.full_like(X,.69)+mid*.12-.13*toe+.18*damp
  micro=.077*toe-.12*notch-.082*sole
  wear=np.clip(.61*damp+.16*notch+.15*sole+.16*scuff+.30*welt,0,1)
 # P-07 look-development ref: deposits collect at the bottom, leave the
 # chest readable, and take different forms on canvas, glass and rubber.
 if id==8:
  # Damped, asymmetric silt line. A broken thin transition sits above the
  # broad deposit which has settled between the weave, at the lowest hem.
  boundary=.722-.071*np.cos(X*6.4)+.034*np.sin(X*18.7)+.043*coarse+.028*mid
  depth=np.clip((Y-boundary)*5.15,0,1)
  deposits=np.clip(depth*(.78+coarse*.52+mid*.49),0,1)
  dry_edge=bell(Y-boundary-.024,.013)*np.clip(.46+mid*1.14,0,.92)
  grit=np.clip((fine-.024)*1.13,0,.25)*deposits
  runoff=smudge(.184,.78,.024,.20)*.20+smudge(.731,.825,.034,.16)*.14
  val-=.177*deposits+.039*dry_edge+.095*runoff+.04*grit
  val+=.043*dry_edge
  micro+=.059*deposits+.055*dry_edge+.074*grit
  wear=np.maximum(wear,np.clip(deposits*.76+runoff*.24+dry_edge*.12,0,1))
  rough=np.clip(rough+.072*dry_edge-.068*deposits,.62,.97)
 elif id==7:
  # One wiped arc biased left with small horizontal micro streaks. Isolated
  # from the metal flange and always dull, never light-emitting.
  arc_y=.58+.080*np.sin((X-.17)*3.9)
  arc=bell(Y-arc_y,.082)*bell(X-.46,.36)
  wipe=arc*(.84+.16*np.sin(TAU*(Y*19.0+X*.54)))
  dry_lip=bell(Y-.906,.042)*(.60+np.maximum(0,mid+.27))
  val+=.096*wipe-.032*dry_lip
  rough=np.clip(rough-.100*wipe+.096*dry_lip,.24,.89)
  wear=np.clip(wear*(1-.41*wipe)+.21*dry_lip,0,1)
 elif id==2:
  rim=bell(Y-.91,.026)
  warm_edge=.082*rim*(.52+np.maximum(0,mid+.27))
  val+=warm_edge-.047*bell(Y-.951,.020)
  micro+=.035*rim
 elif id==15:
  # Fine powder caught around toes and the lead edge of the rubber seam.
  toes=smudge(.51,.68,.22,.115)
  rim=bell(Y-.871,.027)
  track=np.clip((fine-.042)*1.75,0,.29)*(toes*1.42+.63*rim)
  val+=.061*toes+.16*track
  rough+=.079*toes+.074*track
  micro+=.052*toes+.12*track
  wear=np.clip(wear+.29*toes+.26*track,0,1)
 # Final shader-independent paint pass from the hand-authored look board:
 # most deposited grime is below the horizontal fold, and fabric still shows.
 if id==8:
  line=.708-.079*np.cos(X*8.01)+.032*np.sin(X*20.2)+.052*coarse+.028*mid
  t=np.clip((Y-line)*7.3,0,1)
  silt=np.clip(t*(.88+.46*mid+.31*coarse),0,1)
  valleys=np.clip((fine-.015)*.85,0,.19)*silt
  # The ridge above the deposit catches a little ochre before the dirty fold.
  crest=bell(Y-(.588+.081*np.sin(X*5.5-.64)),.019)*bell(X-.43,.39)
  softened=bell(Y-line-.024,.019)
  val-=.072*silt+.014*valleys+.043*softened
  val+=.071*crest
  micro+=.054*crest+.047*softened
  wear=np.maximum(wear,np.clip(silt*.91,0,1))
  rough=np.clip(rough+.034*valleys-.049*silt,.62,.97)
 elif id==0:
  # Lower cuff/ankle and the outside folds have a slightly dry slate dust,
  # with depth separate from the local wool sampled in the shader.
  outside=.092*smudge(.273,.64,.18,.27)+.106*smudge(.694,.86,.12,.17)
  cuff=bell(Y-(.90+.016*np.sin(X*18.1)),.021)
  crease=bell(Y-(.60+.050*np.sin(X*5.5+.72)),.022)*bell(X-.48,.26)
  val+=.068*outside+.072*cuff-.078*crease
  rough+=.064*outside
  micro+=.094*cuff-.054*crease
  wear=np.clip(wear+.27*outside+.11*cuff,0,1)
 elif id==2:
  rim=bell(Y-.88,.035)
  dry=bell(Y-.909,.012)
  scatter=np.maximum(0,(mid+.10))*.19*rim
  val+=.052*rim+scatter-.084*dry
  micro+=.045*dry-.062*scatter
  rough+=.048*dry
 elif id==14:
  fold=Y-(.649+.041*np.cos(X*13.4))
  high=bell(fold+.028,.013)*bell(X-.47,.33)
  low=bell(fold-.008,.021)*bell(X-.47,.34)
  val+=.079*high-.070*low
  rough=np.clip(rough-.09*high+.045*low,.48,.93)
  micro+=.078*high-.047*low
 out[:,:,0]=val
 out[:,:,1]=rough
 out[:,:,2]=h
 height=(h-.5)*.81+micro
 # A one-tile cloth roll is closed at U. Reconcile only the two narrow rear
 # strips, leaving the authored front labels, repair panel and edges alone.
 if id!=8:
  band=11
  for img in (out,height,wear):
   joined=(img[:,0].copy()+img[:,-1].copy())*.5
   for i in range(band):
    v=i/(band-1)
    t=v*v*(3.0-2.0*v)
    img[:,i]=joined*(1.0-t)+img[:,i]*t
    img[:,-1-i]=joined*(1.0-t)+img[:,-1-i]*t
 sy,sx=np.gradient(height)
 rel=np.empty_like(out)
 rel[:,:,0]=.5-sx*.92
 rel[:,:,1]=.5-sy*.92
 rel[:,:,2]=wear
 return tuple(np.uint8(np.clip(img,0,1)*255+0.5) for img in (out,rel))
atlases=[np.zeros((N*4,N*4,3),np.uint8) for _ in range(2)]
for i in range(16):
 row,col=divmod(i,4)
 for atlas,t in zip(atlases,tile(i)):
  if i==7:
   # The glass is four times as wide as it is tall. Preserve the authored
   # wipe and gasket deposits in a 240×60 strip, with mip-safe edge padding.
   strip=np.asarray(Image.fromarray(t).resize((SIDE,SIDE//4),Image.Resampling.LANCZOS))
   t=np.pad(strip,((90,90),(0,0),(0,0)),mode='edge')
  a=np.pad(t,((GUTTER,GUTTER),(GUTTER,GUTTER),(0,0)),mode='edge')
  atlas[row*N:(row+1)*N,col*N:(col+1)*N]=a
OUT.mkdir(exist_ok=True)
for atlas,name in zip(atlases,['wardrobe_atlas.png','wardrobe_relief.png']):
 Image.fromarray(atlas).save(OUT/name,optimize=True)
