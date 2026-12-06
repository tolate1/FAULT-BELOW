"""Preserve WorkshopBay V9. Omit only the static old mounting face for H02."""
import json,struct,sys
from pathlib import Path
src,dst=map(Path,sys.argv[1:]);d=src.read_bytes()
l,kind=struct.unpack_from('<I4s',d,12)
assert kind==b'JSON'
j=json.loads(d[20:20+l]);original=d[20+l:]
old=len(j['meshes'][0]['primitives'])
j['meshes'][0]['primitives']=[p for p in j['meshes'][0]['primitives'] if j['materials'][p['material']]['name']!='Paint around the insert']
assert len(j['meshes'][0]['primitives'])==old-1
payload=json.dumps(j,separators=(',',':')).encode();payload+=b' '*(-len(payload)%4)
dst.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(payload)+len(original))+struct.pack('<I4s',len(payload),b'JSON')+payload+original)
