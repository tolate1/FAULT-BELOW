"""Fit independent H02 shutter pockets, preserving the original WorkshopBay GLB."""
import json,struct,sys
from pathlib import Path
src,dst=map(Path,sys.argv[1:]);d=src.read_bytes()
l,kind=struct.unpack_from('<I4s',d,12)
assert kind==b'JSON'
j=json.loads(d[20:20+l])
size,tag=struct.unpack_from('<I4s',d,20+l)
assert tag==b'BIN\0'
blob=bytearray(d[28+l:28+l+size])
remove={'Paint around the insert','Rolled oxide black steel','Faint orange paint stamp','Green molded switch carrier'}
def read(aid):
 a=j['accessors'][aid];view=j['bufferViews'][a['bufferView']]
 pos=view.get('byteOffset',0)+a.get('byteOffset',0)
 mode={5126:'f',5125:'I',5123:'H'}[a['componentType']]
 count={'SCALAR':1,'VEC3':3}[a['type']]
 f=struct.Struct('<'+mode*count)
 stride=view.get('byteStride',f.size)
 return [f.unpack_from(blob,pos+k*stride) for k in range(a['count'])]
def in_obsolete_support(name,x,y,z):
 if name=='Rubber isolation strips':
  return abs(x)<.941 and .330<y<1.825 and .210<z<.238
 return abs(x)<.961 and 1.866<y<1.910 and .144<z<.373
for m in j['meshes']:
 keep=[]
 for part in m['primitives']:
  mat=j['materials'][part['material']]['name']
  if mat in remove: continue
  if mat in {'Rubber isolation strips','Phosphate cabinet side'}:
   coords=read(part['attributes']['POSITION'])
   flat=[a[0] for a in read(part['indices'])]
   kept=[]
   for ix in range(0,len(flat),3):
    tri=flat[ix:ix+3]
    if not all(in_obsolete_support(mat,*coords[i]) for i in tri):kept.extend(tri)
   assert 0<len(kept)<len(flat),(mat,len(kept),len(flat))
   data=struct.pack('<'+'I'*len(kept),*kept)
   blob.extend(b'\0'*(-len(blob)%4))
   view=len(j['bufferViews']);j['bufferViews'].append({'buffer':0,'byteOffset':len(blob),'byteLength':len(data),'target':34963})
   blob.extend(data)
   part['indices']=len(j['accessors']);j['accessors'].append({'bufferView':view,'componentType':5125,'count':len(kept),'type':'SCALAR','min':[min(kept)],'max':[max(kept)]})
  keep.append(part)
 m['primitives']=keep
blob.extend(b'\0'*(-len(blob)%4))
j['buffers'][0]['byteLength']=len(blob)
out=json.dumps(j,separators=(',',':')).encode();out+=b' '*(-len(out)%4)
dst.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(out)+len(blob))+struct.pack('<I4s',len(out),b'JSON')+out+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
