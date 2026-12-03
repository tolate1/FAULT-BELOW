from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont
import json

root=Path(__file__).resolve().parent.parent
tex=root/'assets/room_placeholders'
tex.mkdir(parents=True,exist_ok=True)
N=512
Y,X=np.mgrid[0:N,0:N].astype('f')/N
# Three distinct materials and a physical repeat span (x/y in metres) per environment.
data=[
('a04','A-04 / TRAINING', [('speckle',(104,111,105),2.0,2.0),('tile',(143,155,147),1.2,1.2),('acoustic',(135,139,136),2.4,2.4)]),
('garage','GARAGE', [('oil_concrete',(102,99,90),4,4),('block',(128,125,108),2.4,2),('beams',(103,108,102),3,3)]),
('archive','ARCHIVE / OFFICE', [('lino',(101,108,98),2,2),('plaster',(140,146,132),4,4),('grid',(150,151,143),2.4,2.4)]),
('trade','SHOP / SERVICES', [('ceramic',(91,101,103),1.6,1.6),('enamel',(109,125,121),2.4,2.4),('slots',(113,120,117),2,2)]),
('transit','LIFT / CONNECTORS', [('tread',(99,109,112),1.2,1.2),('rib',(99,115,117),1.8,2.4),('perforated',(87,97,100),1.2,1.2)]),
('yard','SECTOR I / OPEN YARD', [('asphalt',(77,84,86),4,4),('brick',(114,104,96),2.5,2),('outdoor',None,0,0)]),
('sorting','SECTOR I / SORTING', [('scored',(83,94,96),3.2,3.2),('formwork',(121,128,131),3.6,2.8),('corrugated',(99,108,112),2.4,3.2)]),
('tunnels','SECTOR II / TUNNELS', [('grate',(87,106,108),1.6,1.6),('leak',(108,123,118),3,3),('vault',(82,97,93),2.4,2.4)]),
('utility','SECTOR II / UTILITY', [('quarry',(107,101,86),1.2,1.2),('glazed_brick',(132,139,124),2,1.6),('seams',(93,106,98),2.4,3)]),
('sector3','SECTOR III / YARD AND INTERIORS', [('ballast',(97,104,108),4,4),('slab',(122,129,140),3.2,3.2),('cassette',(90,100,111),3,3)]),
('event','EVENT / ISOLATION', [('rubber',(68,82,84),1.2,1.2),('insulated',(105,119,128),2.4,2.8),('baffles',(80,91,97),2.4,2.4)]),
('boss','BOSS / POWER CHAMBER', [('plate',(86,92,96),2.4,2.4),('chevron',(102,111,119),3,3),('mesh',(79,88,96),1.6,1.6)]),
]
roles=('floor','wall','ceiling')

def val(r,n):
    g=r.normal(0,1,(n,n)); a=X*n; b=Y*n
    i,j=a.astype(int),b.astype(int); u,v=a-i,b-j
    u=u*u*(3-2*u); v=v*v*(3-2*v)
    return (g[j,i]*(1-u)+g[j,(i+1)%n]*u)*(1-v)+(g[(j+1)%n,i]*(1-u)+g[(j+1)%n,(i+1)%n]*u)*v

def d(a): return np.abs(np.mod(a+.5,1)-.5)
def edge(a,w,s=.012): return np.clip((w+s-d(a))/s,0,1)
def raster(name,rgb,seed):
    r=np.random.default_rng(seed)
    cloud=val(r,4); fine=val(r,78); n=val(r,22); grain=val(r,180)
    a=X; b=Y; h=cloud*3+n*2+fine*1.6+grain*1.1; tint=np.zeros_like(X)
    if name in ('tile','acoustic','block','grid','scored','brick','glazed_brick','quarry','ceramic','plate','cassette','insulated'):
        x,y,w={
            'tile':(4,4,.013),'acoustic':(2,6,.019),'block':(3,5,.018),'grid':(4,4,.025),
            'scored':(2,2,.009),'brick':(5,10,.065),'glazed_brick':(4,8,.045),
            'quarry':(6,6,.035),'ceramic':(4,4,.027),'plate':(2,2,.010),'cassette':(2,3,.016),'insulated':(3,2,.013)}[name]
        by=b*y
        ax=a*x+((np.floor(by)%2)*.5 if name in ('brick','glazed_brick','block') else 0)
        gx,gy=(np.floor(ax).astype(int)%x,np.floor(by).astype(int)%y)
        h+=r.uniform(-6,6,(y,x))[gy,gx]
        mask=np.maximum(edge(ax,w,.012),edge(by,w,.012))
        recess={'brick':19,'block':24,'glazed_brick':26,'grid':42,'plate':38,'cassette':48,'insulated':40,'scored':28}.get(name,25)
        h-=mask*recess
        h+=np.maximum(edge(ax-.026,.006,.010),edge(by-.030,.006,.010))*(1-mask)*9
        if name in ('grid','acoustic'): h-=np.clip(fine*.75+grain*.7-1.0,0,1)*18
        if name in ('plate','cassette','insulated'):
            bolt=(d(ax-.073)**2+d(by-.095)**2)<.00025
            h[bolt]-=22
            h+=np.maximum(edge(ax-.04,.006),edge(by-.04,.006))*7
        if name in ('brick','quarry'): tint+=np.clip(n+val(r,7),-1,2)*2
        if name=='ceramic':
            h+=((gx+gy)%2)*5
            h-=np.clip(val(r,9)+n*.16-.3,0,1)*8
    elif name in ('speckle','lino','asphalt','ballast','oil_concrete','plaster','leak'):
        if name=='speckle':
            h+=np.clip(fine+n*.36-.62,0,1)*22-np.clip(-fine-.72,0,1)*26
            h-=np.maximum(edge(a*2,.007),edge(b*2,.007))*12
        if name=='lino':
            h+=np.sin((a*5+b*2+cloud*.11)*2*np.pi)*1.8+np.sin((a*13-b*3+n*.12)*2*np.pi)*1.2
            h-=edge(b*2,.007)*9
        if name in ('asphalt','ballast'):
            h+=fine*5+grain*5+np.clip(fine+grain*.8-.76,0,1.5)*(12 if name=='asphalt' else 24)
            h-=edge(b+val(r,6)*.024,.002,.003)*12
        if name=='oil_concrete':
            oil=np.clip((cloud+n*.23-.49)*.8,0,1); h-=oil*29; tint+=oil*5
            h-=edge(a,.004,.005)*16
            h-=edge(b*2+val(r,8)*.005,.003,.006)*15
        if name in ('plaster','leak'):
            runoff=val(r,9)*.26+val(r,40)*.09
            for cx,cy,width,length,amp in r.uniform([0,0,.005,.05,4],[1,1,.057,.52,20],(16,5)):
                dist=d(a-cx+np.sin(b*2*np.pi*2)*.008)
                drop=np.mod(b-cy,1)
                h-=np.exp(-(dist/width)**2)*np.maximum(0,1-drop/length)*amp*(.8+runoff)
            if name=='leak':
                h-=edge(a*2,.008)*22
                tint+=np.clip(cloud,0,1)*3
    elif name in ('beams','slots','rib','perforated','formwork','corrugated','vault','seams','enamel','baffles','chevron'):
        if name=='beams':
            h-=edge(a*2,.035,.02)*32
            h+=edge(a*2-.061,.011)*15
            h-=edge(b,.012)*12
        if name=='slots':
            slot=(d(a*2-.5)<.31)&(d(b*18)<.12)
            h-=slot*38
            h-=edge(a*2,.013)*24
        if name in ('rib','corrugated','vault','baffles'):
            axis,nr=(a,12) if name=='rib' else (b,16) if name=='corrugated' else (b,5) if name=='vault' else (a,9)
            h+=np.cos(axis*nr*2*np.pi)*{'rib':11,'corrugated':9,'vault':4,'baffles':10}[name]
            h-=edge(axis*nr,.09,.04)*14
            h-=edge((b if axis is a else a)*2,.009)*13
        if name=='perforated':
            bx=b*28; ax=a*28+.5*(np.floor(bx)%2)
            dist=np.sqrt(d(ax)**2+d(bx)**2)
            h-=np.clip((.27-dist)/.05,0,1)*39
            h+=np.clip((.31-dist)/.035,0,1)*5
        if name=='formwork':
            h-=edge(b*5,.011,.007)*19
            h+=np.sin((b*43+cloud*.6)*2*np.pi)*2
            h-=((d(a*2-.25)**2+d(b*2-.38)**2)<.00016)*23
        if name in ('seams','enamel'):
            h-=edge(a*2,.013)*34
            h-=edge(b*2,.012)*23
            h+=edge(a*2-.036,.006)*10
            if name=='enamel':
                chip=(val(r,50)>.73)*np.maximum(edge(a*2-.015,.028,.016),edge(b*2,.025))
                h-=chip*14
        if name=='chevron':
            h-=edge(a*2,.013)*27
            h+=edge((d(a*2)-b)*4,.029,.017)*9
            h-=edge(b*2,.012)*16
    else:
        if name=='tread':
            dx=d((a+b)*12-.34); dy=d((a-b)*12)
            h+=np.clip(1-((dx/.34)**2+(dy/.119)**2),0,1)*24
            h-=np.maximum(edge(a,.006),edge(b,.006))*23
        if name=='grate' or name=='mesh':
            xa=edge(a*(18 if name=='grate' else 26),.125,.03)
            yb=edge(b*(9 if name=='grate' else 26),.09,.035)
            h-=((1-xa)*(1-yb))*34
            h+=edge(a*(18 if name=='grate' else 26)-.12,.05,.023)*10
            h+=edge(b*2,.016)*11
        if name=='rubber':
            bx=b*14; ax=a*14+(np.floor(bx)%2)*.5
            rr=np.sqrt(d(ax)**2+d(bx)**2)
            h+=np.clip((.38-rr)/.07,0,1)*13
            h-=np.maximum(edge(a*2,.008),edge(b*2,.008))*16
    c=np.array(rgb)[None,None,:]+h[...,None]+tint[...,None]*np.array([1.3,.25,-.6])
    return Image.fromarray(np.uint8(np.clip(c,0,255)))

manifest={}
for i,(key,label,specs) in enumerate(data):
    manifest[key]={'label':label}
    for j,(role,(mat,col,mx,my)) in enumerate(zip(roles,specs)):
        if col is None: manifest[key][role]=None; continue
        rel=f'assets/room_placeholders/{key}_{role}_{mat}.webp'
        raster(mat,col,173+i*11+j*7).save(root/rel,'WEBP',quality=92,method=6)
        manifest[key][role]={'texture':rel,'tile_m':[mx,my],'roughness':.89 if mat not in ('enamel','ceramic','glazed_brick','tread') else .72}
(tex/'room_placeholders.json').write_text(json.dumps(manifest,indent=2)+'\n')

def sheet(label,sets):
    tile=184; gap=12; w=3*(3*tile+2*gap+42); cell=w//3
    im=Image.new('RGB',(w,106+2*(tile+55)+27),(21,26,29))
    q=ImageDraw.Draw(im)
    f='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
    font=lambda n:ImageFont.truetype(f,n)
    q.text((20,16),'FAULT BELOW  /  ROOM MATERIAL PROTOTYPES  /  '+label,font=font(31),fill=(217,226,228))
    q.text((21,62),'ALBEDO SWATCHES  •  NO BAKED LIGHTING  •  512 PX',font=font(16),fill=(144,165,171))
    for k,key in enumerate(sets):
        profile=manifest[key]; col=k%3; row=k//3; l=20+cell*col; t=104+(tile+55)*row
        q.text((l,t),profile['label'],font=font(19),fill=(191,209,211))
        for j,role in enumerate(roles):
            x=l+(tile+gap)*j;y=t+30
            entry=profile[role]
            if entry:
                pic=Image.open(root/entry['texture']).resize((tile,tile),Image.Resampling.LANCZOS)
                im.paste(pic,(x,y))
            else:
                q.rectangle((x,y,x+tile-1,y+tile-1),fill=(34,43,48))
                q.text((x+44,y+80),'OPEN SKY',font=font(19),fill=(134,155,163))
            q.text((x,y+tile+6),role.upper() if entry else 'NO CEILING',font=font(12),fill=(159,180,185))
    im.save('FAULT-BELOW-Surfaces-'+label+'.jpg',quality=94,subsampling=0)
sheet('01',list(manifest)[:6])
sheet('02',list(manifest)[6:])

print('WROTE',sum(v[role] is not None for v in manifest.values() for role in roles),'textures')
